/**
 * Guardrail topik chatbot ImuniKita.
 *
 * Chatbot hanya boleh membahas kesehatan ibu & anak: imunisasi, KIPI,
 * MPASI/nutrisi, tumbuh kembang, dan fasilitas kesehatan.
 */

export const OFF_TOPIC_REPLY =
  'Maaf, saya hanya bisa membantu pertanyaan seputar imunisasi, kesehatan ibu & anak, ' +
  'tumbuh kembang, MPASI/nutrisi, KIPI, dan fasilitas kesehatan. ' +
  'Untuk topik lain seperti pemrograman, matematika, berita, atau hiburan, ' +
  'silakan gunakan asisten lain ya.';

const STRONG_OFF_TOPIC = [
  'bubble sort',
  'heap sort',
  'quick sort',
  'merge sort',
  'selection sort',
  'insertion sort',
  'sorting',
  'algoritma',
  'pemrograman',
  'coding',
  'source code',
  'buat aplikasi',
  'buatkan aplikasi',
  'bikin aplikasi',
  'kode program',
  'program komputer',
  'struktur data',
  'website',
  'software',
  'javascript',
  'typescript',
  'python',
  'java ',
  'c++',
  'c#',
  'flutter',
  'dart ',
  'html',
  'css',
  'sql',
  'database',
  'regex',
  'linux',
  'ubuntu',
  'docker',
  'kubernetes',
  'github',
  'machine learning',
  'deep learning',
  'data science',
  'fotosintesis',
  'hukum newton',
  'persamaan kuadrat',
  'integral',
  'turunan',
  'logaritma',
  'trigonometri',
  'matematika',
  'fisika',
  'kimia',
  'biologi',
];

const GENERAL_OFF_TOPIC = [
  'politik',
  'presiden',
  'pemilu',
  'menteri',
  'partai',
  'agama',
  'hukum',
  'pajak',
  'saham',
  'crypto',
  'bitcoin',
  'investasi',
  'resep',
  'masak',
  'kue',
  'film',
  'lagu',
  'game',
  'bola',
  'sepak bola',
  'berita',
  'cuaca',
  'ramalan',
  'zodiak',
  'horoskop',
  'puisi',
  'pantun',
  'cerpen',
  'novel',
  'translate',
  'terjemahkan',
  'bahasa inggris',
  'pelajaran sekolah',
  'pr sekolah',
  'ujian',
  'sejarah',
  'geografi',
  'ekonomi',
  'akuntansi',
];

const SPECIFIC_HEALTH_KEYWORDS = [
  'imunisasi',
  'vaksin',
  'vaccine',
  'imun',
  'bcg',
  'polio',
  'dpt',
  'hib',
  'campak',
  'hepatitis',
  'tbc',
  'tuberkulosis',
  'demam',
  'panas',
  'kipi',
  'kejang',
  'ruam',
  'bengkak',
  'kemerahan',
  'alergi',
  'mpasi',
  'asi',
  'menyusui',
  'nutrisi',
  'gizi',
  'stunting',
  'berat badan',
  'tinggi badan',
  'lingkar kepala',
  'tumbuh kembang',
  'pertumbuhan',
  'perkembangan',
  'motorik',
  'tidur',
  'diare',
  'muntah',
  'batuk',
  'pilek',
  'sesak',
  'napas',
  'parasetamol',
  'dosis',
  'obat',
  'puskesmas',
  'posyandu',
  'faskes',
  'rumah sakit',
  'klinik',
  'apotek',
  'bidan',
  'dokter',
  'kia',
  'hamil',
  'kehamilan',
  'persalinan',
  'kontrasepsi',
  'susu formula',
  'sanitasi',
  'higienis',
];

const GENERIC_HEALTH_KEYWORDS = [
  'anak',
  'bayi',
  'balita',
  'ibu',
  'kesehatan',
  'sehat',
  'sakit',
  'jadwal',
  'pengingat',
];

const GREETING =
  /^(halo|hai|hi|hello|selamat (pagi|siang|sore|malam)|apa kabar|terima kasih|makasih|thanks|thank you|ok|oke|siap)\b/i;

const FOLLOW_UP =
  /^(jelaskan|lanjut|lanjutkan|maksudnya|contohnya|kenapa|mengapa|bagaimana|gimana|berapa|apakah|boleh|apa lagi|terus|apa itu)\b/i;

const CODE_LIKE_REPLY =
  /```|bubble sort|heap sort|quick sort|merge sort|function\s+\w+\s*\(|def\s+\w+\s*\(|class\s+\w+\s*[{:]|#include\s*<|public static void|console\.log\(/i;

function containsAny(text: string, keywords: string[]): boolean {
  return keywords.some((keyword) => text.includes(keyword));
}

/** Apakah pesan pengguna masih dalam domain ImuniKita. */
export function isAllowedMessage(message: string): boolean {
  const text = message.toLowerCase().trim();
  if (text.length === 0) return false;

  // Topik teknis yang jelas di luar domain selalu ditolak.
  if (containsAny(text, STRONG_OFF_TOPIC)) return false;

  // Kata kunci kesehatan spesifik selalu diizinkan.
  if (containsAny(text, SPECIFIC_HEALTH_KEYWORDS)) return true;

  // Sapaan/terima kasih tetap dilayani.
  if (GREETING.test(text)) return true;

  // Topik umum di luar domain ditolak sebelum fallback generik.
  if (containsAny(text, GENERAL_OFF_TOPIC)) return false;

  // Lanjutan percakapan singkat (mis. "jelaskan lebih lanjut").
  if (FOLLOW_UP.test(text)) return true;

  // Kata kesehatan generik (mis. "anak saya rewel").
  if (containsAny(text, GENERIC_HEALTH_KEYWORDS)) return true;

  return false;
}

/** Jawaban LLM yang mengandung kode/istilah off-topic tidak boleh diteruskan. */
export function isUnsafeReply(reply: string): boolean {
  return CODE_LIKE_REPLY.test(reply);
}
