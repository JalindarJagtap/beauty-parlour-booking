require('dotenv').config();
const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { Pool } = require('pg');

const app = express();
app.use(cors());
app.use(express.json({ limit: '2mb' }));

const JWT_SECRET = process.env.JWT_SECRET || 'dev_secret_change_in_production';

if (!process.env.DATABASE_URL) {
  console.warn('WARNING: DATABASE_URL is not set. Set it in Vercel Environment Variables.');
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DATABASE_URL && process.env.DATABASE_URL.includes('localhost')
    ? false
    : { rejectUnauthorized: false },
});

let dbInitialized = false;

async function ensureTables() {
  if (dbInitialized) return;
  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id SERIAL PRIMARY KEY,
      name VARCHAR(120) NOT NULL,
      mobile VARCHAR(20) UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      created_at TIMESTAMPTZ DEFAULT NOW()
    );
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS call_logs (
      id SERIAL PRIMARY KEY,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      call_key VARCHAR(128) NOT NULL,
      phone_number VARCHAR(40) NOT NULL,
      contact_name VARCHAR(150) DEFAULT '',
      call_type VARCHAR(20) NOT NULL,
      duration_seconds INTEGER NOT NULL DEFAULT 0,
      call_timestamp BIGINT NOT NULL,
      synced_at TIMESTAMPTZ DEFAULT NOW(),
      UNIQUE (user_id, call_key)
    );
  `);
  await pool.query(`
    CREATE INDEX IF NOT EXISTS idx_call_logs_user_ts
    ON call_logs (user_id, call_timestamp DESC);
  `);
  dbInitialized = true;
}

function normalizeMobile(mobile) {
  return String(mobile || '').replace(/\D/g, '').slice(-10);
}

function authMiddleware(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: 'Unauthorized: missing token' });
  }
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Unauthorized: invalid or expired token' });
  }
}

app.get('/', (req, res) => {
  res.json({
    service: 'CRM Call Log API',
    status: 'running',
    endpoints: [
      'GET /api/health',
      'POST /api/auth/register',
      'POST /api/auth/login',
      'POST /api/call-logs/sync',
      'GET /api/call-logs',
    ],
  });
});

app.get('/api/health', async (req, res) => {
  try {
    await ensureTables();
    await pool.query('SELECT 1');
    res.json({ ok: true, db: 'connected' });
  } catch (err) {
    res.status(500).json({ ok: false, error: err.message });
  }
});

// Register with Mobile Number + Password (100% Free, no paid OTP)
app.post('/api/auth/register', async (req, res) => {
  try {
    await ensureTables();
    const name = String(req.body.name || 'CRM User').trim();
    const mobile = normalizeMobile(req.body.mobile);
    const password = String(req.body.password || '');

    if (mobile.length < 10) {
      return res.status(400).json({ error: 'Valid 10-digit mobile number is required' });
    }
    if (password.length < 6) {
      return res.status(400).json({ error: 'Password must be at least 6 characters' });
    }

    const existing = await pool.query('SELECT id FROM users WHERE mobile = $1', [mobile]);
    if (existing.rows.length > 0) {
      return res.status(409).json({ error: 'Mobile number already registered' });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const result = await pool.query(
      'INSERT INTO users (name, mobile, password_hash) VALUES ($1, $2, $3) RETURNING id, name, mobile, created_at',
      [name, mobile, passwordHash]
    );
    const user = result.rows[0];
    const token = jwt.sign({ id: user.id, mobile: user.mobile }, JWT_SECRET, { expiresIn: '90d' });

    res.status(201).json({ token, user });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Login with Mobile Number + Password
app.post('/api/auth/login', async (req, res) => {
  try {
    await ensureTables();
    const mobile = normalizeMobile(req.body.mobile);
    const password = String(req.body.password || '');

    if (mobile.length < 10 || !password) {
      return res.status(400).json({ error: 'Mobile number and password are required' });
    }

    const result = await pool.query(
      'SELECT id, name, mobile, password_hash FROM users WHERE mobile = $1',
      [mobile]
    );
    if (result.rows.length === 0) {
      return res.status(401).json({ error: 'Invalid mobile number or password' });
    }

    const user = result.rows[0];
    const valid = await bcrypt.compare(password, user.password_hash);
    if (!valid) {
      return res.status(401).json({ error: 'Invalid mobile number or password' });
    }

    const token = jwt.sign({ id: user.id, mobile: user.mobile }, JWT_SECRET, { expiresIn: '90d' });
    res.json({
      token,
      user: { id: user.id, name: user.name, mobile: user.mobile },
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Continuous Call Log Sync API (batch or single log, deduplicated)
app.post('/api/call-logs/sync', authMiddleware, async (req, res) => {
  try {
    await ensureTables();
    const logs = Array.isArray(req.body.logs) ? req.body.logs : [req.body];
    if (logs.length === 0) {
      return res.json({ synced: 0 });
    }

    let inserted = 0;
    for (const item of logs) {
      const phoneNumber = String(item.phone_number || item.number || '').trim();
      const callTimestamp = Number(item.call_timestamp || item.timestamp || 0);
      const durationSeconds = Number(item.duration_seconds || item.duration || 0);
      const callType = String(item.call_type || item.type || 'UNKNOWN').toUpperCase();
      const contactName = String(item.contact_name || item.name || '').trim();

      if (!phoneNumber || !callTimestamp) continue;

      const callKey = String(
        item.call_key || `${phoneNumber}_${callTimestamp}_${durationSeconds}_${callType}`
      ).slice(0, 128);

      const result = await pool.query(
        `INSERT INTO call_logs
          (user_id, call_key, phone_number, contact_name, call_type, duration_seconds, call_timestamp)
         VALUES ($1, $2, $3, $4, $5, $6, $7)
         ON CONFLICT (user_id, call_key) DO NOTHING`,
        [req.user.id, callKey, phoneNumber, contactName, callType, durationSeconds, callTimestamp]
      );
      inserted += result.rowCount;
    }

    res.json({ ok: true, received: logs.length, newly_synced: inserted });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Fetch Synced Call Logs for the Call Log Module UI
app.get('/api/call-logs', authMiddleware, async (req, res) => {
  try {
    await ensureTables();
    const type = req.query.type ? String(req.query.type).toUpperCase() : null;
    const search = req.query.search ? String(req.query.search).trim() : null;
    const limit = Math.min(Number(req.query.limit || 100), 500);
    const offset = Math.max(Number(req.query.offset || 0), 0);

    const params = [req.user.id];
    const conditions = ['user_id = $1'];

    if (type && type !== 'ALL') {
      params.push(type);
      conditions.push(`call_type = $${params.length}`);
    }
    if (search) {
      params.push(`%${search}%`);
      conditions.push(`(phone_number ILIKE $${params.length} OR contact_name ILIKE $${params.length})`);
    }

    params.push(limit, offset);
    const query = `
      SELECT id, call_key, phone_number, contact_name, call_type, duration_seconds, call_timestamp, synced_at
      FROM call_logs
      WHERE ${conditions.join(' AND ')}
      ORDER BY call_timestamp DESC
      LIMIT $${params.length - 1} OFFSET $${params.length}
    `;

    const result = await pool.query(query, params);
    res.json({ logs: result.rows, count: result.rows.length });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const PORT = process.env.PORT || 3000;
if (require.main === module) {
  app.listen(PORT, () => console.log(`CRM Call Log API running on port ${PORT}`));
}

module.exports = app;
