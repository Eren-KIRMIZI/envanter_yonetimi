const fs = require('fs');
const path = require('path');
const pool = require('./src/db');

const MIGRATIONS_DIR = path.join(__dirname, 'migrations');

async function ensureTable(client) {
  await client.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      name       TEXT PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
    )
  `);
}

// Uygulanmamis migration'lari sirayla tek transaction icinde calistirir.
async function runMigrations({ dir = MIGRATIONS_DIR, log = console } = {}) {
  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await ensureTable(client);
    const applied = await client.query('SELECT name FROM schema_migrations');
    const appliedSet = new Set(applied.rows.map((r) => r.name));
    const ran = [];
    for (const file of files) {
      if (appliedSet.has(file)) continue;
      const sql = fs.readFileSync(path.join(dir, file), 'utf8');
      await client.query(sql);
      await client.query('INSERT INTO schema_migrations (name) VALUES ($1)', [file]);
      ran.push(file);
      log.log(`Migrated: ${file}`);
    }
    await client.query('COMMIT');
    return ran;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

// Bekleyen migration'lari uygulamadan listeler.
async function listPending({ dir = MIGRATIONS_DIR } = {}) {
  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await ensureTable(client);
    const { rows } = await client.query('SELECT name FROM schema_migrations');
    await client.query('COMMIT');
    const appliedSet = new Set(rows.map((r) => r.name));
    return files.filter((f) => !appliedSet.has(f));
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

async function main() {
  const dryRun = process.argv.includes('--dry-run');
  if (dryRun) {
    const pending = await listPending();
    console.log(
      pending.length
        ? `Bekleyen migration'lar (${pending.length}):\n- ${pending.join('\n- ')}`
        : 'Bekleyen migration yok.'
    );
    process.exit(0);
  }
  const ran = await runMigrations();
  console.log(ran.length ? `Applied ${ran.length} migration(s).` : 'No pending migrations.');
  process.exit(0);
}

if (require.main === module) {
  main().catch((e) => {
    console.error('Migration failed:', e.message);
    process.exit(1);
  });
}

module.exports = { runMigrations, listPending };
