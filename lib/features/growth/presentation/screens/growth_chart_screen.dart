import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/who_growth_reference.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/error_state_widget.dart';
import '../../../../widgets/loading_overlay.dart';
import '../../../../widgets/status_badge.dart';
import '../../../baby_profile/domain/entities/baby_entity.dart';
import '../../../baby_profile/presentation/providers/active_baby_provider.dart';
import '../../domain/entities/growth_record_entity.dart';
import '../providers/growth_provider.dart';

class GrowthChartScreen extends ConsumerStatefulWidget {
  const GrowthChartScreen({super.key});

  @override
  ConsumerState<GrowthChartScreen> createState() => _GrowthChartScreenState();
}

class _GrowthChartScreenState extends ConsumerState<GrowthChartScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final babyAsync = ref.watch(activeBabyProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.dashboard);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.dashboard),
          ),
          title: Text(
            'Grafik Pertumbuhan',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Tambah Pengukuran',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 22),
                onPressed: () => context.push(AppRoutes.addGrowth),
              ),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppColors.coral,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            labelColor: Theme.of(context).colorScheme.onSurface,
            unselectedLabelColor: context.hintTextColor,
            tabs: const [
              Tab(text: 'Berat Badan'),
              Tab(text: 'Tinggi Badan'),
              Tab(text: 'Lingkar Kepala'),
            ],
          ),
        ),
        body: babyAsync.when(
          data: (currentBaby) {
            if (currentBaby == null) {
              return EmptyStateWidget(
                icon: Icons.child_care,
                title: 'Belum ada profil anak',
                message:
                    'Tambahkan profil anak untuk memantau grafik tumbuh kembangnya.',
                actionLabel: 'Tambah Profil Anak',
                onAction: () => context.push(AppRoutes.addBaby),
              );
            }
            final recordsAsync = ref.watch(growthProvider(currentBaby.babyId));
            final isLakiLaki = currentBaby.jenisKelamin == BabyGender.laki;

            return recordsAsync.when(
              data: (records) {
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _GrowthTabContent(
                      records: records,
                      mode: 'BB',
                      babyName: currentBaby.namaAnak,
                      tanggalLahir: currentBaby.tanggalLahir,
                      isLakiLaki: isLakiLaki,
                    ),
                    _GrowthTabContent(
                      records: records,
                      mode: 'TB',
                      babyName: currentBaby.namaAnak,
                      tanggalLahir: currentBaby.tanggalLahir,
                      isLakiLaki: isLakiLaki,
                    ),
                    _GrowthTabContent(
                      records: records,
                      mode: 'LK',
                      babyName: currentBaby.namaAnak,
                      tanggalLahir: currentBaby.tanggalLahir,
                      isLakiLaki: isLakiLaki,
                    ),
                  ],
                );
              },
              loading: () => const AppLoadingIndicator(),
              error: (err, _) => ErrorStateWidget(message: '$err'),
            );
          },
          loading: () => const AppLoadingIndicator(),
          error: (err, _) => ErrorStateWidget(message: '$err'),
        ),
      ),
    );
  }
}

class _GrowthPoint {
  const _GrowthPoint({
    required this.ageMonths,
    required this.value,
    required this.date,
  });

  final double ageMonths;
  final double value;
  final DateTime date;
}

class _WhoAssessment {
  const _WhoAssessment({
    required this.label,
    required this.detail,
    required this.color,
    required this.icon,
  });

  final String label;
  final String detail;
  final Color color;
  final IconData icon;
}

class _GrowthTabContent extends StatelessWidget {
  const _GrowthTabContent({
    required this.records,
    required this.mode,
    required this.babyName,
    required this.tanggalLahir,
    required this.isLakiLaki,
  });

  final List<GrowthRecordEntity> records;
  final String mode;
  final String babyName;
  final DateTime tanggalLahir;
  final bool isLakiLaki;

  static const Color _whoColor = AppColors.green;

  double? _valueFor(GrowthRecordEntity r) => switch (mode) {
    'BB' => r.beratBadan,
    'TB' => r.tinggiBadan,
    'LK' => r.lingkarKepala,
    _ => null,
  };

  IconData get _metricIcon => switch (mode) {
    'BB' => Icons.monitor_weight_outlined,
    'TB' => Icons.straighten_rounded,
    _ => Icons.face_retouching_natural,
  };

  @override
  Widget build(BuildContext context) {
    final whoUnder24 = WhoGrowthReference.forMode(mode, isLakiLaki: isLakiLaki);
    final whoOver24 = WhoGrowthReference.forMode(
      mode,
      isLakiLaki: isLakiLaki,
      over24: true,
    );
    final modeLabel = whoUnder24?.label ?? mode;
    final unit = whoUnder24?.unit ?? '';

    final points = <_GrowthPoint>[];
    for (final r in records) {
      final val = _valueFor(r);
      if (val == null) continue;
      final months = math.max(
        0.0,
        r.tanggalPengukuran.difference(tanggalLahir).inDays / 30.4375,
      );
      points.add(
        _GrowthPoint(ageMonths: months, value: val, date: r.tanggalPengukuran),
      );
    }

    final childAgeMonths = math.max(
      0.0,
      DateTime.now().difference(tanggalLahir).inDays / 30.4375,
    );
    final maxDataMonths = points.isNotEmpty
        ? points.map((p) => p.ageMonths).reduce(math.max)
        : 0.0;

    // Minimal rentang 6 bulan agar kurva WHO tetap informatif untuk bayi baru lahir.
    final rawMaxMonth = math.max(childAgeMonths, maxDataMonths);
    final rangeX = math.max(6.0, rawMaxMonth);

    final medianSpots = _buildCombinedWhoCurve(
      whoUnder24,
      whoOver24,
      rangeX,
      (s, m) => s.medianAt(m),
    );
    final minus2Spots = _buildCombinedWhoCurve(
      whoUnder24,
      whoOver24,
      rangeX,
      (s, m) => s.minus2SdAt(m),
    );
    final plus2Spots = _buildCombinedWhoCurve(
      whoUnder24,
      whoOver24,
      rangeX,
      (s, m) => s.plus2SdAt(m),
    );

    final allValues = <double>[
      ...points.map((p) => p.value),
      ...medianSpots.map((s) => s.y),
      ...minus2Spots.map((s) => s.y),
      ...plus2Spots.map((s) => s.y),
    ];

    final minVal = allValues.isNotEmpty ? allValues.reduce(math.min) : 0.0;
    final maxVal = allValues.isNotEmpty ? allValues.reduce(math.max) : 10.0;
    final spanY = (maxVal - minVal).abs();
    final marginY = spanY < 5 ? 1.5 : spanY * 0.14;
    final minYChart = (minVal - marginY).clamp(0.0, double.infinity);
    final maxYChart = maxVal + marginY;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryCard(
            context,
            points: points,
            modeLabel: modeLabel,
            unit: unit,
            whoUnder24: whoUnder24,
            whoOver24: whoOver24,
          ),
          const SizedBox(height: 16),
          _buildChartCard(
            context,
            points: points,
            medianSpots: medianSpots,
            minus2Spots: minus2Spots,
            plus2Spots: plus2Spots,
            rangeX: rangeX,
            minYChart: minYChart,
            maxYChart: maxYChart,
            spanY: spanY,
            modeLabel: modeLabel,
            unit: unit,
          ),
          const SizedBox(height: 14),
          _buildGuideCard(context),
          if (points.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildHistorySection(context, points, unit),
          ],
        ],
      ),
    );
  }

  /// Gabungkan kurva WHO 0–24 bulan dan 24–60 bulan menjadi satu garis mulus.
  List<FlSpot> _buildCombinedWhoCurve(
    WhoSeries? under24,
    WhoSeries? over24,
    double maxChartMonth,
    double? Function(WhoSeries, double) getter,
  ) {
    final spots = <FlSpot>[];
    final maxSupported = math.min(maxChartMonth, 60.0);

    for (var m = 0; m <= maxSupported.floor(); m++) {
      final series = m <= 24 ? under24 : over24;
      if (series == null) continue;
      final val = getter(series, m.toDouble());
      if (val != null) spots.add(FlSpot(m.toDouble(), val));
    }

    if (spots.isNotEmpty && maxSupported > spots.last.x && maxSupported <= 60.0) {
      final series = maxSupported <= 24 ? under24 : over24;
      if (series != null) {
        final val = getter(series, maxSupported);
        if (val != null) spots.add(FlSpot(maxSupported, val));
      }
    }
    return spots;
  }

  _WhoAssessment _evaluateWhoStatus({
    required double value,
    required double ageMonths,
    required WhoSeries? under24,
    required WhoSeries? over24,
    required String unit,
  }) {
    if (ageMonths > 60) {
      return _WhoAssessment(
        label: 'Usia > 5 Tahun',
        detail:
            'Kurva referensi WHO di grafik ini mencakup usia 0–60 bulan. Data tetap tercatat untuk memantau tren pertumbuhan.',
        color: AppColors.teal,
        icon: Icons.insights_rounded,
      );
    }

    final series = ageMonths <= 24 ? under24 : over24;
    final low = series?.minus2SdAt(ageMonths);
    final high = series?.plus2SdAt(ageMonths);

    if (low == null || high == null) {
      return const _WhoAssessment(
        label: 'Tercatat',
        detail: 'Pengukuran berhasil dicatat.',
        color: AppColors.teal,
        icon: Icons.check_circle_outline,
      );
    }

    final rangeText = '${low.toStringAsFixed(1)}–${high.toStringAsFixed(1)} $unit';
    if (value < low) {
      return _WhoAssessment(
        label: 'Di Bawah -2 SD',
        detail:
            'Nilai berada di bawah batas normal WHO ($rangeText) untuk usia ${ageMonths.toStringAsFixed(1)} bln. Konsultasikan ke tenaga kesehatan.',
        color: AppColors.red,
        icon: Icons.warning_amber_rounded,
      );
    }
    if (value > high) {
      return _WhoAssessment(
        label: 'Di Atas +2 SD',
        detail:
            'Nilai berada di atas batas normal WHO ($rangeText) untuk usia ${ageMonths.toStringAsFixed(1)} bln. Pantau pola makan atau konsultasikan.',
        color: AppColors.yellow,
        icon: Icons.info_outline_rounded,
      );
    }
    return _WhoAssessment(
      label: 'Dalam Rentang Normal',
      detail:
          'Berada dalam zona normal WHO ($rangeText) untuk usia ${ageMonths.toStringAsFixed(1)} bulan.',
      color: AppColors.green,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required List<_GrowthPoint> points,
    required String modeLabel,
    required String unit,
    required WhoSeries? whoUnder24,
    required WhoSeries? whoOver24,
  }) {
    if (points.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cardBackgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.containerBorderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.coral.withValues(alpha: 0.14),
                  child: Icon(_metricIcon, color: AppColors.coral, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum ada data $modeLabel',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Catat pengukuran pertama $babyName untuk melihat posisinya pada kurva standar WHO.',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          height: 1.4,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => context.push(AppRoutes.addGrowth),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                'Catat Pengukuran Pertama',
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final latest = points.last;
    final assessment = _evaluateWhoStatus(
      value: latest.value,
      ageMonths: latest.ageMonths,
      under24: whoUnder24,
      over24: whoOver24,
      unit: unit,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.containerBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.coral.withValues(alpha: 0.14),
                child: Icon(_metricIcon, color: AppColors.coral, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$modeLabel Terakhir',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${latest.value.toStringAsFixed(1)} $unit',
                      style: GoogleFonts.baloo2(
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coral,
                      ),
                    ),
                    Text(
                      '${DateFormatter.formatLong(latest.date)} • Usia ${latest.ageMonths.toStringAsFixed(1)} bln',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: context.hintTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: assessment.label,
                color: assessment.color,
                icon: assessment.icon,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: assessment.color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              assessment.detail,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                height: 1.4,
                color: context.primaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(
    BuildContext context, {
    required List<_GrowthPoint> points,
    required List<FlSpot> medianSpots,
    required List<FlSpot> minus2Spots,
    required List<FlSpot> plus2Spots,
    required double rangeX,
    required double minYChart,
    required double maxYChart,
    required double spanY,
    required String modeLabel,
    required String unit,
  }) {
    final isDark = context.isDarkMode;
    final dividerColor = context.dividerLineColor;
    final axisStyle = GoogleFonts.poppins(
      fontSize: 10,
      color: context.hintTextColor,
    );

    final childSpots = points
        .map((p) => FlSpot(p.ageMonths, p.value))
        .toList();

    // Urutan bar konsisten agar `betweenBarsData` selalu mengacu ke indeks -2SD & +2SD.
    final bars = <LineChartBarData>[];
    final roles = <String>[];

    int? minus2Idx;
    int? plus2Idx;

    if (minus2Spots.isNotEmpty) {
      minus2Idx = bars.length;
      bars.add(
        LineChartBarData(
          spots: minus2Spots,
          isCurved: true,
          color: _whoColor.withValues(alpha: 0.45),
          barWidth: 1.3,
          dashArray: const [5, 5],
          dotData: const FlDotData(show: false),
        ),
      );
      roles.add('Batas -2 SD');
    }

    if (plus2Spots.isNotEmpty) {
      plus2Idx = bars.length;
      bars.add(
        LineChartBarData(
          spots: plus2Spots,
          isCurved: true,
          color: _whoColor.withValues(alpha: 0.45),
          barWidth: 1.3,
          dashArray: const [5, 5],
          dotData: const FlDotData(show: false),
        ),
      );
      roles.add('Batas +2 SD');
    }

    if (medianSpots.isNotEmpty) {
      bars.add(
        LineChartBarData(
          spots: medianSpots,
          isCurved: true,
          color: _whoColor,
          barWidth: 2.2,
          dotData: const FlDotData(show: false),
        ),
      );
      roles.add('Median WHO');
    }

    if (childSpots.isNotEmpty) {
      bars.add(
        LineChartBarData(
          spots: childSpots,
          isCurved: childSpots.length > 2,
          preventCurveOverShooting: true,
          color: AppColors.coral,
          barWidth: 3.5,
          dotData: FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
              radius: 4.5,
              color: AppColors.coral,
              strokeWidth: 2,
              strokeColor: context.cardBackgroundColor,
            ),
          ),
        ),
      );
      roles.add(babyName);
    }

    final betweenBars = (minus2Idx != null && plus2Idx != null)
        ? [
            BetweenBarsData(
              fromIndex: minus2Idx,
              toIndex: plus2Idx,
              color: _whoColor.withValues(alpha: isDark ? 0.14 : 0.11),
            ),
          ]
        : <BetweenBarsData>[];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 16, 14),
      decoration: BoxDecoration(
        color: context.cardBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.containerBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kurva $modeLabel',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.primaryTextColor,
                      ),
                    ),
                    Text(
                      'Referensi WHO (${isLakiLaki ? 'Laki-laki' : 'Perempuan'}) • 0–${rangeX.ceil()} bln',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (points.isNotEmpty)
                Text(
                  'Geser titik untuk detail',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: context.hintTextColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 260,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final chartWidth = math.max(120.0, constraints.maxWidth - 44);
                final maxXTicks = (chartWidth / 52).floor().clamp(3, 7);
                final intervalX = _niceIntervalX(rangeX / maxXTicks);
                final intervalY = _niceIntervalY(spanY);

                return LineChart(
                  LineChartData(
                    clipData: const FlClipData.all(),
                    minX: 0,
                    maxX: rangeX,
                    minY: minYChart,
                    maxY: maxYChart,
                    betweenBarsData: betweenBars,
                    lineTouchData: LineTouchData(
                      handleBuiltInTouches: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) =>
                            isDark ? const Color(0xFF141418) : AppColors.darkText,
                        tooltipRoundedRadius: 10,
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final role = spot.barIndex < roles.length
                                ? roles[spot.barIndex]
                                : '';
                            if (role == 'Batas -2 SD' || role == 'Batas +2 SD') {
                              return null;
                            }
                            final isChild = role == babyName;
                            return LineTooltipItem(
                              '${isChild ? babyName : role}: ${spot.y.toStringAsFixed(1)} $unit\n'
                              'Usia ${spot.x.toStringAsFixed(1)} bln',
                              GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: isChild
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isChild
                                    ? AppColors.coral
                                    : Colors.white,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: intervalY,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: dividerColor.withValues(alpha: 0.7),
                        strokeWidth: 1,
                        dashArray: const [4, 4],
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        axisNameSize: 20,
                        axisNameWidget: Text(
                          'Usia (bulan)',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: context.secondaryTextColor,
                          ),
                        ),
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          interval: intervalX,
                          getTitlesWidget: (value, meta) {
                            if (value < 0 || value > rangeX) {
                              return const SizedBox.shrink();
                            }
                            if (value != 0 && (rangeX - value) < intervalX * 0.35) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              space: 6,
                              child: Text('${value.toInt()} bln', style: axisStyle),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        axisNameSize: 18,
                        axisNameWidget: Text(
                          unit,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: context.secondaryTextColor,
                          ),
                        ),
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: intervalY,
                          getTitlesWidget: (value, meta) {
                            if (value <= minYChart || value >= maxYChart) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              space: 6,
                              child: Text(
                                value.toStringAsFixed(value % 1 == 0 ? 0 : 1),
                                style: axisStyle,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border(
                        left: BorderSide(color: dividerColor, width: 1),
                        bottom: BorderSide(color: dividerColor, width: 1),
                      ),
                    ),
                    lineBarsData: bars,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _LegendItem(
                label: 'Data $babyName',
                swatch: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: AppColors.coral,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              _LegendItem(
                label: 'Rata-rata WHO',
                swatch: Container(
                  width: 16,
                  height: 3,
                  decoration: BoxDecoration(
                    color: _whoColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              _LegendItem(
                label: 'Zona Normal (-2 SD s/d +2 SD)',
                swatch: Container(
                  width: 14,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _whoColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: _whoColor.withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuideCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            size: 18,
            color: AppColors.teal,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Cara membaca: selama titik coral berada di dalam area hijau, pertumbuhan berada pada rentang normal standar WHO. Grafik bersifat indikatif — konsultasikan ke dokter/bidan bila grafik menurun atau keluar zona hijau.',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                height: 1.45,
                color: context.secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
    BuildContext context,
    List<_GrowthPoint> points,
    String unit,
  ) {
    final reversed = points.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Riwayat Pengukuran (${reversed.length})',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: context.primaryTextColor,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: context.cardBackgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.containerBorderColor),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reversed.length,
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: context.dividerLineColor),
            itemBuilder: (_, index) {
              final item = reversed[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormatter.formatLong(item.date),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.primaryTextColor,
                            ),
                          ),
                          Text(
                            'Usia ${item.ageMonths.toStringAsFixed(1)} bulan',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: context.secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${item.value.toStringAsFixed(1)} $unit',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.coral,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static double _niceIntervalX(double raw) {
    if (raw <= 1.0) return 1.0;
    if (raw <= 2.0) return 2.0;
    if (raw <= 3.0) return 3.0;
    if (raw <= 6.0) return 6.0;
    return 12.0;
  }

  static double _niceIntervalY(double span) {
    if (span <= 5) return 1.0;
    if (span <= 15) return 2.0;
    if (span <= 30) return 5.0;
    if (span <= 60) return 10.0;
    return 20.0;
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.swatch});

  final String label;
  final Widget swatch;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: context.secondaryTextColor,
          ),
        ),
      ],
    );
  }
}
