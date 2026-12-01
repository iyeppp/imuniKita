import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive_ce.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/firebase/firebase_bootstrap.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/sync/sync_revision_provider.dart';
import '../../../../injection/dependency_injection.dart';
import '../../data/datasources/education_mock_datasource.dart';
import '../../data/datasources/education_remote_datasource.dart';
import '../../data/mappers/quiz_score_mapper.dart';
import '../../data/models/article_model.dart';
import '../../data/models/quiz_model.dart';
import '../../data/models/quiz_score_model.dart';
import '../../data/models/video_model.dart';

// ── Konten (REST API + Cache + Mock Fallback) ────────────────────────────

/// Akses konten edukasi.
final educationDatasourceProvider = Provider<EducationRemoteDatasource>((ref) {
  return ref.watch(educationRemoteDatasourceProvider);
});

/// Kategori aktif pada chip filter — dipakai bersama tab Artikel, Video, dan Kuis agar filter terasa konsisten.
final educationKategoriProvider = StateProvider<String>(
  (ref) => EducationKategori.semua,
);

final educationArtikelAsyncProvider = FutureProvider<List<ArticleModel>>((
  ref,
) async {
  final kategori = ref.watch(educationKategoriProvider);
  return ref.watch(educationDatasourceProvider).getArtikel(kategori: kategori);
});

final educationArtikelProvider = Provider<List<ArticleModel>>((ref) {
  final asyncVal = ref.watch(educationArtikelAsyncProvider);
  return asyncVal.asData?.value ??
      const EducationMockDatasource().getArtikel(
        kategori: ref.watch(educationKategoriProvider),
      );
});

final educationVideoAsyncProvider = FutureProvider<List<VideoModel>>((
  ref,
) async {
  final kategori = ref.watch(educationKategoriProvider);
  return ref.watch(educationDatasourceProvider).getVideo(kategori: kategori);
});

final educationVideoProvider = Provider<List<VideoModel>>((ref) {
  final asyncVal = ref.watch(educationVideoAsyncProvider);
  return asyncVal.asData?.value ??
      const EducationMockDatasource().getVideo(
        kategori: ref.watch(educationKategoriProvider),
      );
});

final educationKuisAsyncProvider = FutureProvider<List<QuizModel>>((ref) async {
  final kategori = ref.watch(educationKategoriProvider);
  return ref.watch(educationDatasourceProvider).getKuis(kategori: kategori);
});

final educationKuisProvider = Provider<List<QuizModel>>((ref) {
  final asyncVal = ref.watch(educationKuisAsyncProvider);
  return asyncVal.asData?.value ??
      const EducationMockDatasource().getKuis(
        kategori: ref.watch(educationKategoriProvider),
      );
});

final artikelDetailAsyncProvider = FutureProvider.family<ArticleModel?, String>(
  (ref, articleId) async {
    return ref.watch(educationDatasourceProvider).getArtikelById(articleId);
  },
);

/// Artikel tunggal untuk Article Detail (`null` bila id tidak dikenal).
final artikelDetailProvider = Provider.family<ArticleModel?, String>((
  ref,
  articleId,
) {
  final asyncVal = ref.watch(artikelDetailAsyncProvider(articleId));
  return asyncVal.asData?.value ??
      const EducationMockDatasource().getArtikelById(articleId);
});

// ── Skor kuis ────────────────────────────────────────────────────────────

/// Skor kuis yang sudah dikerjakan, dipetakan `quizId → QuizScoreModel`.
class QuizScoreNotifier extends AsyncNotifier<Map<String, QuizScoreModel>> {
  @override
  Future<Map<String, QuizScoreModel>> build() async {
    ref.watch(syncRevisionProvider);
    final box = await Hive.openBox<QuizScoreModel>(
      AppConstants.educationQuizScoresBox,
    );
    return {for (final skor in box.values) skor.quizId: skor};
  }

  /// Simpan hasil percobaan terbaru (lokal + outbox cloud).
  Future<void> saveScore(QuizScoreModel skor) async {
    final box = await Hive.openBox<QuizScoreModel>(
      AppConstants.educationQuizScoresBox,
    );

    final lama = box.get(skor.quizId);
    final riwayat = <int>[...?lama?.riwayatSkor, skor.skor];
    final now = DateTime.now();

    final saved = QuizScoreModel(
      quizId: skor.quizId,
      skor: skor.skor,
      totalSoal: skor.totalSoal,
      tanggalPengerjaan: skor.tanggalPengerjaan,
      attemptCount: (lama?.attemptCount ?? 0) + 1,
      riwayatSkor: riwayat,
      updatedAt: now,
    );

    await box.put(saved.quizId, saved);
    ref.invalidateSelf();

    await _enqueueCloudSync(saved);
  }

  /// Kirim skor ke Firestore via outbox agar tetap aman saat offline.
  Future<void> _enqueueCloudSync(QuizScoreModel skor) async {
    if (!FirebaseBootstrap.isInitialized) return;

    final uid = await LocalStorageService.getCurrentUserId();
    if (uid == null || uid.isEmpty) return;

    try {
      final queue = ref.read(syncQueueProvider);
      await queue.enqueue(
        op: 'upsert',
        path: 'users/$uid/quizScores/${skor.quizId}',
        entityId: skor.quizId,
        payload: QuizScoreMapper.toFirestore(skor, updatedAt: skor.updatedAt),
      );
      if (await ref.read(networkInfoProvider).isConnected) {
        unawaited(queue.drain());
      }
    } catch (error) {
      debugPrint('QuizScore: gagal menyinkronkan skor — $error');
    }
  }
}

final quizScoresProvider =
    AsyncNotifierProvider<QuizScoreNotifier, Map<String, QuizScoreModel>>(
      QuizScoreNotifier.new,
    );
