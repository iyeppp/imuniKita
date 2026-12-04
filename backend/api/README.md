# ImuniKita REST API Server (Node.js + TypeScript + Express)

Backend REST API untuk menyajikan konten edukasi (artikel, video, kuis), direktori fasilitas kesehatan, serta proxy LLM AI Chatbot ImuniKita (Tahap 8).

---

## 🚀 Cara Menjalankan Server Lokal

### 1. Instalasi Dependency
```bash
cd backend/api
npm install
```

### 2. Konfigurasi Environment (`.env`)
Salin berkas `.env.example` menjadi `.env`:
```bash
cp .env.example .env
```

Isi variabel environment sesuai kebutuhan:
- `PORT`: Port server (default: `3000`).
- `DEEPSEEK_API_KEY`: API key DeepSeek untuk chatbot. Jika kosong/gagal, chatbot memakai fallback 31 aturan kata kunci medis.
- `GOOGLE_APPLICATION_CREDENTIALS`: Path ke file Service Account JSON Firebase (opsional — jika belum dipasang, server berjalan dalam mode demo lokal).

Model dikunci di kode ke **`deepseek-flash` (DeepSeek-V4.1-Flash)** dengan mode **non-thinking** (`thinking: { type: "disabled" }` dan `reasoning_effort: "none"`), sehingga balasan tidak memakai reasoning/chain-of-thought.

### 3. Menjalankan Server
Mode Pengembangan (*Hot Reload*):
```bash
npm run dev
```

Server akan berjalan di `http://localhost:3000`.

Akses dari Emulator Android memakai URL:
`http://10.0.2.2:3000`

---

## 🔒 Konfigurasi Firebase Service Account (Opsional)

Untuk memverifikasi Firebase ID Token secara riil di backend:
1. Buka [Firebase Console](https://console.firebase.google.com/).
2. Masuk ke **Project Settings** > **Service accounts**.
3. Klik **Generate new private key**, lalu simpan file `.json` tersebut di folder `backend/api/service-account.json`.
4. Pastikan path di `.env` mengarah ke file tersebut:
   ```env
   GOOGLE_APPLICATION_CREDENTIALS=./service-account.json
   ```

---

## 📋 Endpoints

- `GET /healthz` — Health check server
- `GET /v1/education/articles?kategori=` — Daftar artikel edukasi
- `GET /v1/education/videos?kategori=` — Daftar video edukasi
- `GET /v1/education/quizzes` — Daftar kuis edukasi
- `GET /v1/faskes?kota=&tipe=` — Direktori fasilitas kesehatan
- `POST /v1/chatbot/messages` — Proxy AI Chatbot ImuniKita

> **Batasan chatbot**: hanya menjawab topik imunisasi, KIPI, MPASI/nutrisi,
> tumbuh kembang, kesehatan ibu & anak, dan fasilitas kesehatan. Pertanyaan di
> luar domain (pemrograman, algoritma, matematika, politik, hiburan, dll) akan
> ditolak dengan pesan sopan sebelum dikirim ke LLM.

---

## ☁️ Deploy ke Railway

### 1. Siapkan repository

Pastikan file berikut ikut ter-commit:

- `backend/api/package-lock.json`
- `backend/api/railway.json`
- `backend/api/.nvmrc`

```bash
git add backend/api/package-lock.json backend/api/railway.json backend/api/.nvmrc
git commit -m "Prepare backend for Railway deployment"
git push
```

### 2. Buat service di Railway

1. **New Project** → **Deploy from GitHub repo**.
2. Pilih repository ImuniKita.
3. Pada service → **Settings**:
   - **Root Directory**: `backend/api`
   - **Build Command**: `npm run build` (dependensi dipasang otomatis oleh Nixpacks)
   - **Start Command**: `npm start`
   - **Healthcheck Path**: `/healthz`
4. Railway akan memakai Node 20 dari `.nvmrc`.

### 3. Environment variables

| Variable | Wajib | Keterangan |
|---|---|---|
| `NODE_ENV` | Ya | Isi `production` |
| `FIREBASE_PROJECT_ID` | Ya | Mis. `imunikita-dev-f` |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Ya | Isi seluruh JSON service account (satu baris) |
| `DEEPSEEK_API_KEY` | Opsional | Tanpa ini chatbot memakai fallback keyword |
| `ALLOWED_ORIGINS` | Opsional | Daftar origin web dipisah koma; native app tidak butuh CORS |

> **Jangan** mengisi `PORT`; Railway menyuntikkannya otomatis.
>
> Jangan pernah commit service account atau `.env`.

Contoh nilai service account (tempel sebagai satu baris):

```json
{"type":"service_account","project_id":"imunikita-dev-f","private_key_id":"...","private_key":"-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n","client_email":"...","client_id":"..."}
```

### 4. Verifikasi

```bash
curl https://<domain-railway>/healthz
# {"status":"ok",...}

curl -H "Authorization: Bearer <Firebase ID Token>" \
  https://<domain-railway>/v1/education/articles
```

Tanpa token valid, endpoint `/v1/*` harus mengembalikan **401**. Di production, service juga **menolak start** bila service account belum diisi.

### 5. Hubungkan aplikasi Flutter

Build aplikasi dengan URL Railway:

```bash
flutter run --dart-define=API_BASE_URL=https://<domain-railway>
```
