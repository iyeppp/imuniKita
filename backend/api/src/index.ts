import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { requireAuth, initializeFirebaseAdmin } from './middleware/auth.js';
import educationRouter from './routes/education.js';
import faskesRouter from './routes/faskes.js';
import chatbotRouter from './routes/chatbot.js';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

const allowedOrigins = (process.env.ALLOWED_ORIGINS || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(
  cors({
    origin: (origin, callback) => {
      // Request native/curl tidak mengirim Origin → izinkan.
      if (!origin) return callback(null, true);
      if (allowedOrigins.length > 0) {
        return callback(null, allowedOrigins.includes(origin));
      }
      return callback(null, process.env.NODE_ENV !== 'production');
    },
    methods: ['GET', 'POST', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  }),
);
app.use(express.json({ limit: '16kb' }));

// Inisialisasi Firebase Admin jika service account dipasang
initializeFirebaseAdmin();

// Healthcheck endpoint
app.get('/healthz', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Routes terlindungi
app.use('/v1/education', requireAuth as any, educationRouter);
app.use('/v1/faskes', requireAuth as any, faskesRouter);
app.use('/v1/chatbot', requireAuth as any, chatbotRouter);

app.listen(PORT, () => {
  console.log(`[ImuniKita REST API] Server berjalan di port ${PORT}`);
});
