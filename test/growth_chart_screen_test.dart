import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:imunikita/app/theme/app_theme.dart';
import 'package:imunikita/core/constants/app_constants.dart';
import 'package:imunikita/features/baby_profile/domain/entities/baby_entity.dart';
import 'package:imunikita/features/baby_profile/presentation/providers/active_baby_provider.dart';
import 'package:imunikita/features/baby_profile/presentation/providers/baby_provider.dart';
import 'package:imunikita/features/growth/domain/entities/growth_record_entity.dart';
import 'package:imunikita/features/growth/presentation/providers/growth_provider.dart';
import 'package:imunikita/features/growth/presentation/screens/growth_chart_screen.dart';
import 'package:imunikita/hive_registrar.g.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const userId = 'user-growth-test';
  late Directory tempDir;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('imunikita_growth_chart');
    Hive.init(tempDir.path);
    Hive.registerAdapters();
  });

  tearDownAll(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setString(AppConstants.prefUserId, userId);
    for (final box in [
      AppConstants.babiesBox,
      AppConstants.growthRecordsBox,
    ]) {
      await Hive.deleteBoxFromDisk(box);
    }
  });

  Future<void> renderChart(
    WidgetTester tester, {
    required bool withRecord,
  }) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.runAsync(() async {
      final now = DateTime.now();
      final lahir = DateTime(now.year, now.month - 6, now.day);

      final baby = await container
          .read(babyNotifierProvider.notifier)
          .addBaby(
            BabyEntity(
              babyId: 'baby-growth-1',
              userId: userId,
              namaAnak: 'Budi',
              tanggalLahir: lahir,
              jenisKelamin: BabyGender.laki,
              createdAt: now,
            ),
          );

      if (withRecord) {
        await container
            .read(growthProvider(baby.babyId).notifier)
            .addRecord(
              GrowthRecordEntity(
                recordId: 'rec-1',
                babyId: baby.babyId,
                tanggalPengukuran: now,
                beratBadan: 7.9,
                tinggiBadan: 67.6,
              ),
            );
      }

      await container.read(activeBabyProvider.future);
      await container.read(growthProvider(baby.babyId).future);
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const GrowthChartScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('pengguna baru tanpa data menampilkan ajakan catat pertama & panduan', (
    tester,
  ) async {
    await renderChart(tester, withRecord: false);

    expect(find.text('Belum ada data Berat Badan'), findsOneWidget);
    expect(find.text('Catat Pengukuran Pertama'), findsOneWidget);
    expect(find.text('Zona Normal (-2 SD s/d +2 SD)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data tercatat menampilkan nilai terakhir, badge WHO, dan riwayat', (
    tester,
  ) async {
    await renderChart(tester, withRecord: true);

    expect(find.text('7.9 kg'), findsWidgets);
    expect(find.text('Dalam Rentang Normal'), findsOneWidget);
    expect(find.text('Riwayat Pengukuran (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
