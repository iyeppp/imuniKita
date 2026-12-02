import { cpSync } from 'node:fs';

// Data konten dibaca saat runtime dari `../data` relatif terhadap dist/routes.
cpSync('src/data', 'dist/data', { recursive: true });
console.log('[build] src/data → dist/data disalin.');
