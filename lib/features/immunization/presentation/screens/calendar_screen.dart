import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../widgets/app_bottom_nav_bar.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/error_state_widget.dart';
import '../../../../widgets/loading_overlay.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/vaccine_card.dart';
import '../../../baby_profile/presentation/providers/active_baby_provider.dart';
import '../providers/immunization_provider.dart';
import '../../domain/entities/vaccine_schedule_entity.dart';
import '../widgets/vaccine_status_style.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  final DateTime? initialDate;
  const CalendarScreen({super.key, this.initialDate});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  String _selectedFilter = 'Semua';

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) {
      final target = _dateOnly(widget.initialDate!);
      _focusedDay = target;
      _selectedDay = target;
    } else {
      _focusedDay = _dateOnly(DateTime.now());
      _selectedDay = null;
    }
  }

  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != null && widget.initialDate != oldWidget.initialDate) {
      final target = _dateOnly(widget.initialDate!);
      setState(() {
        _focusedDay = target;
        _selectedDay = target;
        _selectedFilter = 'Semua';
      });
    }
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
        automaticallyImplyLeading: false,
        title: Text(
          'Kalender Imunisasi',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Timeline Imunisasi',
            icon: const Icon(Icons.list_alt),
            onPressed: () => context.push(AppRoutes.vaccineTimeline),
          ),
        ],
      ),
      body: babyAsync.when(
        data: (currentBaby) {
          if (currentBaby == null) {
            return EmptyStateWidget(
              icon: Icons.child_care,
              title: 'Belum ada profil anak',
              message: 'Silakan tambahkan profil anak terlebih dahulu.',
              actionLabel: 'Tambah Profil Anak',
              onAction: () => context.push(AppRoutes.addBaby),
            );
          }

          final schedulesAsync = ref.watch(
            immunizationProvider(currentBaby.babyId),
          );

          // Batasi kalender mulai dari bulan kelahiran bayi (tidak bisa digeser ke sebelum lahir)
          final birthDate = _dateOnly(currentBaby.tanggalLahir);
          final firstDay = DateTime(birthDate.year, birthDate.month, 1);
          final lastDay = DateTime(birthDate.year + 6, 12, 31);

          DateTime effectiveFocusedDay = _focusedDay;
          if (effectiveFocusedDay.isBefore(firstDay)) {
            effectiveFocusedDay = firstDay;
          } else if (effectiveFocusedDay.isAfter(lastDay)) {
            effectiveFocusedDay = lastDay;
          }

          return schedulesAsync.when(
            data: (schedules) {
              // Filtering: prioritas kategori status terlebih dahulu, baru tanggal
              final filteredSchedules = schedules.where((s) {
                if (_selectedFilter == 'Terjadwal') return s.status == VaccineStatus.belum;
                if (_selectedFilter == 'Selesai') return s.status == VaccineStatus.selesai;
                if (_selectedFilter == 'Terlewat') return s.status == VaccineStatus.terlewat;
                if (_selectedDay != null) return isSameDay(s.tanggalTarget, _selectedDay!);
                return true;
              }).toList();

              // Events specific day finder untuk marker kalender
              List<VaccineScheduleEntity> getEventsForDay(DateTime day) {
                return schedules
                    .where((s) => isSameDay(s.tanggalTarget, day))
                    .toList();
              }

              return Column(
                children: [
                  // Card Kalender Interaktif
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.cardBackgroundColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.containerBorderColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TableCalendar<VaccineScheduleEntity>(
                      key: ValueKey(
                        '${effectiveFocusedDay.year}-${effectiveFocusedDay.month}',
                      ),
                      firstDay: firstDay,
                      lastDay: lastDay,
                      focusedDay: effectiveFocusedDay,
                      calendarFormat: _calendarFormat,
                      rowHeight: 42,
                      daysOfWeekHeight: 20,
                      selectedDayPredicate: (day) =>
                          _selectedDay != null && isSameDay(_selectedDay, day),
                      eventLoader: getEventsForDay,
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _selectedFilter = 'Semua';
                          _focusedDay = focusedDay;
                        });
                      },
                      onFormatChanged: (format) {
                        setState(() {
                          _calendarFormat = format;
                        });
                      },
                      onPageChanged: (focusedDay) {
                        setState(() {
                          _focusedDay = focusedDay;
                        });
                      },
                      onHeaderTapped: (focusedDay) async {
                        final candidate = _selectedDay ?? focusedDay;
                        final initial = candidate.isBefore(birthDate)
                            ? birthDate
                            : (candidate.isAfter(lastDay) ? lastDay : candidate);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: initial,
                          firstDate: birthDate,
                          lastDate: lastDay,
                        );
                        if (picked == null || !mounted) return;
                        setState(() {
                          _focusedDay = _dateOnly(picked);
                          _selectedDay = _focusedDay;
                          _selectedFilter = 'Semua';
                        });
                      },
                      headerStyle: HeaderStyle(
                        titleCentered: true,
                        formatButtonVisible: false,
                        titleTextStyle: GoogleFonts.baloo2(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.teal,
                        ),
                        leftChevronIcon: const Icon(
                          Icons.chevron_left,
                          color: AppColors.teal,
                        ),
                        rightChevronIcon: const Icon(
                          Icons.chevron_right,
                          color: AppColors.teal,
                        ),
                      ),
                      calendarStyle: CalendarStyle(
                        todayDecoration: const BoxDecoration(shape: BoxShape.circle),
                        todayTextStyle: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                        selectedDecoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.teal,
                        ),
                        selectedTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      calendarBuilders: CalendarBuilders(
                        markerBuilder: (context, date, events) {
                          if (events.isEmpty) return const SizedBox();
                          return Positioned(
                            bottom: 2,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: events.take(4).map((event) {
                                final dotColor = VaccineStatusStyle.color(
                                  event.status,
                                );
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1.5,
                                  ),
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: dotColor,
                                  ),
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Filter status chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: ['Semua', 'Terjadwal', 'Selesai', 'Terlewat']
                          .map((filter) {
                            final isSelected = filter == 'Semua'
                                ? (_selectedFilter == 'Semua' && _selectedDay == null)
                                : (_selectedFilter == filter);
                            return Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: FilterChip(
                                label: Text(filter),
                                selected: isSelected,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedDay = null;
                                    _selectedFilter =
                                        (filter == 'Semua' || isSelected)
                                            ? 'Semua'
                                            : filter;
                                  });
                                },
                                selectedColor: AppColors.teal,
                                checkmarkColor: Colors.white,
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          })
                          .toList(),
                    ),
                  ),

                  // Info Tanggal Jadwal
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _selectedFilter != 'Semua'
                            ? 'Jadwal $_selectedFilter (${filteredSchedules.length})'
                            : (_selectedDay != null
                                ? 'Jadwal: ${DateFormatter.formatLong(_selectedDay!)}'
                                : 'Semua Jadwal (${filteredSchedules.length})'),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: context.primaryTextColor,
                        ),
                      ),
                    ),
                  ),

                  // Daftar jadwal yang sesuai
                  Expanded(
                    child: filteredSchedules.isEmpty
                        ? EmptyStateWidget(
                            icon: Icons.event_available,
                            title: _selectedFilter != 'Semua'
                                ? 'Tidak ada jadwal "$_selectedFilter"'
                                : 'Tidak ada jadwal',
                            message: _selectedFilter != 'Semua'
                                ? 'Coba pilih filter status atau tanggal lain.'
                                : (_selectedDay != null
                                    ? 'Tidak ada jadwal pada tanggal\n${DateFormatter.formatLong(_selectedDay!)}'
                                    : 'Belum ada data jadwal imunisasi.'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            itemCount: filteredSchedules.length,
                            itemBuilder: (context, index) {
                              final item = filteredSchedules[index];
                              final warnaStatus = VaccineStatusStyle.color(
                                item.status,
                              );

                              return VaccineCard(
                                schedule: item,
                                compact: true,
                                showDescription: false,
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                backgroundColor: warnaStatus.withValues(
                                  alpha: 0.12,
                                ),
                                trailing: StatusBadge(
                                  label: item.status,
                                  color: warnaStatus,
                                  compact: true,
                                ),
                                onTap: () => context.push(
                                  '/calendar/detail/${item.scheduleId}',
                                ),
                              );
                            },
                          ),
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
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 1),
    ),
  );
}
}
