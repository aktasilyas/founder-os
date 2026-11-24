// Şemayı gömülü Postgres'te (PGlite) kurar; kısıtları ve RLS'i dener.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';

const db = new PGlite();
const results = [];
const ok = (name, pass, detail = '') => results.push({ name, pass, detail });

// Supabase'in sağladığı parçaların yerine geçen asgari kurulum
await db.exec(`
  create role authenticated nologin;
  create schema auth;
  create table auth.users (id uuid primary key);
  create function auth.uid() returns uuid language sql stable as $$
    select nullif(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid
  $$;
  grant usage on schema auth to authenticated;
  grant execute on function auth.uid() to authenticated;
`);

await db.exec(readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));
await db.exec(`
  grant usage on schema public to authenticated;
  grant all on all tables in schema public to authenticated;
  grant usage on all sequences in schema public to authenticated;
`);
ok('schema applies', true);

const A = '00000000-0000-0000-0000-00000000000a';
const B = '00000000-0000-0000-0000-00000000000b';
await db.exec(`insert into auth.users values ('${A}'), ('${B}');`);

// Sunucudaki withUser() sarmalayıcısının yaptığı iş
async function asUser(uid, fn) {
  return db.transaction(async (tx) => {
    await tx.query(`select set_config('request.jwt.claims', $1, true)`, [JSON.stringify({ sub: uid })]);
    await tx.exec(`set local role authenticated`);
    return fn(tx);
  });
}
const expectFail = async (name, fn, match) => {
  try { await fn(); ok(name, false, 'beklenen hata gelmedi'); }
  catch (e) { ok(name, match ? match.test(e.message) : true, e.message.slice(0, 90)); }
};

// A bir proje ve iki adım açar
const pa = await asUser(A, async (tx) => {
  const p = (await tx.query(`insert into projects (owner_id, name) values ($1, 'A projesi') returning id`, [A])).rows[0].id;
  const s1 = (await tx.query(`insert into project_steps (project_id, phase, title, position, template_step_key) values ($1,'validate','Problem tanımı',1,'problem') returning id`, [p])).rows[0].id;
  const s2 = (await tx.query(`insert into project_steps (project_id, phase, title, position, template_step_key) values ($1,'scope','MVP kapsamı',2,'scope') returning id`, [p])).rows[0].id;
  await tx.query(`insert into step_dependencies values ($1,$2,$3)`, [p, s2, s1]);
  await tx.query(`insert into project_events (project_id, actor, type) values ($1,'user','project.created')`, [p]);
  return { p, s1, s2 };
});
ok('owner can create project, steps, dependency, event', true);

// B bir proje ve bir adım açar
const pb = await asUser(B, async (tx) => {
  const p = (await tx.query(`insert into projects (owner_id, name) values ($1, 'B projesi') returning id`, [B])).rows[0].id;
  const s = (await tx.query(`insert into project_steps (project_id, phase, title, position) values ($1,'build','B adımı',1) returning id`, [p])).rows[0].id;
  return { p, s };
});

// RLS: B, A'nın satırlarını göremez ve değiştiremez
const seen = await asUser(B, async (tx) => ({
  projects: (await tx.query(`select count(*)::int n from projects`)).rows[0].n,
  steps: (await tx.query(`select count(*)::int n from project_steps where project_id = $1`, [pa.p])).rows[0].n,
  upd: (await tx.query(`update project_steps set title = 'ele geçirildi' where project_id = $1`, [pa.p])).affectedRows,
  events: (await tx.query(`select count(*)::int n from project_events`)).rows[0].n,
}));
ok('RLS: other user sees only own project', seen.projects === 1, JSON.stringify(seen));
ok('RLS: other user cannot read foreign steps', seen.steps === 0);
ok('RLS: other user cannot update foreign steps', seen.upd === 0);
ok('RLS: other user cannot read foreign events', seen.events === 0);

await expectFail('RLS: cannot insert step into foreign project', () => asUser(B, (tx) =>
  tx.query(`insert into project_steps (project_id, phase, title, position) values ($1,'build','sızma',9)`, [pa.p])), /row-level security/);
await expectFail('RLS: cannot create project for someone else', () => asUser(B, (tx) =>
  tx.query(`insert into projects (owner_id, name) values ($1,'sahte')`, [A])), /row-level security/);

// Olay kaydı yalnızca eklenir
const evUpd = await asUser(A, async (tx) => ({
  upd: (await tx.query(`update project_events set type = 'x'`)).affectedRows,
  del: (await tx.query(`delete from project_events`)).affectedRows,
  n: (await tx.query(`select count(*)::int n from project_events`)).rows[0].n,
}));
ok('events are append-only for the owner', evUpd.upd === 0 && evUpd.del === 0 && evUpd.n === 1, JSON.stringify(evUpd));

// Bütünlük kısıtları (RLS'ten bağımsız, sahip rolüyle)
await expectFail('dependency across projects is rejected', () =>
  db.query(`insert into step_dependencies values ($1,$2,$3)`, [pa.p, pa.s2, pb.s]), /foreign key/);
await expectFail('self dependency is rejected', () =>
  db.query(`insert into step_dependencies values ($1,$2,$2)`, [pa.p, pa.s1]), /check constraint/);
await expectFail('skip without reason is rejected', () =>
  db.query(`update project_steps set status = 'skipped' where id = $1`, [pa.s1]), /check constraint/);
await expectFail('done without completed_at is rejected', () =>
  db.query(`update project_steps set status = 'done' where id = $1`, [pa.s1]), /check constraint/);
await expectFail('evidence needs url or body', () =>
  db.query(`insert into evidence (project_id, step_id, kind) values ($1,$2,'note')`, [pa.p, pa.s1]), /check constraint/);
await expectFail('evidence url must be http(s)', () =>
  db.query(`insert into evidence (project_id, step_id, kind, url) values ($1,$2,'link','javascript:alert(1)')`, [pa.p, pa.s1]), /check constraint/);
await expectFail('focus step must belong to the project', () =>
  db.query(`update projects set focus_step_id = $2 where id = $1`, [pa.p, pb.s]), /foreign key/);
await expectFail('duplicate template step key in one project is rejected', () =>
  db.query(`insert into project_steps (project_id, phase, title, position, template_step_key) values ($1,'scope','kopya',3,'scope')`, [pa.p]), /unique|duplicate/);

// Mutlu yol: kanıt ekle, adımı kapat, karar ve öneri kaydet
await asUser(A, async (tx) => {
  await tx.query(`insert into evidence (project_id, step_id, kind, url) values ($1,$2,'link','https://example.com/notlar')`, [pa.p, pa.s1]);
  await tx.query(`update project_steps set status = 'done', completed_at = now() where id = $1`, [pa.s1]);
  const sug = (await tx.query(`insert into ai_suggestions (project_id, step_id, kind, payload, model, prompt_version, input_hash)
    values ($1,$2,'decision_draft','{}','m','decision-draft.v1','h') returning id`, [pa.p, pa.s2])).rows[0].id;
  const d1 = (await tx.query(`insert into decisions (project_id, question, choice, rationale, source_suggestion_id)
    values ($1,'Kiracı modeli?','Tek üyeli organizasyon','Sonradan eklemek pahalı',$2) returning id`, [pa.p, sug])).rows[0].id;
  await tx.query(`update ai_suggestions set status = 'accepted', resolved_at = now() where id = $1`, [sug]);
  await tx.query(`insert into decision_steps values ($1,$2,$3)`, [pa.p, d1, pa.s2]);
  const d2 = (await tx.query(`insert into decisions (project_id, question, choice, rationale)
    values ($1,'Kiracı modeli?','Çok üyeli organizasyon','Müşteri ekip koltuğu istedi') returning id`, [pa.p])).rows[0].id;
  await tx.query(`update decisions set status = 'superseded', superseded_by = $2 where id = $1`, [d1, d2]);
  await tx.query(`update project_steps set needs_review = true where id in (select step_id from decision_steps where decision_id = $1)`, [d1]);
});
const flagged = (await db.query(`select title from project_steps where needs_review`)).rows.map((r) => r.title);
ok('happy path: evidence, completion, decision, supersede flags linked step', flagged.length === 1 && flagged[0] === 'MVP kapsamı', flagged.join(','));

await expectFail('decision link across projects is rejected', async () => {
  const d = (await db.query(`select id from decisions limit 1`)).rows[0].id;
  await db.query(`insert into decision_steps values ($1,$2,$3)`, [pa.p, d, pb.s]);
}, /foreign key/);

const failed = results.filter((r) => !r.pass);
for (const r of results) console.log(`${r.pass ? 'PASS' : 'FAIL'}  ${r.name}${r.detail && !r.pass ? '  -> ' + r.detail : ''}`);
console.log(`\n${results.length - failed.length}/${results.length} passed`);
process.exit(failed.length ? 1 : 0);
