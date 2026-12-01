import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Versi data lokal yang dinaikkan setelah pull dari cloud selesai.
///
/// Provider data (bayi, imunisasi, pertumbuhan, jurnal) ikut `watch` nilai ini
/// agar otomatis membaca ulang Hive setelah sinkronisasi lintas device.
final syncRevisionProvider = StateProvider<int>((ref) => 0);
