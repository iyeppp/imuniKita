import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_revision_provider.dart';
import '../../../../injection/dependency_injection.dart';
import '../../domain/entities/growth_record_entity.dart';

/// Seluruh rekam pertumbuhan satu bayi (terurut lama → baru).
class GrowthNotifier
    extends FamilyAsyncNotifier<List<GrowthRecordEntity>, String> {
  @override
  Future<List<GrowthRecordEntity>> build(String arg) {
    ref.watch(syncRevisionProvider);
    return ref.read(getGrowthRecordsUseCaseProvider).execute(arg);
  }

  /// Simpan satu rekam pengukuran (layar Tambah Pengukuran 4.2).
  Future<void> addRecord(GrowthRecordEntity record) async {
    await ref.read(addGrowthRecordUseCaseProvider).execute(record);
    ref.invalidateSelf();
  }

  Future<void> deleteAllForBaby() async {
    await ref.read(deleteGrowthRecordsByBabyUseCaseProvider).execute(arg);
    ref.invalidateSelf();
  }
}

final growthProvider =
    AsyncNotifierProviderFamily<
      GrowthNotifier,
      List<GrowthRecordEntity>,
      String
    >(GrowthNotifier.new);
