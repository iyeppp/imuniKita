import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/error_state_widget.dart';
import '../../../../widgets/loading_overlay.dart';
import '../../../../widgets/status_badge.dart';
import '../../../baby_profile/presentation/providers/active_baby_provider.dart';
import '../providers/journal_provider.dart';

class JournalListScreen extends ConsumerWidget {
  const JournalListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            'Jurnal Kesehatan',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Tambah Jurnal',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 22),
                onPressed: () => context.push(AppRoutes.addJournal),
              ),
            ),
          ],
        ),
        body: babyAsync.when(
          data: (currentBaby) {
            if (currentBaby == null) {
              return EmptyStateWidget(
                icon: Icons.child_care,
                title: 'Belum ada profil anak',
                message:
                    'Tambahkan profil anak untuk mencatat jurnal kesehatannya.',
                actionLabel: 'Tambah Profil Anak',
                onAction: () => context.push(AppRoutes.addBaby),
              );
            }
            final journalsAsync = ref.watch(
              journalProvider(currentBaby.babyId),
            );

            return journalsAsync.when(
              data: (journals) {
                if (journals.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.book_outlined,
                    title: 'Belum ada catatan jurnal',
                    message:
                        'Catat kondisi harian anak agar riwayat kesehatannya '
                        'terpantau.',
                    actionLabel: 'Tambah Jurnal',
                    onAction: () => context.push(AppRoutes.addJournal),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: journals.length,
                  itemBuilder: (context, index) {
                    final item = journals[index];

                    // Swipe to dismiss and delete functionality wrap
                    return Dismissible(
                      key: Key(item.journalId),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (direction) async {
                        try {
                          await ref
                              .read(
                                journalProvider(currentBaby.babyId).notifier,
                              )
                              .deleteJournal(item.journalId);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Catatan jurnal berhasil dihapus.',
                                ),
                              ),
                            );
                          }
                          return false; // Jangan hapus widget secara manual, biarkan provider rebuild
                        } catch (_) {
                          return false;
                        }
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${item.tanggalCatatan.day}/${item.tanggalCatatan.month}/${item.tanggalCatatan.year}',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: context.secondaryTextColor,
                                    ),
                                  ),
                                  if (item.suhuTubuh != null)
                                    StatusBadge(
                                      label: '${item.suhuTubuh}°C',
                                      color: item.suhuTubuh! >= 37.5
                                          ? AppColors.red
                                          : AppColors.teal,
                                      compact: true,
                                      textColor: context.primaryTextColor,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.isiCatatan,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                              if (item.gejala.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: item.gejala
                                      .map(
                                        (g) => StatusBadge(
                                          label: g,
                                          color: AppColors.teal,
                                          compact: true,
                                          style: StatusBadgeStyle.soft,
                                          textColor: context.primaryTextColor,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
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
