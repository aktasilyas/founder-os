import { readFileSync, statSync } from 'node:fs';
import { getDb, LOCAL_USER_ID } from '@/db/client';
import { runCli } from './fos';

const MAX_BYTES = 1_048_576;

const code = runCli(
  process.argv.slice(2),
  {
    out: (line) => process.stdout.write(`${line}\n`),
    err: (line) => process.stderr.write(`${line}\n`),
    readFile: (path) => {
      // Çok büyük dosyayı belleğe almadan önce reddet: boyutu bir bayt aşan içerik runCli'de aynı hatayı üretir.
      if (statSync(path).size > MAX_BYTES) return ' '.repeat(MAX_BYTES + 1);
      return readFileSync(path, 'utf8');
    },
  },
  { db: getDb(), userId: LOCAL_USER_ID },
);
// process.exit, Windows'ta eşzamansız stdout yazımını kesebilir.
process.exitCode = code;
