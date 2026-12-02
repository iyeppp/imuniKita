import { Request, Response, NextFunction } from 'express';

export interface AuthenticatedRequest extends Request {
  user?: {
    uid: string;
    email?: string;
  };
}

type AdminModule = typeof import('firebase-admin');

let firebaseAdminApp: AdminModule | null = null;

const isProduction = process.env.NODE_ENV === 'production';

/**
 * Ambil credential Firebase Admin dari environment.
 *
 * Prioritas:
 * 1. `FIREBASE_SERVICE_ACCOUNT_JSON` (JSON mentah, cocok untuk Railway).
 * 2. `FIREBASE_SERVICE_ACCOUNT_BASE64` (JSON yang di-base64).
 * 3. `GOOGLE_APPLICATION_CREDENTIALS` (path file, untuk lokal).
 */
function resolveCredential(admin: AdminModule) {
  const inlineJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (inlineJson) {
    const parsed = JSON.parse(inlineJson.replace(/\\n/g, '\n'));
    return admin.credential.cert(parsed);
  }

  const base64 = process.env.FIREBASE_SERVICE_ACCOUNT_BASE64?.trim();
  if (base64) {
    const parsed = JSON.parse(
      Buffer.from(base64, 'base64').toString('utf8'),
    );
    return admin.credential.cert(parsed);
  }

  if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    return admin.credential.applicationDefault();
  }

  return null;
}

export function initializeFirebaseAdmin() {
  try {
    const admin = require('firebase-admin') as AdminModule;
    const credential = resolveCredential(admin);

    if (!credential) {
      const message =
        'Firebase Admin belum dikonfigurasi. Set FIREBASE_SERVICE_ACCOUNT_JSON ' +
        '(atau GOOGLE_APPLICATION_CREDENTIALS untuk lokal).';
      if (isProduction) throw new Error(message);
      console.warn(`[AuthMiddleware] ${message} Mode demo hanya untuk lokal.`);
      return;
    }

    if (!admin.apps.length) {
      admin.initializeApp({
        credential,
        projectId: process.env.FIREBASE_PROJECT_ID,
      });
    }

    firebaseAdminApp = admin;
    console.log(
      `[AuthMiddleware] Firebase Admin siap (project: ${
        process.env.FIREBASE_PROJECT_ID || 'default'
      }).`,
    );
  } catch (error) {
    firebaseAdminApp = null;
    if (isProduction) {
      // Jangan log isi error: bisa memuat potongan credential JSON.
      console.error('[AuthMiddleware] Firebase Admin gagal diinisialisasi.');
      throw new Error('Firebase Admin tidak dapat diinisialisasi.');
    }
    console.warn(
      '[AuthMiddleware] Firebase Admin gagal diinisialisasi. Mode demo aktif (lokal).',
    );
  }
}

export async function requireAuth(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
) {
  if (!firebaseAdminApp) {
    if (isProduction) {
      return res.status(503).json({
        error: {
          code: 'SERVICE_UNAVAILABLE',
          message: 'Layanan autentikasi belum dikonfigurasi di server.',
        },
      });
    }

    // Demo hanya untuk pengembangan lokal.
    req.user = {
      uid: 'user-demo-local',
      email: 'user@imunikita.app',
    };
    return next();
  }

  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({
      error: {
        code: 'UNAUTHORIZED',
        message: 'Header Authorization Bearer token diperlukan.',
      },
    });
  }

  const token = authHeader.slice('Bearer '.length).trim();

  if (!token) {
    return res.status(401).json({
      error: {
        code: 'UNAUTHORIZED',
        message: 'Token autentikasi kosong.',
      },
    });
  }

  try {
    const decodedToken = await firebaseAdminApp.auth().verifyIdToken(token);
    req.user = {
      uid: decodedToken.uid,
      email: decodedToken.email,
    };
    return next();
  } catch {
    return res.status(401).json({
      error: {
        code: 'UNAUTHORIZED',
        message: 'Token Firebase ID tidak valid atau kadaluarsa.',
      },
    });
  }
}
