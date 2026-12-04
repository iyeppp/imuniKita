import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:imunikita/core/sync/sync_manager.dart';
import 'package:imunikita/core/sync/sync_outbox_model.dart';
import 'package:imunikita/core/sync/sync_queue.dart';
import 'package:imunikita/features/baby_profile/data/datasources/baby_local_datasource.dart';
import 'package:imunikita/features/baby_profile/data/datasources/baby_remote_datasource.dart';
import 'package:imunikita/features/baby_profile/data/models/baby_model.dart';
import 'package:imunikita/features/education/data/datasources/quiz_score_local_datasource.dart';
import 'package:imunikita/features/education/data/datasources/quiz_score_remote_datasource.dart';
import 'package:imunikita/features/education/data/models/quiz_score_model.dart';
import 'package:imunikita/hive_registrar.g.dart';

class _FakeBabyRemote implements BabyRemoteDatasource {
  _FakeBabyRemote(this.babies);

  final List<BabyModel> babies;

  @override
  Future<List<BabyModel>> getAll(String uid) async => babies;

  @override
  Future<BabyModel?> getById(String uid, String babyId) async {
    for (final baby in babies) {
      if (baby.babyId == babyId) return baby;
    }
    return null;
  }

  @override
  Future<void> upsert(String uid, BabyModel baby) async {}

  @override
  Future<void> delete(String uid, String babyId) async {}
}

class _MemoryBabyLocal extends BabyLocalDatasource {
  final Map<String, BabyModel> store = {};

  @override
  Future<List<BabyModel>> getByUser(String userId) async =>
      store.values.where((baby) => baby.userId == userId).toList();

  @override
  Future<BabyModel?> getById(String babyId) async => store[babyId];

  @override
  Future<BabyModel> add(BabyModel model) async {
    store[model.babyId] = model;
    return model;
  }

  @override
  Future<void> delete(String babyId) async {
    store.remove(babyId);
  }

  @override
  Future<BabyModel> update(BabyModel model) async {
    store[model.babyId] = model;
    return model;
  }
}

class _FakeQuizRemote implements QuizScoreRemoteDatasource {
  _FakeQuizRemote(this.scores);

  final List<QuizScoreModel> scores;

  @override
  Future<List<QuizScoreModel>> getScores(String uid) async => scores;

  @override
  Future<QuizScoreModel?> getScore(String uid, String quizId) async {
    for (final score in scores) {
      if (score.quizId == quizId) return score;
    }
    return null;
  }

  @override
  Future<void> upsert(String uid, QuizScoreModel score) async {}
}

class _MemoryQuizLocal extends QuizScoreLocalDatasource {
  final Map<String, QuizScoreModel> store = {};

  @override
  Future<Map<String, QuizScoreModel>> getAll() async => Map.of(store);

  @override
  Future<QuizScoreModel?> getById(String quizId) async => store[quizId];

  @override
  Future<void> put(QuizScoreModel model) async {
    store[model.quizId] = model;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<SyncOperationModel> outboxBox;
  late Box<BabyModel> babyBox;

  setUpAll(() async {
    Hive.init('./test/hive_sync_test_dir');
    Hive.registerAdapters();
  });

  setUp(() async {
    if (Hive.isBoxOpen('test_sync_outbox')) {
      await Hive.box<SyncOperationModel>('test_sync_outbox').clear();
    }
    if (Hive.isBoxOpen('test_baby_box')) {
      await Hive.box<BabyModel>('test_baby_box').clear();
    }

    outboxBox = await Hive.openBox<SyncOperationModel>('test_sync_outbox');
    babyBox = await Hive.openBox<BabyModel>('test_baby_box');
    await outboxBox.clear();
    await babyBox.clear();
  });

  tearDown(() async {
    await outboxBox.clear();
    await babyBox.clear();
  });

  group('B5-3 SyncQueue Tests', () {
    test('enqueue menyimpan operasi ke dalam outbox Hive', () async {
      final queue = SyncQueue(box: outboxBox, handler: (op) async {});

      await queue.enqueue(
        op: 'upsert',
        path: 'users/uid123/babies/b1',
        entityId: 'b1',
        payload: {'namaAnak': 'Ahmad'},
      );

      expect(await queue.pendingCount, equals(1));
      final items = outboxBox.values.toList();
      expect(items.first.entityId, equals('b1'));
      expect(items.first.op, equals('upsert'));
    });

    test('drain menghapus operasi dari outbox bila handler sukses', () async {
      final executedPaths = <String>[];
      final queue = SyncQueue(
        box: outboxBox,
        handler: (op) async {
          executedPaths.add(op.path);
        },
      );

      await queue.enqueue(
        op: 'upsert',
        path: 'users/uid123/babies/b1',
        entityId: 'b1',
        payload: {'namaAnak': 'Ahmad'},
      );

      final count = await queue.drain();

      expect(count, equals(1));
      expect(executedPaths, contains('users/uid123/babies/b1'));
      expect(await queue.pendingCount, equals(0));
    });

    test(
      'drain menambah attempts bila handler gagal dan menyimpan dalam outbox',
      () async {
        final queue = SyncQueue(
          box: outboxBox,
          maxAttempts: 3,
          handler: (op) async {
            throw Exception('Simulasi gagal jaringan');
          },
        );

        await queue.enqueue(
          op: 'upsert',
          path: 'users/uid123/babies/b1',
          entityId: 'b1',
          payload: {'namaAnak': 'Ahmad'},
        );

        final count = await queue.drain();

        expect(count, equals(0));
        expect(await queue.pendingCount, equals(1));

        final item = outboxBox.values.first;
        expect(item.attempts, equals(1));
        expect(item.lastError, contains('Simulasi gagal jaringan'));
      },
    );

    test('hasPendingDeleteFor mengembalikan true untuk entitas yang ditandai delete', () async {
      final queue = SyncQueue(box: outboxBox, handler: (op) async {});

      await queue.enqueue(
        op: 'delete',
        path: 'users/uid123/babies/b1',
        entityId: 'b1',
      );

      final hasDeleteB1 = await queue.hasPendingDeleteFor('b1');
      final hasDeleteB2 = await queue.hasPendingDeleteFor('b2');

      expect(hasDeleteB1, isTrue);
      expect(hasDeleteB2, isFalse);
    });
  });

  group('B5-5 & B5-7 SyncManager Conflict & Pull Tests', () {
    test(
      'pullAll mengabaikan entitas yang memiliki antrean delete di outbox',
      () async {
        final queue = SyncQueue(box: outboxBox, handler: (op) async {});

        // Tandai b1 sebagai pending delete di outbox lokal
        await queue.enqueue(
          op: 'delete',
          path: 'users/uid123/babies/b1',
          entityId: 'b1',
        );

        final manager = SyncManager(
          syncQueue: queue,
          babyRemote: null, // remote null atau mock
        );

        // Jalankan pullAll
        await manager.pullAll('uid123');

        // B1 tidak boleh ada di lokal karena ada antrean delete
        expect(babyBox.containsKey('b1'), isFalse);
      },
    );

    test(
      'pullAll menyalin bayi dari cloud ke Hive saat device baru login',
      () async {
        final local = _MemoryBabyLocal();
        final manager = SyncManager(
          babyLocal: local,
          babyRemote: _FakeBabyRemote([
            BabyModel(
              babyId: 'b1',
              userId: 'uid123',
              namaAnak: 'Aira',
              tanggalLahir: DateTime(2026, 1, 1),
              jenisKelamin: 'Perempuan',
              createdAt: DateTime(2026, 1, 1),
              updatedAt: DateTime(2026, 1, 2),
            ),
          ]),
          syncQueue: SyncQueue(box: outboxBox, handler: (op) async {}),
        );

        final pulled = await manager.pullAll('uid123');

        expect(pulled, isTrue);
        expect(local.store.containsKey('b1'), isTrue);
        expect(await manager.pullAll('uid123'), isFalse);
      },
    );

    test(
      'pullAll memperbaiki userId lokal yang salah akibat migrasi lama',
      () async {
        final local = _MemoryBabyLocal();
        await local.add(
          BabyModel(
            babyId: 'b1',
            userId: 'wrong-account-uid',
            namaAnak: 'Aira',
            tanggalLahir: DateTime(2026, 1, 1),
            jenisKelamin: 'Perempuan',
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 2),
          ),
        );

        final manager = SyncManager(
          babyLocal: local,
          babyRemote: _FakeBabyRemote([
            BabyModel(
              babyId: 'b1',
              userId: 'uid123',
              namaAnak: 'Aira',
              tanggalLahir: DateTime(2026, 1, 1),
              jenisKelamin: 'Perempuan',
              createdAt: DateTime(2026, 1, 1),
              updatedAt: DateTime(2026, 1, 2),
            ),
          ]),
          syncQueue: SyncQueue(box: outboxBox, handler: (op) async {}),
        );

        await manager.pullAll('uid123', force: true);

        expect(local.store['b1']?.userId, equals('uid123'));
      },
    );

    test('pullAll menyalin skor kuis dari cloud ke Hive', () async {
      final quizLocal = _MemoryQuizLocal();
      final manager = SyncManager(
        babyLocal: _MemoryBabyLocal(),
        babyRemote: _FakeBabyRemote([]),
        quizRemote: _FakeQuizRemote([
          QuizScoreModel(
            quizId: 'q1',
            skor: 4,
            totalSoal: 5,
            tanggalPengerjaan: DateTime(2026, 1, 1),
            attemptCount: 2,
            riwayatSkor: [3, 4],
            updatedAt: DateTime(2026, 1, 2),
          ),
        ]),
        quizLocal: quizLocal,
        syncQueue: SyncQueue(box: outboxBox, handler: (op) async {}),
      );

      await manager.pullAll('uid123', force: true);

      expect(quizLocal.store.containsKey('q1'), isTrue);
      expect(quizLocal.store['q1']?.updatedAt, DateTime(2026, 1, 2));
    });
  });
}
