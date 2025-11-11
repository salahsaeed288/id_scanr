/**
 * create_admin.js
 * استخدام: node create_admin.js your-admin-email@example.com AdminPassword "Admin Display"
 * يتطلّب ملف serviceAccountKey.json من Firebase Console (Project Settings -> Service accounts)
 */

const admin = require('firebase-admin');
const fs = require('fs');

if (process.argv.length < 5) {
  console.log('Usage: node create_admin.js email password displayName');
  process.exit(1);
}

const [ , , email, password, displayName ] = process.argv;

// load service account key from same scripts directory
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

async function main() {
  try {
    // إنشاء user في Firebase Auth
    const userRecord = await admin.auth().createUser({
      email,
      password,
      displayName,
      emailVerified: true,
    });
    console.log('Created user:', userRecord.uid);

    // إنشاء مستند users/{uid} مع role=admin
    const db = admin.firestore();
    await db.collection('users').doc(userRecord.uid).set({
      displayName,
      role: 'admin',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log('Created users doc for admin.');
    process.exit(0);
  } catch (err) {
    console.error('Error:', err);
    process.exit(1);
  }
}

main();
