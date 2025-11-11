// seed_persons.js
const admin = require('firebase-admin');
// load service account key from same scripts directory
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

const testPersons = [
  { fullName: 'صلاح الدين سعيد احمد ناصر بن علي جابر', idNumber: '08110153806', crimeType: 'جمال' },
];

async function seed() {
  for (const p of testPersons) {
    await db.collection('persons').add({
      ...p,
      createdBy: 'seed-script',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('Added', p.idNumber);
  }
  process.exit(0);
}

seed();
