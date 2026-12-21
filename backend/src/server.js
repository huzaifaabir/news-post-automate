const express = require('express');
const mongoose = require('mongoose');
const helmet = require('helmet');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { User, Portal } = require('./models');
const { encryptSecret } = require('./security');

const app = express();
const port = Number(process.env.PORT || 10000);
const jwtSecret = process.env.JWT_SECRET || '';

app.disable('x-powered-by');
app.use(helmet());
app.use(cors({ origin: process.env.CORS_ORIGIN ? process.env.CORS_ORIGIN.split(',').map(x => x.trim()) : false }));
app.use(express.json({ limit: '1mb' }));

const loginLimiter = rateLimit({ windowMs: 15 * 60 * 1000, limit: 10, standardHeaders: 'draft-7', legacyHeaders: false });

function requireConfig() {
  for (const key of ['MONGODB_URI', 'JWT_SECRET', 'APP_ENCRYPTION_KEY']) {
    if (!process.env[key]) throw new Error(`Missing required environment variable: ${key}`);
  }
  if (jwtSecret.length < 32) throw new Error('JWT_SECRET must contain at least 32 characters.');
}

function auth(req, res, next) {
  const token = (req.headers.authorization || '').replace(/^Bearer\s+/i, '');
  if (!token) return res.status(401).json({ error: 'Authentication required.' });
  try {
    req.user = jwt.verify(token, jwtSecret);
    return next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired session.' });
  }
}

function requireRole(...roles) {
  return (req, res, next) => roles.includes(req.user.role)
    ? next()
    : res.status(403).json({ error: 'You do not have permission to perform this action.' });
}

app.get('/health', (_req, res) => {
  res.status(200).json({
    ok: true,
    service: 'news-post-automate-backend',
    database: mongoose.connection.readyState === 1 ? 'connected' : 'disconnected',
  });
});

app.post('/api/auth/login', loginLimiter, async (req, res, next) => {
  try {
    const email = String(req.body.email || '').trim().toLowerCase();
    const password = String(req.body.password || '');
    if (!email || !password) return res.status(400).json({ error: 'Email and password are required.' });
    const user = await User.findOne({ email }).select('+passwordHash');
    if (!user || !user.active || !(await bcrypt.compare(password, user.passwordHash))) {
      return res.status(401).json({ error: 'Email or password is incorrect, or access is disabled.' });
    }
    const token = jwt.sign({ sub: user.id, email: user.email, role: user.role }, jwtSecret, { expiresIn: '12h', issuer: 'news-post-automate' });
    return res.json({ token, expiresIn: 43200, user: { id: user.id, email: user.email, name: user.name, role: user.role } });
  } catch (error) { return next(error); }
});

app.get('/api/auth/me', auth, async (req, res, next) => {
  try {
    const user = await User.findById(req.user.sub).select('email name role active');
    if (!user || !user.active) return res.status(401).json({ error: 'Account is inactive.' });
    return res.json({ user });
  } catch (error) { return next(error); }
});

app.get('/api/portals', auth, async (req, res, next) => {
  try {
    const portals = await Portal.find({ owner: req.user.sub }).select('-credential');
    return res.json({ portals });
  } catch (error) { return next(error); }
});

app.post('/api/portals', auth, requireRole('superadmin', 'admin', 'representative', 'contributor'), async (req, res, next) => {
  try {
    const siteUrl = String(req.body.siteUrl || '').trim().replace(/\/$/, '');
    const username = String(req.body.username || '').trim();
    const password = String(req.body.password || '');
    let parsed;
    try { parsed = new URL(siteUrl); } catch { return res.status(400).json({ error: 'A valid website URL is required.' }); }
    if (parsed.protocol !== 'https:') return res.status(400).json({ error: 'Only HTTPS websites are accepted.' });
    if (!username || !password) return res.status(400).json({ error: 'WordPress username and password are required.' });
    const credential = encryptSecret(password);
    const portal = await Portal.create({ owner: req.user.sub, siteUrl, username, credential, platform: 'wordpress' });
    return res.status(201).json({ portal: { id: portal.id, siteUrl: portal.siteUrl, username: portal.username, platform: portal.platform, connectionStatus: portal.connectionStatus } });
  } catch (error) {
    if (error.code === 11000) return res.status(409).json({ error: 'This website is already connected to your account.' });
    return next(error);
  }
});

app.post('/api/admin/users', auth, requireRole('superadmin', 'admin'), async (req, res, next) => {
  try {
    const email = String(req.body.email || '').trim().toLowerCase();
    const name = String(req.body.name || '').trim();
    const password = String(req.body.password || '');
    const role = String(req.body.role || '');
    const allowedRoles = req.user.role === 'superadmin'
      ? ['superadmin', 'admin', 'representative', 'contributor']
      : ['representative', 'contributor'];
    if (!email || !/^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(email)) {
      return res.status(400).json({ error: 'A valid email address is required.' });
    }
    if (password.length < 10) return res.status(400).json({ error: 'Password must be at least 10 characters.' });
    if (!allowedRoles.includes(role)) return res.status(403).json({ error: 'You cannot assign this role.' });
    const passwordHash = await bcrypt.hash(password, 12);
    const user = await User.create({ email, name, role, passwordHash, active: true });
    return res.status(201).json({ user: { id: user.id, email: user.email, name: user.name, role: user.role, active: user.active } });
  } catch (error) {
    if (error.code === 11000) return res.status(409).json({ error: 'This email is already authorized.' });
    return next(error);
  }
});

app.get('/api/admin/users', auth, requireRole('superadmin', 'admin'), async (_req, res, next) => {
  try {
    const users = await User.find().select('email name role active createdAt').sort({ createdAt: -1 });
    return res.json({ users });
  } catch (error) { return next(error); }
});

app.use((error, _req, res, _next) => {
  console.error(error);
  return res.status(500).json({ error: 'Internal server error.' });
});

async function start() {
  requireConfig();
  await mongoose.connect(process.env.MONGODB_URI, { serverSelectionTimeoutMS: 10000 });
  const adminEmail = String(process.env.BOOTSTRAP_ADMIN_EMAIL || '').trim().toLowerCase();
  const adminPassword = process.env.BOOTSTRAP_ADMIN_PASSWORD || '';
  if (adminEmail && adminPassword) {
    const exists = await User.exists({ email: adminEmail });
    if (!exists) {
      const passwordHash = await bcrypt.hash(adminPassword, 12);
      await User.create({ email: adminEmail, passwordHash, role: 'superadmin', name: 'App Super Admin' });
      console.log('Bootstrap superadmin created.');
    }
  }
  app.listen(port, '0.0.0.0', () => console.log(`API listening on ${port}`));
}

start().catch(error => {
  console.error('Backend startup failed:', error.message);
  process.exit(1);
});
