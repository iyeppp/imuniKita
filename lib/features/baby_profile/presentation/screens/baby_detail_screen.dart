import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/age_calculator.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../injection/dependency_injection.dart';
import '../../../../widgets/baby_avatar.dart';
import '../../../../widgets/confirm_dialog.dart';
import '../../../../widgets/custom_text_field.dart';
import '../../../../widgets/empty_state_widget.dart';
import '../../../../widgets/error_state_widget.dart';
import '../../../../widgets/loading_overlay.dart';
import '../../../../widgets/section_header.dart';
import '../../../../widgets/status_badge.dart';
import '../../../growth/presentation/providers/growth_provider.dart';
import '../../../health_journal/presentation/providers/journal_provider.dart';
import '../../../immunization/presentation/providers/immunization_provider.dart';
import '../../domain/entities/baby_entity.dart';
import '../providers/active_baby_provider.dart';
import '../providers/baby_provider.dart';

/// Kelola satu profil bayi —.
class BabyDetailScreen extends ConsumerWidget {
  const BabyDetailScreen({super.key, required this.babyId});

  final String babyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final babyAsync = ref.watch(babyByIdProvider(babyId));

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
                : context.go(AppRoutes.settings),
          ),
          title: Text(
            'Kelola Profil Anak',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
        ),
        body: babyAsync.when(
          data: (baby) {
            if (baby == null) {
              return const EmptyStateWidget(
                icon: Icons.child_care,
                title: 'Profil anak tidak ditemukan',
                message: 'Profil anak ini mungkin sudah dihapus.',
              );
            }
            return _FormKelolaBayi(baby: baby);
          },
          loading: () => const AppLoadingIndicator(),
          error: (err, _) =>
              ErrorStateWidget(message: 'Gagal memuat profil anak: $err'),
        ),
      ),
    );
  }
}

class _FormKelolaBayi extends ConsumerStatefulWidget {
  const _FormKelolaBayi({required this.baby});

  final BabyEntity baby;

  @override
  ConsumerState<_FormKelolaBayi> createState() => _FormKelolaBayiState();
}

class _FormKelolaBayiState extends ConsumerState<_FormKelolaBayi> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nama = TextEditingController(
    text: widget.baby.namaAnak,
  );
  late DateTime _tanggalLahir = widget.baby.tanggalLahir;
  late String _jenisKelamin = widget.baby.jenisKelamin;

  bool _menyimpan = false;
  bool _menghapus = false;

  /// Foto baru dari galeri (path cache image_picker), belum disimpan.
  String? _fotoBaru;

  /// Pengguna memilih menghapus foto profil (diterapkan saat Simpan).
  bool _hapusFoto = false;

  bool get _fotoBerubah => _fotoBaru != null || _hapusFoto;

  /// Foto yang ditampilkan di avatar: pratinjau pilihan baru, kosong bila
  /// akan dihapus, atau foto tersimpan saat ini.
  String? get _fotoTampil =>
      _hapusFoto ? null : (_fotoBaru ?? widget.baby.fotoProfilPath);

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  bool get _tanggalLahirBerubah =>
      !_samaTanggal(_tanggalLahir, widget.baby.tanggalLahir);

  static bool _samaTanggal(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _tanggalLahir = picked);
    }
  }

  Future<void> _pilihFoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 75,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _fotoBaru = picked.path;
        _hapusFoto = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka galeri: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  /// Bottom sheet pilihan foto: ganti dari galeri, hapus, atau batalkan.
  Future<void> _bukaOpsiFoto() async {
    final adaFoto = _fotoTampil != null && _fotoTampil!.isNotEmpty;
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(adaFoto ? 'Ganti dari galeri' : 'Pilih dari galeri'),
              onTap: () => Navigator.of(sheetContext).pop('galeri'),
            ),
            if (adaFoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text(
                  'Hapus foto',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.of(sheetContext).pop('hapus'),
              ),
            if (_fotoBerubah)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text('Batalkan perubahan foto'),
                onTap: () => Navigator.of(sheetContext).pop('batal'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || pilihan == null) return;
    switch (pilihan) {
      case 'galeri':
        await _pilihFoto();
      case 'hapus':
        setState(() {
          _fotoBaru = null;
          _hapusFoto = (widget.baby.fotoProfilPath ?? '').isNotEmpty;
        });
      case 'batal':
        setState(() {
          _fotoBaru = null;
          _hapusFoto = false;
        });
    }
  }

  /// Terapkan perubahan foto ke entity yang akan disimpan.
  ///
  /// Foto baru disalin ke `<docs>/baby_photos/<babyId>.jpg`. Path-nya bisa sama
  /// dengan foto lama, jadi cache gambar Flutter untuk path itu dibuang agar
  /// avatar di semua layar menampilkan foto baru. Menghapus foto cukup
  /// mengosongkan path: `BabyRepositoryImpl.updateBaby` menghapus file lamanya.
  Future<BabyEntity> _terapkanFoto(BabyEntity baby) async {
    if (_hapusFoto) {
      return baby.copyWith(clearFotoProfilPath: true);
    }
    final baru = _fotoBaru;
    if (baru == null) return baby;
    final path = await ref
        .read(photoStorageServiceProvider)
        .savePhoto(File(baru), baby.babyId);
    await FileImage(File(path)).evict();
    return baby.copyWith(fotoProfilPath: path);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _menyimpan = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final babyId = widget.baby.babyId;
    final nama = _nama.text.trim();
    final tanggalBerubah = _tanggalLahirBerubah;

    try {
      final diperbarui = await _terapkanFoto(
        widget.baby.copyWith(
          namaAnak: nama,
          tanggalLahir: _tanggalLahir,
          jenisKelamin: _jenisKelamin,
        ),
      );
      await ref.read(babyNotifierProvider.notifier).updateBaby(diperbarui);

      // Tanggal lahir berubah → seluruh jadwal imunisasi harus dihitung ulang, kalau tidak tanggal target vaksin tetap mengikuti tanggal lahir lama.
      var jumlahJadwal = 0;
      if (tanggalBerubah) {
        jumlahJadwal = await _hitungUlangJadwal(babyId, nama);
      }

      ref.invalidate(babyByIdProvider(babyId));

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tanggalBerubah
                ? 'Profil diperbarui & $jumlahJadwal jadwal imunisasi dihitung ulang.'
                : 'Profil ${widget.baby.namaAnak} berhasil diperbarui.',
          ),
          backgroundColor: AppColors.green,
        ),
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is Failure ? e.message : 'Gagal menyimpan profil: $e',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  /// Bersihkan jadwal lama lalu bangun ulang seluruh jadwal dari tanggal lahir baru.
  Future<int> _hitungUlangJadwal(String babyId, String nama) async {
    await ref.read(immunizationProvider(babyId).notifier).deleteAllForBaby();

    // Generate + penjadwalan pengingat lewat satu use case bersama.
    final jadwal = await ref
        .read(syncBabyScheduleUseCaseProvider)
        .execute(babyId: babyId, namaAnak: nama, tanggalLahir: _tanggalLahir);

    return jadwal.length;
  }

  Future<void> _jadikanAktif() async {
    await ref.read(activeBabyProvider.notifier).selectBaby(widget.baby.babyId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.baby.namaAnak} kini menjadi anak aktif.'),
        backgroundColor: AppColors.green,
      ),
    );
  }

  Future<void> _hapus() async {
    final konfirmasi = await ConfirmDialog.show(
      context: context,
      title: 'Hapus profil ${widget.baby.namaAnak}?',
      message:
          'Jadwal imunisasi, rekam pertumbuhan, dan jurnal kesehatan anak ini '
          'ikut terhapus permanen dan tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!konfirmasi || !mounted) return;

    setState(() => _menghapus = true);

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final babyId = widget.baby.babyId;
    final nama = widget.baby.namaAnak;

    try {
      await ref.read(immunizationProvider(babyId).notifier).deleteAllForBaby();
      await ref.read(growthProvider(babyId).notifier).deleteAllForBaby();
      await ref.read(journalProvider(babyId).notifier).deleteAllForBaby();
      await ref.read(babyNotifierProvider.notifier).deleteBaby(babyId);

      messenger.showSnackBar(
        SnackBar(
          content: Text('Profil $nama beserta seluruh datanya telah dihapus.'),
          backgroundColor: AppColors.green,
        ),
      );
      router.go(AppRoutes.settings);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menghapus = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is Failure ? e.message : 'Gagal menghapus profil: $e',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nama = _nama.text.trim();
    final aktif =
        ref.watch(activeBabyProvider).asData?.value?.babyId ==
        widget.baby.babyId;
    final sibuk = _menyimpan || _menghapus;

    return LoadingOverlay(
      isLoading: sibuk,
      message: 'Memproses…',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ringkasan bayi
              Card(
                elevation: 0,
                color: AppColors.teal.withValues(alpha: 0.10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _AvatarBisaDiubah(
                        name: widget.baby.namaAnak,
                        photoPath: _fotoTampil,
                        enabled: !sibuk,
                        onTap: _bukaOpsiFoto,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama.isEmpty ? widget.baby.namaAnak : nama,
                              style: GoogleFonts.baloo2(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: context.primaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AgeCalculator.label(_tanggalLahir)} · '
                              'lahir ${DateFormatter.formatLong(_tanggalLahir)}',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: context.secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (aktif)
                        const StatusBadge(
                          label: 'Aktif',
                          color: AppColors.green,
                          icon: Icons.check_circle,
                          compact: true,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const SectionHeader(
                title: 'Data Anak',
                padding: EdgeInsets.only(bottom: 10),
              ),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CustomTextField(
                        label: 'Nama Anak',
                        controller: _nama,
                        enabled: !sibuk,
                        prefixIcon: const Icon(Icons.child_care),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nama anak wajib diisi'
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Tanggal Lahir',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: context.primaryTextColor,
                          ),
                        ),
                        subtitle: Text(
                          DateFormatter.formatLong(_tanggalLahir),
                          style: GoogleFonts.poppins(fontSize: 12.5),
                        ),
                        trailing: const Icon(
                          Icons.calendar_today,
                          color: AppColors.coral,
                        ),
                        onTap: sibuk ? null : _pilihTanggal,
                      ),
                      const Divider(),

                      const SizedBox(height: 8),
                      Text(
                        'Jenis Kelamin',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _PilihanGender(
                            label: 'Laki-laki',
                            ikon: Icons.male,
                            terpilih: _jenisKelamin == BabyGender.laki,
                            onTap: sibuk
                                ? null
                                : () => setState(
                                    () => _jenisKelamin = BabyGender.laki,
                                  ),
                          ),
                          const SizedBox(width: 10),
                          _PilihanGender(
                            label: 'Perempuan',
                            ikon: Icons.female,
                            terpilih: _jenisKelamin == BabyGender.perempuan,
                            onTap: sibuk
                                ? null
                                : () => setState(
                                    () => _jenisKelamin = BabyGender.perempuan,
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (_tanggalLahirBerubah) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.yellow.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.yellow),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: context.primaryTextColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tanggal lahir berubah — seluruh jadwal imunisasi akan '
                          'dihitung ulang saat disimpan.',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: context.primaryTextColor,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: sibuk ? null : _simpan,
                child: _menyimpan
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Perubahan'),
              ),

              if (!aktif) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: sibuk ? null : _jadikanAktif,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Jadikan Anak Aktif'),
                ),
              ],

              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Zona Berbahaya',
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.red,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Hapus profil anak beserta seluruh jadwal imunisasi, rekam '
                'pertumbuhan, dan jurnal kesehatannya.',
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: context.secondaryTextColor,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: sibuk ? null : _hapus,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.red, width: 1.5),
                ),
                icon: _menghapus
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus Profil Anak'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PilihanGender extends StatelessWidget {
  const _PilihanGender({
    required this.label,
    required this.ikon,
    required this.terpilih,
    this.onTap,
  });

  final String label;
  final IconData ikon;
  final bool terpilih;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: terpilih
                ? AppColors.teal.withValues(alpha: 0.15)
                : context.cardBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: terpilih ? AppColors.teal : AppColors.border,
              width: terpilih ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ikon,
                size: 18,
                color: terpilih
                    ? (context.isDarkMode ? AppColors.teal : AppColors.tealDark)
                    : AppColors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: terpilih ? FontWeight.w600 : FontWeight.w400,
                  color: context.primaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Avatar anak yang bisa diketuk untuk mengganti atau menghapus foto profil.
class _AvatarBisaDiubah extends StatelessWidget {
  const _AvatarBisaDiubah({
    required this.name,
    required this.photoPath,
    required this.enabled,
    required this.onTap,
  });

  final String name;
  final String? photoPath;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ubah foto profil $name',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            BabyAvatar(radius: 30, name: name, photoPath: photoPath),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.cardBackgroundColor,
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.photo_camera,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
