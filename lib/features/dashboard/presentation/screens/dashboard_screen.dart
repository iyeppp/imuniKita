import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/sync/sync_revision_provider.dart';
import '../../../../core/utils/age_calculator.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../injection/dependency_injection.dart';
import '../../../../widgets/app_bottom_nav_bar.dart';
import '../../../../widgets/baby_avatar.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/error_state_widget.dart';
import '../../../../widgets/loading_overlay.dart';
import '../../../baby_profile/domain/entities/baby_entity.dart';
import '../../../baby_profile/presentation/providers/active_baby_provider.dart';
import '../../../baby_profile/presentation/providers/baby_provider.dart';
import '../../../education/data/models/article_model.dart';
import '../../../education/presentation/providers/education_provider.dart';
import '../../../growth/domain/entities/growth_record_entity.dart';
import '../../../growth/presentation/providers/growth_provider.dart';
import '../../../immunization/domain/entities/vaccine_schedule_entity.dart';
import '../../../immunization/presentation/providers/immunization_provider.dart';

String _getGreeting() {
  final hour = DateTime.now().hour;
  if (hour < 11) return 'Selamat Pagi! 🌤️';
  if (hour < 15) return 'Selamat Siang! ☀️';
  if (hour < 18) return 'Selamat Sore! 🌇';
  return 'Selamat Malam! 🌙';
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final PageController _bannerController = PageController();
  int _bannerIndex = 0;

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final babyAsync = ref.watch(activeBabyProvider);
    final babies = ref.watch(babyNotifierProvider).valueOrNull ?? const [];
    final isDark = context.isDarkMode;
    final pageBg = Theme.of(context).scaffoldBackgroundColor;
    final sheetBg = isDark ? const Color(0xFF1A1A20) : Colors.white;

    return Scaffold(
      backgroundColor: sheetBg,
      body: babyAsync.when(
        data: (currentBaby) {
          if (currentBaby == null) {
            return SafeArea(
              child: Container(
                color: pageBg,
                child: EmptyStateWidget(
                  icon: Icons.child_care,
                  title: 'Belum ada profil anak',
                  message:
                      'Tambahkan profil anak untuk mulai memantau jadwal '
                      'imunisasi dan tumbuh kembangnya.',
                  actionLabel: 'Tambah Profil Anak',
                  onAction: () => context.go(AppRoutes.addBaby),
                ),
              ),
            );
          }

          final schedulesAsync = ref.watch(
            immunizationProvider(currentBaby.babyId),
          );
          final growthAsync = ref.watch(growthProvider(currentBaby.babyId));
          final articles = ref.watch(educationArtikelProvider);

          final schedules = schedulesAsync.valueOrNull ?? const [];
          final records = growthAsync.valueOrNull ?? const [];

          return RefreshIndicator(
            onRefresh: () async {
              final uid = await LocalStorageService.getCurrentUserId();
              if (uid != null && uid.isNotEmpty) {
                final pulled = await ref
                    .read(syncManagerProvider)
                    .pullAll(uid, force: true);
                if (pulled) {
                  ref.read(syncRevisionProvider.notifier).state++;
                }
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: pageBg,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                        child: Column(
                          children: [
                            _buildHeaderBar(context),
                            const SizedBox(height: 14),
                            _buildHeroBannerCarousel(
                              context,
                              schedules: schedules,
                              isLoadingSchedules: schedulesAsync.isLoading,
                              articles: articles.take(3).toList(),
                            ),
                            const SizedBox(height: 16),
                            _buildTabbedChildCard(
                              context,
                              currentBaby: currentBaby,
                              allBabies: babies.isNotEmpty
                                  ? babies
                                  : [currentBaby],
                              schedules: schedules,
                              records: records,
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _showBabySelector(
                                context,
                                ref,
                                currentBaby.babyId,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Lihat Semua Anak',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.coral,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.coral,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    color: pageBg,
                    child: _buildBottomServiceSheet(context),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => SafeArea(
          child: Container(color: pageBg, child: const AppLoadingIndicator()),
        ),
        error: (err, _) => SafeArea(
          child: Container(
            color: pageBg,
            child: ErrorStateWidget(
              message: '$err',
              onRetry: () => ref.invalidate(activeBabyProvider),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildHeaderBar(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _getGreeting(),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: context.secondaryTextColor,
            ),
          ),
          Text(
            'ImuniKita',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: context.primaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBannerCarousel(
    BuildContext context, {
    required List<VaccineScheduleEntity> schedules,
    required bool isLoadingSchedules,
    required List<ArticleModel> articles,
  }) {
    final isDark = context.isDarkMode;
    final slides = <Widget>[
      _buildVaccineSlide(
        context,
        schedules: schedules,
        isLoading: isLoadingSchedules,
      ),
      for (final article in articles) _buildArticleSlide(context, article),
    ];

    return Column(
      children: [
        SizedBox(
          height: 148,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: slides.length,
            onPageChanged: (index) => setState(() => _bannerIndex = index),
            itemBuilder: (_, index) => slides[index],
          ),
        ),
        if (slides.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(slides.length, (i) {
              final active = i == _bannerIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.coral
                      : (isDark ? Colors.white : AppColors.darkText).withValues(
                          alpha: 0.22,
                        ),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildVaccineSlide(
    BuildContext context, {
    required List<VaccineScheduleEntity> schedules,
    required bool isLoading,
  }) {
    final isDark = context.isDarkMode;
    if (isLoading) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? context.cardBackgroundColor : AppColors.coral,
          borderRadius: BorderRadius.circular(18),
          border: isDark
              ? Border.all(color: context.containerBorderColor)
              : null,
        ),
        child: const Center(child: AppLoadingIndicator(size: 26)),
      );
    }

    final upcoming = schedules
        .where((s) => s.status == VaccineStatus.belum)
        .toList();

    late final String tag;
    late final String title;
    late final String subtitle;
    late final String cta;
    late final Color badgeColor;
    late final VoidCallback onTap;

    if (upcoming.isEmpty) {
      final unfinishedCount = schedules
          .where((s) => s.status != VaccineStatus.selesai)
          .length;
      final allDone = schedules.isNotEmpty && unfinishedCount == 0;
      tag = allDone
          ? 'Imunisasi Lengkap'
          : (unfinishedCount > 0 ? 'Perlu Perhatian' : 'Jadwal Vaksin');
      title = allDone
          ? 'Semua imunisasi telah diselesaikan! 🎉'
          : unfinishedCount > 0
          ? 'Ada $unfinishedCount imunisasi belum selesai'
          : 'Belum ada jadwal imunisasi';
      subtitle = allDone
          ? 'Catatan vaksin anak sudah lengkap di kalender.'
          : unfinishedCount > 0
          ? 'Periksa jadwal yang terlewat dan catat bila sudah diberikan.'
          : 'Buka kalender untuk melihat jadwal vaksinasi anak.';
      cta = 'Buka Kalender';
      badgeColor = unfinishedCount > 0 ? AppColors.red : AppColors.teal;
      onTap = () => context.go(AppRoutes.calendar);
    } else {
      final next = upcoming.first;
      final daysLeft = next.tanggalTarget.difference(DateTime.now()).inDays;
      tag = daysLeft <= 0
          ? 'Jadwal Hari Ini'
          : (daysLeft < 7 ? '$daysLeft Hari Lagi' : 'Jadwal Terdekat');
      title = next.namaVaksin;
      subtitle =
          'Target: ${DateFormatter.formatLong(next.tanggalTarget)} • ${next.deskripsi}';
      cta = 'Lihat di Kalender';
      badgeColor = daysLeft < 7 ? AppColors.red : AppColors.teal;
      onTap = () => context.push(
        '${AppRoutes.calendar}?date=${next.tanggalTarget.toIso8601String()}',
        extra: next.tanggalTarget,
      );
    }

    final cardBg = isDark ? context.cardBackgroundColor : AppColors.coral;
    final titleColor = isDark ? context.primaryTextColor : Colors.white;
    final subColor = isDark
        ? context.secondaryTextColor
        : Colors.white.withValues(alpha: 0.9);
    final ctaColor = isDark ? AppColors.coral : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: isDark
              ? Border.all(color: AppColors.coral.withValues(alpha: 0.45))
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? badgeColor : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.coral,
                      ),
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: 19,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11.5, color: subColor),
                  ),
                  Row(
                    children: [
                      Text(
                        cta,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ctaColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: ctaColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.coral.withValues(alpha: 0.14)
                    : Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.vaccines_rounded,
                color: isDark ? AppColors.coral : Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleSlide(BuildContext context, ArticleModel article) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? context.cardBackgroundColor : AppColors.teal;
    final titleColor = isDark ? context.primaryTextColor : Colors.white;
    final subColor = isDark
        ? context.secondaryTextColor
        : Colors.white.withValues(alpha: 0.9);
    final ctaColor = isDark ? AppColors.teal : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => context.push('/education/article/${article.articleId}'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: isDark
              ? Border.all(color: AppColors.teal.withValues(alpha: 0.45))
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.teal : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Edukasi • ${article.kategori}',
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.tealDark,
                      ),
                    ),
                  ),
                  Text(
                    article.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: 18,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  Text(
                    article.ringkasan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11.5, color: subColor),
                  ),
                  Row(
                    children: [
                      Text(
                        'Baca Sekarang',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ctaColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: ctaColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.teal.withValues(alpha: 0.14)
                    : Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: isDark ? AppColors.teal : Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabbedChildCard(
    BuildContext context, {
    required BabyEntity currentBaby,
    required List<BabyEntity> allBabies,
    required List<VaccineScheduleEntity> schedules,
    required List<GrowthRecordEntity> records,
  }) {
    final total = schedules.length;
    final doneCount = schedules
        .where((s) => s.status == VaccineStatus.selesai)
        .length;
    final overdueCount = schedules
        .where((s) => s.status == VaccineStatus.terlewat)
        .length;
    final upcomingCount = schedules
        .where((s) => s.status == VaccineStatus.belum)
        .length;
    final percent = total > 0 ? ((doneCount / total) * 100).round() : 0;
    final latestGrowth = records.isNotEmpty ? records.last : null;

    return _UnifiedTabbedChildCard(
      currentBaby: currentBaby,
      allBabies: allBabies,
      doneCount: doneCount,
      total: total,
      overdueCount: overdueCount,
      upcomingCount: upcomingCount,
      percent: percent,
      latestGrowth: latestGrowth,
      onSelectBaby: (babyId) =>
          ref.read(activeBabyProvider.notifier).selectBaby(babyId),
      onAddBaby: () => context.push(AppRoutes.addBaby),
      onEditBaby: () => context.push('/baby/detail/${currentBaby.babyId}'),
      onTapVaccines: () => context.go(AppRoutes.calendar),
      onTapGrowth: () => context.push(AppRoutes.addGrowth),
    );
  }

  Widget _buildBottomServiceSheet(BuildContext context) {
    final isDark = context.isDarkMode;
    final sheetBg = isDark ? const Color(0xFF1A1A20) : Colors.white;
    final tileBg = isDark ? const Color(0xFF24242C) : const Color(0xFFF5F6F8);
    final labelColor = context.primaryTextColor;

    final services = [
      (
        label: 'Kalender\nVaksin',
        icon: Icons.calendar_month_rounded,
        color: AppColors.teal,
        badge: null,
        route: AppRoutes.calendar,
        push: false,
      ),
      (
        label: 'Grafik\nWHO',
        icon: Icons.bar_chart_rounded,
        color: AppColors.coral,
        badge: null,
        route: AppRoutes.growth,
        push: true,
      ),
      (
        label: 'Catat\nUkur',
        icon: Icons.monitor_weight_rounded,
        color: const Color(0xFFF97316),
        badge: '+',
        route: AppRoutes.addGrowth,
        push: true,
      ),
      (
        label: 'Jurnal\nSehat',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFF59E0B),
        badge: null,
        route: AppRoutes.journal,
        push: true,
      ),
      (
        label: 'Catat\nJurnal',
        icon: Icons.edit_note_rounded,
        color: const Color(0xFFEC4899),
        badge: '+',
        route: AppRoutes.addJournal,
        push: true,
      ),
      (
        label: 'Edukasi\n& Kuis',
        icon: Icons.school_rounded,
        color: const Color(0xFF8B5CF6),
        badge: null,
        route: AppRoutes.education,
        push: true,
      ),
      (
        label: 'ImuniBot\nAI',
        icon: Icons.smart_toy_rounded,
        color: const Color(0xFF0EA5E9),
        badge: 'AI',
        route: AppRoutes.chatbot,
        push: false,
      ),
      (
        label: 'Direktori\nFaskes',
        icon: Icons.local_hospital_rounded,
        color: AppColors.green,
        badge: null,
        route: AppRoutes.faskes,
        push: false,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: context.containerBorderColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var rowIdx = 0; rowIdx < 2; rowIdx++) ...[
            if (rowIdx > 0) const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < 4; col++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final item = services[rowIdx * 4 + col];
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => item.push
                              ? context.push(item.route)
                              : context.go(item.route),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 54,
                                      height: 54,
                                      decoration: BoxDecoration(
                                        color: tileBg,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: item.color,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Icon(
                                            item.icon,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (item.badge != null)
                                      Positioned(
                                        right: -3,
                                        bottom: -3,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF121212)
                                                : AppColors.darkText,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: sheetBg,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Text(
                                            item.badge!,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    height: 1.2,
                                    fontWeight: FontWeight.w500,
                                    color: labelColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go(AppRoutes.chatbot),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: context.cardBackgroundColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.coral.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.coral,
                    child: Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi! Ada pertanyaan soal imunisasi?',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: context.primaryTextColor,
                          ),
                        ),
                        Text(
                          'Tanya ImuniBot AI kapan saja',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.coral,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBabySelector(
    BuildContext context,
    WidgetRef ref,
    String currentBabyId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final babiesAsync = ref.watch(babyNotifierProvider);
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.75,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pilih Profil Anak',
                            style: GoogleFonts.baloo2(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: context.primaryTextColor,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Flexible(
                        child: babiesAsync.when(
                          data: (babies) {
                            if (babies.isEmpty) {
                              return const EmptyStateWidget(
                                icon: Icons.child_care,
                                title: 'Belum ada data anak',
                              );
                            }
                            return ListView.separated(
                              shrinkWrap: true,
                              itemCount: babies.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, index) {
                                final baby = babies[index];
                                final isSelected = baby.babyId == currentBabyId;

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                    horizontal: 6,
                                  ),
                                  leading: BabyAvatar(
                                    radius: 22,
                                    name: baby.namaAnak,
                                    photoPath: baby.fotoProfilPath,
                                  ),
                                  title: Text(
                                    baby.namaAnak,
                                    style: GoogleFonts.poppins(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.teal
                                          : context.primaryTextColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${baby.jenisKelamin == "L" ? "Laki-laki" : "Perempuan"} • ${AgeCalculator.label(baby.tanggalLahir)}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: context.secondaryTextColor,
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? const Icon(
                                          Icons.check_circle,
                                          color: AppColors.teal,
                                        )
                                      : null,
                                  onTap: () {
                                    ref
                                        .read(activeBabyProvider.notifier)
                                        .selectBaby(baby.babyId);
                                    Navigator.pop(ctx);
                                  },
                                );
                              },
                            );
                          },
                          loading: () => const Padding(
                            padding: EdgeInsets.all(16),
                            child: AppLoadingIndicator(size: 28),
                          ),
                          error: (e, _) => ErrorStateWidget(
                            compact: true,
                            title: 'Gagal memuat daftar anak',
                            message: '$e',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          side: const BorderSide(color: AppColors.teal),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add, color: AppColors.teal),
                        label: Text(
                          'Tambah Profil Anak',
                          style: GoogleFonts.poppins(
                            color: AppColors.teal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.push(AppRoutes.addBaby);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _UnifiedTabbedChildCard extends StatefulWidget {
  const _UnifiedTabbedChildCard({
    required this.currentBaby,
    required this.allBabies,
    required this.doneCount,
    required this.total,
    required this.overdueCount,
    required this.upcomingCount,
    required this.percent,
    required this.latestGrowth,
    required this.onSelectBaby,
    required this.onAddBaby,
    required this.onEditBaby,
    required this.onTapVaccines,
    required this.onTapGrowth,
  });

  final BabyEntity currentBaby;
  final List<BabyEntity> allBabies;
  final int doneCount;
  final int total;
  final int overdueCount;
  final int upcomingCount;
  final int percent;
  final GrowthRecordEntity? latestGrowth;
  final ValueChanged<String> onSelectBaby;
  final VoidCallback onAddBaby;
  final VoidCallback onEditBaby;
  final VoidCallback onTapVaccines;
  final VoidCallback onTapGrowth;

  @override
  State<_UnifiedTabbedChildCard> createState() =>
      _UnifiedTabbedChildCardState();
}

class _UnifiedTabbedChildCardState extends State<_UnifiedTabbedChildCard> {
  static const double _tabHeight = 38.0;

  final GlobalKey _containerKey = GlobalKey();
  final Map<String, GlobalKey> _tabKeys = {};
  double? _activeLeft;
  double? _activeRight;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant _UnifiedTabbedChildCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleMeasure();
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureActiveTab();
    });
  }

  void _measureActiveTab() {
    final containerObj = _containerKey.currentContext?.findRenderObject();
    final tabKey = _tabKeys[widget.currentBaby.babyId];
    final tabObj = tabKey?.currentContext?.findRenderObject();

    if (containerObj is! RenderBox || tabObj is! RenderBox) return;
    if (!containerObj.hasSize || !tabObj.hasSize) return;

    final offset = tabObj.localToGlobal(Offset.zero, ancestor: containerObj);
    final nextLeft = offset.dx;
    final nextRight = offset.dx + tabObj.size.width;

    if (_activeLeft != nextLeft || _activeRight != nextRight) {
      setState(() {
        _activeLeft = nextLeft;
        _activeRight = nextRight;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = context.cardBackgroundColor;
    final cardBorder = context.containerBorderColor;

    return CustomPaint(
      key: _containerKey,
      painter: _FolderCardPainter(
        tabHeight: _tabHeight,
        activeLeft: _activeLeft,
        activeRight: _activeRight,
        fillColor: cardBg,
        borderColor: cardBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _tabHeight,
            child: NotificationListener<ScrollNotification>(
              onNotification: (_) {
                _measureActiveTab();
                return false;
              },
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final baby in widget.allBabies)
                      GestureDetector(
                        key: _tabKeys.putIfAbsent(baby.babyId, GlobalKey.new),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (baby.babyId != widget.currentBaby.babyId) {
                            widget.onSelectBaby(baby.babyId);
                          }
                        },
                        child: Container(
                          height: _tabHeight,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          alignment: Alignment.center,
                          child: Text(
                            baby.namaAnak,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight:
                                  baby.babyId == widget.currentBaby.babyId
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: baby.babyId == widget.currentBaby.babyId
                                  ? context.primaryTextColor
                                  : context.secondaryTextColor,
                            ),
                          ),
                        ),
                      ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onAddBaby,
                      child: Container(
                        height: _tabHeight,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        child: Text(
                          '+ Anak',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.coral,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.currentBaby.jenisKelamin == "L" ? "Laki-laki" : "Perempuan"} • ${AgeCalculator.label(widget.currentBaby.tanggalLahir)}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: widget.onEditBaby,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: context.containerBorderColor,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.currentBaby.namaAnak,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.primaryTextColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.edit_outlined,
                              size: 13,
                              color: context.secondaryTextColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.percent}% vaksin',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Lahir ${DateFormatter.formatLong(widget.currentBaby.tanggalLahir)}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: context.secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: widget.onTapVaccines,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Progres Vaksin',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${widget.doneCount}/${widget.total}',
                                      style: GoogleFonts.baloo2(
                                        fontSize: 22,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.coral,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const _MiniPlusBadge(color: AppColors.coral),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.overdueCount > 0
                                    ? '${widget.overdueCount} terlewat'
                                    : '${widget.upcomingCount} terjadwal',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: widget.overdueCount > 0
                                      ? AppColors.red
                                      : context.secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: context.dividerLineColor,
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: widget.onTapGrowth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Berat Badan',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget.latestGrowth != null
                                          ? '${widget.latestGrowth!.beratBadan} kg'
                                          : 'Belum ada',
                                      style: GoogleFonts.baloo2(
                                        fontSize: widget.latestGrowth != null
                                            ? 22
                                            : 17,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: context.primaryTextColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const _MiniPlusBadge(color: AppColors.teal),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.latestGrowth != null
                                    ? 'Tinggi ${widget.latestGrowth!.tinggiBadan} cm'
                                    : 'Catat pertumbuhan',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderCardPainter extends CustomPainter {
  const _FolderCardPainter({
    required this.tabHeight,
    required this.activeLeft,
    required this.activeRight,
    required this.fillColor,
    required this.borderColor,
  });

  final double tabHeight;
  final double? activeLeft;
  final double? activeRight;
  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = 18.0;
    const tr = 12.0;
    const fillet = 10.0;

    final Path path;
    final leftRaw = activeLeft;
    final rightRaw = activeRight;

    if (leftRaw == null ||
        rightRaw == null ||
        rightRaw <= tr ||
        leftRaw >= w - tr) {
      path = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, tabHeight, w, h - tabHeight),
            const Radius.circular(r),
          ),
        );
    } else {
      final left = leftRaw.clamp(0.0, w - tr * 2);
      final right = rightRaw.clamp(left + tr * 2, w);
      final isFlushLeft = left <= 4.0;
      final isFlushRight = right >= w - 4.0;

      path = Path();
      if (isFlushLeft) {
        path.moveTo(0, h - r);
        path.lineTo(0, tr);
        path.quadraticBezierTo(0, 0, tr, 0);
      } else {
        final fLeft = math.min(fillet, math.max(0.0, left - r));
        path.moveTo(0, h - r);
        path.lineTo(0, tabHeight + r);
        path.quadraticBezierTo(0, tabHeight, r, tabHeight);
        path.lineTo(left - fLeft, tabHeight);
        path.quadraticBezierTo(left, tabHeight, left, tabHeight - fLeft);
        path.lineTo(left, tr);
        path.quadraticBezierTo(left, 0, left + tr, 0);
      }

      path.lineTo(right - tr, 0);
      path.quadraticBezierTo(right, 0, right, tr);

      if (isFlushRight) {
        path.lineTo(w, h - r);
      } else {
        final fRight = math.min(fillet, math.max(0.0, (w - r) - right));
        path.lineTo(right, tabHeight - fRight);
        path.quadraticBezierTo(right, tabHeight, right + fRight, tabHeight);
        path.lineTo(w - r, tabHeight);
        path.quadraticBezierTo(w, tabHeight, w, tabHeight + r);
        path.lineTo(w, h - r);
      }

      path.quadraticBezierTo(w, h, w - r, h);
      path.lineTo(r, h);
      path.quadraticBezierTo(0, h, 0, h - r);
      path.close();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _FolderCardPainter oldDelegate) {
    return oldDelegate.activeLeft != activeLeft ||
        oldDelegate.activeRight != activeRight ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor;
  }
}

class _MiniPlusBadge extends StatelessWidget {
  const _MiniPlusBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const Icon(Icons.add, size: 13, color: Colors.white),
    );
  }
}
