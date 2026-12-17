// Optional reproducible check using the embedded PostgreSQL engine (PGlite).
import { PGlite } from '@electric-sql/pglite';
import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';

const source = process.argv[2];
const files = ['01_warning_seed.sql', '02_warning_routines.sql', '03_tcl_atomicity_test.sql'];
const counts = 'SELECT (SELECT count(*) FROM oiaz.report)::int AS reports, (SELECT count(*) FROM oiaz.report_item)::int AS items';
const options = { onNotice: n => {
  if (/^(PASS |T1:)/.test(n.message)) console.log('NOTICE:', n.message);
}};
async function run(label, teacherPath) {
  const db = new PGlite();
  try {
    await db.waitReady;
    console.log('\n=== ' + label + ' ===');
    console.log((await db.query('SELECT version()')).rows[0].version);
    if (teacherPath) {
      await db.exec(await readFile(teacherPath, 'utf8'));
      console.log('Teacher schema, before seed:', JSON.stringify((await db.query(counts)).rows[0]));
    }
    for (const file of files) {
      console.log('\n' + file);
      const result = await db.exec(await readFile(new URL('../sql/' + file, import.meta.url), 'utf8'), options);
      for (const res of result) if (res.rows.length) {
        for (const row of res.rows) console.log(JSON.stringify(row));
      }
      if (file === files[0]) console.log('Seed counts:', JSON.stringify((await db.query(counts)).rows[0]));
    }
    // Unhandled direct CALL: the error must reach the client.
    const before = (await db.query(counts)).rows[0];
    const { rows } = await db.query("SELECT unit_id FROM oiaz.unit WHERE unit_code IN ('DEMO-01','DEMO-02') ORDER BY unit_code");
    const unknown = (await db.query('SELECT min(unit_id)-1 AS id FROM oiaz.unit')).rows[0].id;
    const obj = (id, summary) => ({unit_id:Number(id),report_dt:'2026-12-17T10:00:00Z',
      direction:'C',severity:1,summary,indicators:[{metric:'demo_a',value:1},{metric:'demo_b',value:1}]});
    const batch = [obj(rows[0].unit_id,'DIRECT-1'),obj(rows[1].unit_id,'DIRECT-2'),obj(unknown,'DIRECT-3')];
    let caught = false;
    try {
      await db.query('CALL oiaz.sp_process_warning_package($1::jsonb)', [JSON.stringify(batch)]);
    } catch (err) {
      assert.match(err.message, /^Запис 3: unit_id .* не існує$/);
      console.log('\nDirect CALL ERROR:', err.code, err.message);
      caught = true;
    }
    assert(caught, 'Direct CALL did not raise');
    const after = (await db.query(counts)).rows[0];
    assert.deepEqual(after, before);
    console.log('Direct CALL counts:', JSON.stringify({before,after}));
    console.log('PASS: actual SQL error reached the client; no rows persisted.');
  } finally { await db.close(); }
}
await run('Fresh database');
if (source) await run('Compatibility with teacher creations.sql', source);
