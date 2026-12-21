// Create the default Open5GS WebUI account (admin / 1423) if none exists.
//
// The upstream WebUI only creates this account when it runs in development
// mode (server/index.js: `if (dev) { ... Account.register(...) }`). The image
// runs it in production mode, so without this script the accounts collection
// stays empty and nobody can log in.
//
// It uses the WebUI's own Account model, so the password is hashed exactly as
// the WebUI expects. Existing accounts are never modified.

const mongoose = require('mongoose');
const Account = require('./server/models/account.js');

const DB_URI = process.env.DB_URI || 'mongodb://127.0.0.1/open5gs';

(async () => {
  await mongoose.connect(DB_URI, { useNewUrlParser: true, useUnifiedTopology: true });

  if ((await Account.countDocuments()) === 0) {
    await Account.register(new Account({ username: 'admin', roles: ['admin'] }), '1423');
    console.log('--- Created default WebUI account: admin ---');
  } else {
    console.log('--- WebUI account(s) already exist, nothing to create ---');
  }

  await mongoose.disconnect();
})().catch((err) => {
  console.error('create-admin failed:', err);
  process.exit(1);
});
