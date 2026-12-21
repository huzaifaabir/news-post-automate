const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  email: { type: String, required: true, unique: true, lowercase: true, trim: true },
  name: { type: String, default: '' },
  role: { type: String, enum: ['superadmin', 'admin', 'representative', 'contributor'], required: true },
  active: { type: Boolean, default: true },
  passwordHash: { type: String, required: true, select: false },
}, { timestamps: true });

const portalSchema = new mongoose.Schema({
  owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  siteUrl: { type: String, required: true, trim: true },
  siteName: { type: String, default: '' },
  platform: { type: String, enum: ['wordpress'], default: 'wordpress' },
  username: { type: String, required: true },
  credential: {
    iv: { type: String, required: true },
    tag: { type: String, required: true },
    data: { type: String, required: true },
  },
  connectionStatus: { type: String, enum: ['unverified', 'connected', 'failed'], default: 'unverified' },
  lastCheckedAt: { type: Date, default: null },
}, { timestamps: true });

portalSchema.index({ owner: 1, siteUrl: 1 }, { unique: true });

module.exports = {
  User: mongoose.model('User', userSchema),
  Portal: mongoose.model('Portal', portalSchema),
};
