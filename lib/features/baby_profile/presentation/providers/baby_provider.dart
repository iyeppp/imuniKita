import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/local_storage_service.dart';
import '../../../../core/sync/sync_revision_provider.dart';
import '../../../../injection/dependency_injection.dart';
import '../../domain/entities/baby_entity.dart';

/// State list bayi milik user yang sedang login.
class BabyNotifier extends AsyncNotifier<List<BabyEntity>> {
  @override
  Future<List<BabyEntity>> build() async {
    ref.watch(syncRevisionProvider);
    final userId = await LocalStorageService.getCurrentUserId();
    if (userId == null) return [];

    // Pastikan data lintas device sudah ditarik sebelum membaca Hive.
    try {
      await ref.read(syncManagerProvider).pullAll(userId);
    } catch (_) {
      // Offline/gagal pull: tetap tampilkan data lokal yang ada.
    }

    return ref.read(getBabiesUseCaseProvider).execute(userId);
  }

  /// Simpan bayi baru dan refresh list.
  Future<BabyEntity> addBaby(BabyEntity baby) async {
    final created = await ref.read(addBabyUseCaseProvider).execute(baby);
    ref.invalidateSelf();
    return created;
  }

  Future<void> updateBaby(BabyEntity baby) async {
    await ref.read(updateBabyUseCaseProvider).execute(baby);
    ref.invalidateSelf();
  }

  /// Hapus profil bayi.
  Future<void> deleteBaby(String babyId) async {
    await ref.read(deleteBabyUseCaseProvider).execute(babyId);
    ref.invalidateSelf();
  }
}

final babyNotifierProvider =
    AsyncNotifierProvider<BabyNotifier, List<BabyEntity>>(BabyNotifier.new);

/// Detail satu bayi berdasarkan id — dipakai `BabyDetailScreen`.
final babyByIdProvider = FutureProvider.family<BabyEntity?, String>((
  ref,
  babyId,
) async {
  final userId = await LocalStorageService.getCurrentUserId();
  if (userId == null) return null;

  final baby = await ref.read(babyRepositoryProvider).getBabyById(babyId);
  if (baby == null || baby.userId != userId) return null;
  return baby;
});
