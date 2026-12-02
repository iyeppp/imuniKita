import { Router, Response } from 'express';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { AuthenticatedRequest } from '../middleware/auth.js';

type EducationItem = { kategori?: string; [key: string]: unknown };

const articlesData = JSON.parse(
  readFileSync(join(__dirname, '../data/articles.json'), 'utf8'),
) as EducationItem[];
const videosData = JSON.parse(
  readFileSync(join(__dirname, '../data/videos.json'), 'utf8'),
) as EducationItem[];
const quizzesData = JSON.parse(
  readFileSync(join(__dirname, '../data/quizzes.json'), 'utf8'),
) as unknown[];

const router = Router();

router.get('/articles', (req: AuthenticatedRequest, res: Response) => {
  const { kategori } = req.query;
  let articles = articlesData;

  if (kategori && typeof kategori === 'string' && kategori !== 'Semua') {
    articles = articlesData.filter((a) => a.kategori === kategori);
  }

  res.json({
    data: articles,
    meta: {
      fetchedAt: new Date().toISOString(),
      version: '1.0',
    },
  });
});

router.get('/videos', (req: AuthenticatedRequest, res: Response) => {
  const { kategori } = req.query;
  let videos = videosData;

  if (kategori && typeof kategori === 'string' && kategori !== 'Semua') {
    videos = videosData.filter((v) => v.kategori === kategori);
  }

  res.json({
    data: videos,
    meta: {
      fetchedAt: new Date().toISOString(),
      version: '1.0',
    },
  });
});

router.get('/quizzes', (req: AuthenticatedRequest, res: Response) => {
  res.json({
    data: quizzesData,
    meta: {
      fetchedAt: new Date().toISOString(),
      version: '1.0',
    },
  });
});

export default router;
