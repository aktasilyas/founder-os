import { mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import Database from 'better-sqlite3';
import { drizzle, type BetterSQLite3Database } from 'drizzle-orm/better-sqlite3';
import { migrate } from 'drizzle-orm/better-sqlite3/migrator';
import * as schema from './schema';

export type Db = BetterSQLite3Database<typeof schema>;
export const LOCAL_USER_ID = 'local';

const MIGRATIONS = join(process.cwd(), 'drizzle');

/** Veritabanını açar: klasörü oluşturur, migration'ları uygular, yerel kullanıcıyı (bir kez) ekler. */
export function openDb(file: string): Db {
  if (file !== ':memory:') mkdirSync(dirname(file), { recursive: true });
  const sqlite = new Database(file);
  sqlite.pragma('foreign_keys = ON');
  if (file !== ':memory:') sqlite.pragma('journal_mode = WAL');
  const db = drizzle(sqlite, { schema });
  migrate(db, { migrationsFolder: MIGRATIONS });
  db.insert(schema.users)
    .values({ id: LOCAL_USER_ID, name: 'Yerel kullanıcı', createdAt: new Date() })
    .onConflictDoNothing()
    .run();
  return db;
}

let instance: Db | undefined;

/** Süreç başına tek örnek. Konum: FOUNDER_OS_DB ya da ./data/founder-os.db */
export function getDb(): Db {
  instance ??= openDb(process.env.FOUNDER_OS_DB ?? './data/founder-os.db');
  return instance;
}
