# 👶 ImuniKita

**ImuniKita** adalah aplikasi mobile untuk memantau **imunisasi**, **tumbuh kembang anak**, dan **kesehatan ibu & anak**. Aplikasi membantu orang tua mengingat jadwal vaksin nasional, mencatat reaksi pasca imunisasi (KIPI), memantau kurva pertumbuhan, mengelola jurnal kesehatan, membaca konten edukasi, menemukan fasilitas kesehatan terdekat, dan berkonsultasi dengan asisten kesehatan **ImuniBot**.

Aplikasi dibangun dengan **Flutter** menggunakan pendekatan **offline-first**: data tetap dapat dibaca dan ditulis tanpa jaringan, lalu disinkronkan ke **Cloud Firestore** saat koneksi tersedia.

[![CI](https://github.com/iyeppp/imuniKita/actions/workflows/ci.yaml/badge.svg)](https://github.com/iyeppp/imuniKita/actions/workflows/ci.yaml)
![Flutter](https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.13.2-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)
![Backend](https://img.shields.io/badge/Backend-Node.js%2020%20%2B%20Express-339933?logo=node.js&logoColor=white)

---

## 📑 Daftar Isi

- [Tentang Aplikasi](#-tentang-aplikasi)
- [Fitur Utama](#-fitur-utama)
- [Arsitektur & Alur Data](#-arsitektur--alur-data)
- [Teknologi](#-teknologi)
- [Keamanan & Privasi](#-keamanan--privasi)
- [Sinkronisasi & Mode Offline](#-sinkronisasi--mode-offline)
- [Struktur Proyek](#-struktur-proyek)
- [Model Data & Skema Cloud](#-model-data--skema-cloud)
- [Prasyarat](#-prasyarat)
- [Setup & Menjalankan](#-setup--menjalankan)
- [Build & Distribusi](#-build--distribusi)
- [Backend & Deployment](#-backend--deployment)
- [Data Bawaan & Konten](#-data-bawaan--konten)
- [Alur Penggunaan](#-alur-penggunaan)
- [Pengujian & CI](#-pengujian--ci)
- [Troubleshooting](#-troubleshooting)

---

## 🧭 Tentang Aplikasi

ImuniKita dirancang untuk membantu orang tua dalam satu alur yang utuh:

- Menyimpan profil satu atau beberapa anak.
- Menghasilkan jadwal imunisasi nasional secara otomatis berdasarkan tanggal lahir.
- Mengingatkan jadwal vaksin H-7 dan H-1.
- Mencatat imunisasi yang sudah dilakukan beserta KIPI.
- Memantau berat badan, tinggi badan, dan lingkar kepala terhadap standar WHO.
- Mencatat jurnal kesehatan harian.
- Menyajikan artikel, video, dan kuis edukasi.
- Menampilkan direktori fasilitas kesehatan dengan peta.
- Menyediakan **ImuniBot**, asisten AI yang dibatasi pada topik kesehatan ibu & anak.

Data akun dan data domain tersinkron ke cloud sehingga dapat diakses dari perangkat lain dengan akun yang sama.

---

## ✨ Fitur Utama

| Fitur | Ringkasan |
|---|---|
| **Autentikasi** | Registrasi dan login email/password melalui Firebase Auth, reset password, sesi persisten, dan profil pengguna di Firestore |
| **Onboarding** | Splash screen dan tiga slide pengenalan aplikasi |
| **Profil Anak** | Tambah, ubah, hapus profil anak; foto profil; dukungan banyak anak dengan bayi aktif |
| **Imunisasi** | 13 jadwal imunisasi nasional dibuat otomatis; kalender berstatus, timeline, detail vaksin, dan pencatatan KIPI |
| **Pengingat H-7/H-1** | Notifikasi lokal berbasis `zonedSchedule`; tetap berjalan saat aplikasi tertutup dan tanpa internet |
| **Push Notification (opsional)** | FCM untuk pengingat lintas perangkat, dipicu GitHub Actions tanpa Cloud Functions |
| **Pertumbuhan** | Grafik berat badan, tinggi badan, dan lingkar kepala dengan referensi WHO |
| **Jurnal Kesehatan** | Catatan harian, suhu tubuh, gejala, dan tautan ke jadwal vaksin |
| **Edukasi** | Artikel, video, dan kuis interaktif dari REST API dengan cache offline |
| **Direktori Faskes** | Daftar dan peta OpenStreetMap, filter kota/tipe, tombol telepon dan navigasi |
| **ImuniBot** | Asisten AI untuk topik imunisasi, KIPI, MPASI/nutrisi, tumbuh kembang, dan faskes |
| **Mode Gelap** | Tema terang/gelap dengan warna teks adaptif di seluruh layar |
| **Multi-Perangkat** | Sinkronisasi bayi, jadwal, pertumbuhan, jurnal, dan skor kuis melalui Firestore |
| **Offline-First** | Semua data domain dapat dibaca/ditulis tanpa jaringan dan disinkronkan otomatis saat online |

---

## 🏗️ Arsitektur & Alur Data

```mermaid
graph TD
    UI["Presentation · Riverpod · Screens · Widgets"] --> UC["Domain · Entities · Use Cases"]
    UC --> REPO["Data · Repository Implementations"]
    REPO --> HIVE["Hive CE · Local Cache"]
    REPO --> OUTBOX["Sync Outbox · Hive"]
    OUTBOX --> FIREBASE["Cloud Firestore"]
    REPO --> FIREBASE
    UI --> REST["REST API · Dio"]
    REST --> BACKEND["Backend Node.js/Express"]
    BACKEND --> CONTENT["Konten Edukasi & Faskes"]
    BACKEND --> AI["DeepSeek API · ImuniBot"]
    UI --> NOTIF["Local Notifications"]
    FIREBASE --> GHA["GitHub Actions · Reminder FCM"]
    GHA --> FCM["FCM HTTP v1"]
```

Prinsip utama:

1. **UI tidak diubah saat sumber data berubah** — presentation hanya memanggil use case/provider.
2. **Hive adalah sumber lokal** — aplikasi tetap responsif dan dapat dipakai offline.
3. **Outbox menyimpan mutasi** — penulisan ke Firestore diantrekan dan diulang saat online.
4. **Last-Write-Wins** — konflik diselesaikan menggunakan `updatedAt`.
5. **Firestore adalah sumber lintas perangkat** — data ditarik saat login, pembukaan data, dan pull-to-refresh.

---

## 🧰 Teknologi

| Kategori | Paket / Tools |
|---|---|
| Bahasa & Framework | Dart, Flutter (stable) |
| State Management | `flutter_riverpod` |
| Navigasi | `go_router` |
| Database Lokal | `hive_ce`, `hive_ce_flutter` |
| Backend Cloud | Firebase Core, Firebase Auth, Cloud Firestore, Firebase Messaging |
| Jaringan | `dio`, `connectivity_plus` |
| Sesi Aman | `flutter_secure_storage`, `shared_preferences` |
| Notifikasi | `flutter_local_notifications`, `timezone` |
| Charting | `fl_chart` |
| Kalender | `table_calendar` |
| Peta | `flutter_map`, `latlong2` (OpenStreetMap) |
| Konten | `flutter_html`, `cached_network_image` |
| Media & Berbagi | `image_picker`, `share_plus`, `url_launcher` |
| Utilitas | `uuid`, `intl`, `google_fonts`, `package_info_plus` |
| Backend | Node.js 20, TypeScript, Express, Firebase Admin SDK |
| Deployment Backend | Railway |
| Pengujian | `flutter_test`, unit/widget test, GitHub Actions |

---

## 🔐 Keamanan & Privasi

- **Autentikasi Firebase** — password tidak pernah disimpan aplikasi.
- **Firestore rules owner-only** — pengguna hanya dapat membaca/menulis data di bawah `users/{uid}` miliknya.
- **Verifikasi ID token** — setiap request ke REST API wajib menyertakan Firebase ID token yang valid.
- **Service account hanya di server** — credential Firebase Admin dibaca dari environment Railway, tidak pernah dikirim ke aplikasi.
- **API key LLM hanya di server** — `DEEPSEEK_API_KEY` tidak ada di APK.
- **Rate limit chatbot** — maksimal 20 pesan per menit per pengguna.
- **Batas input** — pesan chatbot maksimal 1000 karakter; body request dibatasi 16 KB.
- **Guardrail topik** — ImuniBot menolak pertanyaan di luar domain kesehatan sebelum memanggil LLM.
- **Foto profil anak** — disimpan lokal di folder aplikasi dan tidak diunggah ke cloud.
- **Logout** — sesi, token FCM perangkat, pengingat lokal, dan cache skor kuis dibersihkan; data domain tetap tersedia untuk login berikutnya.
- **Konfigurasi sensitif** — `google-services.json`, `firebase_options.dart`, `GoogleService-Info.plist`, `.env`, dan service account tidak di-commit.

---

## 🔄 Sinkronisasi & Mode Offline

### Alur tulis

1. Repository menyimpan perubahan ke **Hive** terlebih dahulu.
2. Perubahan dimasukkan ke **Sync Outbox**.
3. Jika online, outbox dikuras ke **Firestore**.
4. Jika offline, operasi tetap tersimpan dan dikirim saat koneksi pulih.

### Alur baca

1. UI membaca data dari **Hive**.
2. Saat online, aplikasi menarik data terbaru dari Firestore.
3. Data remote dibandingkan dengan lokal menggunakan `updatedAt` (LWW).
4. `syncRevisionProvider` memicu provider data membaca ulang Hive.

### Kapan pull dijalankan

- Setelah login/registrasi.
- Saat daftar bayi pertama kali dibaca.
- Saat pull-to-refresh di Dashboard.
- Saat koneksi pulih, outbox dikuras otomatis.

Status sinkronisasi ditampilkan di layar **Profil → Status Sinkronisasi**:
`Tersinkron`, `Menyinkronkan…`, `Menunggu koneksi`, atau `Mode Offline`.

---

## 🗂️ Struktur Proyek

```text
lib/
├─ app/                  # root widget, router, tema terang/gelap
├─ core/
│  ├─ constants/         # konstanta aplikasi, jadwal vaksin, referensi WHO
│  ├─ env/               # konfigurasi environment & emulator
│  ├─ errors/            # Failure domain
│  ├─ firebase/          # bootstrap & validasi konfigurasi Firebase
│  ├─ firestore/         # recursive delete
│  ├─ network/           # Dio client, cache REST, network info
│  ├─ services/          # sesi, notifikasi, foto, FCM
│  ├─ sync/              # outbox, sinkronisasi, migrasi, status
│  └─ utils/             # usia, format tanggal, helper notifikasi
├─ features/
│  ├─ auth/              # onboarding, login, register, pengaturan
│  ├─ baby_profile/      # profil anak & bayi aktif
│  ├─ dashboard/         # beranda
│  ├─ immunization/      # jadwal, kalender, timeline, detail vaksin
│  ├─ growth/            # pertumbuhan & grafik WHO
│  ├─ health_journal/    # jurnal kesehatan & KIPI
│  ├─ education/         # artikel, video, kuis
│  ├─ faskes/            # direktori faskes & peta
│  └─ chatbot/           # ImuniBot
├─ injection/            # registry dependency injection Riverpod
├─ widgets/              # komponen UI global
├─ main.dart
└─ hive_registrar.g.dart

backend/
├─ api/                  # REST API Node.js/Express
│  ├─ src/routes/        # education, faskes, chatbot
│  ├─ src/middleware/    # verifikasi Firebase ID token
│  ├─ src/data/          # konten edukasi & faskes
│  └─ scripts/           # build helper
├─ reminders/            # pengirim FCM via GitHub Actions
├─ tests/rules/          # pengujian Firestore rules
├─ firestore.rules
├─ firestore.indexes.json
└─ firebase.json

test/                    # unit & widget test
docs/                    # ADR, auth/session, sync conventions
.github/workflows/       # CI & pengingat FCM
```

Setiap fitur domain mengikuti pemisahan:

```text
data/         → datasource, model, mapper, repository implementation
domain/       → entity, kontrak repository, use case
presentation/ → provider, screen, widget
```

---

## 🗃️ Model Data & Skema Cloud

### Data lokal (Hive CE)

| Model | typeId | Keterangan |
|---|---|---|
| `UserModel` | 0 | Profil akun |
| `BabyModel` | 1 | Profil anak (`userId`) |
| `VaccineScheduleModel` | 2 | Jadwal imunisasi (`babyId`) |
| `GrowthRecordModel` | 3 | Pengukuran pertumbuhan (`babyId`) |
| `HealthJournalModel` | 4 | Jurnal kesehatan (`babyId`, `vaccineScheduleId`) |
| `QuizScoreModel` | 5 | Skor & riwayat kuis |
| `SyncOperationModel` | 6 | Operasi outbox sinkronisasi |

### Struktur Firestore

```text
users/{uid}
├─ namaLengkap, email, nomorTelepon, lokasiKota
├─ createdAt, updatedAt, schemaVersion
│
├─ babies/{babyId}
│  ├─ babyId, userId, namaAnak, tanggalLahir, jenisKelamin
│  ├─ createdAt, updatedAt, schemaVersion
│  ├─ vaccineSchedules/{scheduleId}
│  ├─ growthRecords/{recordId}
│  └─ healthJournals/{journalId}
│
├─ quizScores/{quizId}
├─ devices/{fcmToken}
└─ syncMeta/main
```

Semua dokumen menggunakan ID entitas yang sudah ada sehingga penulisan bersifat idempoten.

---

## 📋 Prasyarat

- **Flutter SDK stable** (Dart sesuai `pubspec.yaml`).
- **JDK 17** untuk desugaring `flutter_local_notifications`.
- **Android SDK** dan emulator Android 8.0+ atau perangkat fisik.
- iOS: **Xcode** + CocoaPods (macOS).
- **Node.js 20** dan npm untuk backend.
- Akun Firebase dengan Authentication (email/password) dan Cloud Firestore aktif.

Cek instalasi:

```bash
flutter --version
flutter doctor
node --version
```

---

## 🚀 Setup & Menjalankan

### 1. Clone & dependensi

```bash
git clone https://github.com/iyeppp/imuniKita.git
cd imuniKita
flutter pub get
```

### 2. Konfigurasi Firebase

File konfigurasi Firebase tidak di-commit karena berisi API key. Generate secara lokal:

```bash
dart pub global activate flutterfire_cli
firebase login
dart pub global run flutterfire_cli:flutterfire configure \
  -p imunikita-dev-f --platforms=android,ios,web
```

File yang dihasilkan:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `web/firebase-messaging-sw.js`

Deploy Firestore rules dari folder `backend/`:

```bash
firebase deploy --only firestore:rules --project imunikita-dev-f
```

### 3. Backend lokal (opsional)

```bash
cd backend/api
npm ci
cp .env.example .env
```

Isi `.env`:

```env
PORT=3000
FIREBASE_PROJECT_ID=imunikita-dev-f
GOOGLE_APPLICATION_CREDENTIALS=./service-account.json
DEEPSEEK_API_KEY=...
```

Jalankan:

```bash
npm run dev
```

Cek health:

```bash
curl http://localhost:3000/healthz
```

### 4. Jalankan aplikasi

Default build mengarah ke emulator Android `http://10.0.2.2:3000`.

```bash
flutter run
```

Untuk backend Railway atau perangkat fisik:

```bash
flutter run \
  --dart-define=API_BASE_URL=https://<domain-backend-anda>
```

Emulator Firebase:

```bash
flutter run --dart-define=USE_EMULATOR=true
```

> Gunakan URL **HTTPS** tanpa trailing slash untuk perangkat fisik.

---

## 📦 Build & Distribusi

### Debug APK

```bash
flutter build apk --debug \
  --dart-define=API_BASE_URL=https://<domain-backend-anda>
```

### Release APK

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://<domain-backend-anda>
```

### App Bundle

```bash
flutter build appbundle --release \
  --dart-define=API_BASE_URL=https://<domain-backend-anda>
```

### Push notification (opsional)

Tambahkan:

```bash
--dart-define=ENABLE_PUSH=true
```

### Lokasi output

```text
build/app/outputs/flutter-apk/app-debug.apk
build/app/outputs/flutter-apk/app-release.apk
build/app/outputs/bundle/release/app-release.aab
```

### Signing rilis

Untuk distribusi, buat `android/key.properties` dan keystore release. Jika file tersebut belum ada, build release memakai debug signing dan hanya cocok untuk pengujian internal.

---

## ☁️ Backend & Deployment

Backend REST API berada di `backend/api` dan dapat dijalankan di Railway.

### Konfigurasi Railway

| Setting | Nilai |
|---|---|
| Root Directory | `backend/api` |
| Build Command | `npm run build` |
| Start Command | `npm start` |
| Healthcheck Path | `/healthz` |
| Node | 20 (`.nvmrc`) |

### Environment variables

| Variable | Wajib | Keterangan |
|---|---|---|
| `NODE_ENV` | Ya | `production` |
| `FIREBASE_PROJECT_ID` | Ya | Project Firebase |
| `FIREBASE_SERVICE_ACCOUNT_BASE64` | Ya | Service account Firebase dalam base64 |
| `DEEPSEEK_API_KEY` | Opsional | Tanpa ini ImuniBot memakai fallback kata kunci |
| `ALLOWED_ORIGINS` | Opsional | Origin web yang diizinkan, dipisah koma |

Railway menyuntikkan `PORT` secara otomatis.

### Endpoint

```text
GET  /healthz
GET  /v1/education/articles?kategori=
GET  /v1/education/videos?kategori=
GET  /v1/education/quizzes
GET  /v1/faskes?kota=&tipe=
POST /v1/chatbot/messages
```

Semua endpoint `/v1/*` memerlukan header:

```http
Authorization: Bearer <Firebase ID Token>
```

---

## 📚 Data Bawaan & Konten

### Data master

| Data | Jumlah | Sumber |
|---|---|---|
| Jadwal imunisasi nasional | 13 vaksin (0–18 bulan) | `lib/core/constants/vaccine_schedule.dart` |
| Referensi pertumbuhan WHO | BB/TB/LK, median, −2SD, +2SD | `lib/core/constants/who_growth_reference.dart` |

### Konten

Artikel, video, kuis, dan direktori faskes disajikan oleh REST API dan di-cache di perangkat. Versi bawaan tersedia sebagai fallback saat perangkat offline atau API tidak dapat dijangkau.

### Akun

Aplikasi tidak membuat akun bawaan. Pengguna membuat akun sendiri melalui registrasi Firebase Auth.

### Reset data lokal

Uninstall aplikasi atau hapus data aplikasi dari pengaturan perangkat. Data cloud tetap tersedia dan akan ditarik kembali saat login.

---

## 🎬 Alur Penggunaan

### 1. Onboarding, registrasi, dan profil anak

1. Buka aplikasi → splash → onboarding.
2. Pilih **Daftar Akun Baru** dan lengkapi data.
3. Tambahkan profil anak: nama, tanggal lahir, jenis kelamin, dan foto (opsional).
4. Sistem membuat 13 jadwal imunisasi otomatis.
5. Dashboard menampilkan usia anak dan vaksin berikutnya.

### 2. Imunisasi dan KIPI

1. Buka **Kalender** atau kartu vaksin berikutnya di Dashboard.
2. Pilih jadwal → halaman detail vaksin.
3. Tandai **Selesai** dan isi catatan KIPI: suhu, gejala, dan catatan.
4. Jurnal kesehatan otomatis terhubung ke jadwal tersebut.
5. Pengingat H-7/H-1 dibatalkan setelah vaksin selesai.

### 3. Pertumbuhan

1. Buka **Tumbuh Kembang**.
2. Tambahkan pengukuran: berat, tinggi, lingkar kepala.
3. Grafik diperbarui dan dibandingkan dengan referensi WHO.
4. Data tersinkron ke cloud dan tersedia di perangkat lain.

### 4. ImuniBot dan direktori faskes

1. Buka **ImuniBot**.
2. Ajukan pertanyaan seputar imunisasi, KIPI, MPASI, tumbuh kembang, atau faskes.
3. ImuniBot menolak pertanyaan di luar domain kesehatan.
4. Buka **Faskes** untuk melihat daftar/peta, menelepon, atau membuka navigasi.

### 5. Multi-anak, sinkronisasi, dan logout

1. Tambahkan anak kedua dari **Profil**.
2. Pilih anak aktif; Dashboard, Kalender, Pertumbuhan, dan Jurnal mengikuti bayi aktif.
3. Hapus anak → jadwal, pertumbuhan, dan jurnal ikut terhapus (cascade delete).
4. Logout → sesi dan pengingat perangkat dibersihkan; data domain tetap tersimpan.
5. Login kembali atau login di perangkat lain → data ditarik dari Firestore.

---

## 🧪 Pengujian & CI

```bash
flutter analyze
flutter test
```

Backend:

```bash
cd backend/api
npm run build
```

CI GitHub Actions menjalankan:

- `flutter analyze`
- `flutter test`
- Pemeriksaan konfigurasi Firebase non-secret

---

## 🩺 Troubleshooting

| Masalah | Solusi |
|---|---|
| Build gagal karena desugaring | Pastikan JDK 17, lalu `flutter clean` |
| Notifikasi tidak muncul | Izinkan notifikasi dan exact alarm di pengaturan perangkat |
| Peta kosong | Periksa koneksi internet untuk memuat tile OpenStreetMap |
| Error `Method not found: 'matches'` | Jangan hapus `dependency_overrides: html: 0.15.6` |
| Perubahan model Hive tidak terbaca | `dart run build_runner build --delete-conflicting-outputs` |
| Chatbot 401 | Token Firebase tidak valid atau project backend berbeda |
| Chatbot 503 | Service account Firebase belum dikonfigurasi di server |
| Chatbot selalu fallback | `DEEPSEEK_API_KEY` kosong atau tidak valid |
| Data tidak muncul di perangkat lain | Pastikan login akun yang sama, online, lalu tarik refresh |
| Build Railway gagal `EBUSY` | Build Command harus `npm run build`, bukan `npm ci && npm run build` |
| Ingin reset data | Hapus data aplikasi atau uninstall, lalu login kembali |

---

## 📄 Lisensi

Proyek ini dibuat untuk keperluan pengembangan aplikasi ImuniKita.
