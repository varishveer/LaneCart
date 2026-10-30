const env = require('../config/env');
const Admin = require('../models/Admin');

const LEGACY_ADMIN_EMAIL = 'admin@locolo.in';

async function migrateLegacyAdmin(seedEmail, seedName) {
  const legacy = await Admin.findOne({ email: LEGACY_ADMIN_EMAIL });
  if (!legacy) {
    return;
  }

  const targetEmail = seedEmail.toLowerCase();
  const existingTarget = await Admin.findOne({ email: targetEmail });

  if (existingTarget && String(existingTarget._id) !== String(legacy._id)) {
    await Admin.deleteOne({ _id: legacy._id });
    console.log(`[seed] Removed duplicate legacy admin: ${LEGACY_ADMIN_EMAIL}`);
    return;
  }

  legacy.email = targetEmail;
  legacy.name = seedName;
  await legacy.save();
  console.log(`[seed] Migrated legacy admin to ${targetEmail}`);
}

async function ensureAdmin() {
  const email = env.seedAdmin.email.toLowerCase();
  const name = env.seedAdmin.name;

  await migrateLegacyAdmin(email, name);

  await Admin.updateMany({ name: /locolo/i }, { $set: { name } });

  const existing = await Admin.findOne({ email });
  if (existing) {
    let changed = false;

    if (!existing.isActive) {
      existing.isActive = true;
      changed = true;
      console.log('Default admin re-activated');
    }

    if (existing.name !== name) {
      existing.name = name;
      changed = true;
    }

    if (changed) {
      await existing.save();
      console.log(`[seed] Updated admin profile: ${email}`);
    }

    return existing;
  }

  const passwordHash = await Admin.hashPassword(env.seedAdmin.password);
  const admin = await Admin.create({
    name,
    email,
    passwordHash,
    role: 'superadmin',
    isActive: true,
  });

  console.log('Default admin created');
  console.log(`Email: ${email}`);
  console.log(`Password: ${env.seedAdmin.password}`);
  return admin;
}

module.exports = { ensureAdmin };
