import { Router, Response } from 'express';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { AuthenticatedRequest } from '../middleware/auth.js';

type FaskesItem = { kota?: string; tipe?: string; [key: string]: unknown };

const faskesData = JSON.parse(
  readFileSync(join(__dirname, '../data/faskes.json'), 'utf8'),
) as FaskesItem[];

const router = Router();

router.get('/', (req: AuthenticatedRequest, res: Response) => {
  const { kota, tipe } = req.query;
  let result = faskesData;

  if (kota && typeof kota === 'string' && kota.trim() !== '') {
    result = result.filter(
      (f) =>
        typeof f.kota === 'string' &&
        f.kota.toLowerCase() === kota.toLowerCase(),
    );
  }

  if (tipe && typeof tipe === 'string' && tipe !== 'Semua') {
    result = result.filter((f) => f.tipe === tipe);
  }

  res.json({
    data: result,
    meta: {
      fetchedAt: new Date().toISOString(),
      version: '1.0',
    },
  });
});

export default router;
