// Firebase Firestore Configuration
// Real Firebase integration for persistent data storage
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

let db;
let usingMock = false;

// Initialize Firebase Admin SDK
try {
  // Check if service account file exists
  const serviceAccountPath = path.join(__dirname, 'serviceAccountKey.json');
  
  if (fs.existsSync(serviceAccountPath)) {
    const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
      projectId: process.env.FIREBASE_PROJECT_ID || 'ai-voice-note-82ce3'
    });
    console.log('✅ Firebase initialized with service account');
    db = admin.firestore();
    db.settings({ timestampsInSnapshots: true });
    console.log('✅ Firebase Firestore connected successfully');
    console.log('📊 Project ID:', process.env.FIREBASE_PROJECT_ID || 'ai-voice-note-82ce3');
  } else {
    throw new Error('Service account file not found - using mock database');
  }
} catch (error) {
  console.error('Firebase initialization error:', error.message);
  console.log('⚠️  Falling back to in-memory database for development');
  
  usingMock = true;
  
  // Fallback to in-memory mock for development
  const mockDb = {
    notes: [],
    contacts: [],
    collection(name) {
      return {
        add: async (data) => {
          const id = Math.random().toString(36).substring(7);
          if (name === 'contacts') {
            mockDb.contacts.push({ id, ...data });
          } else {
            mockDb.notes.push({ id, ...data });
          }
          return { id };
        },
        where(field, op, value) {
          return {
            orderBy(sortField, direction = 'desc') {
              return {
                get: async () => {
                  const dataSource = name === 'contacts' ? mockDb.contacts : mockDb.notes;
                  return {
                    docs: dataSource
                      .filter(item => item[field] === value)
                      .sort((a, b) => {
                        const aVal = a[sortField] || a.createdAt;
                        const bVal = b[sortField] || b.createdAt;
                        return direction === 'desc' ? (aVal < bVal ? 1 : -1) : (aVal > bVal ? 1 : -1);
                      })
                      .map(item => ({ id: item.id, data: () => item }))
                  };
                }
              };
            }
          };
        },
        doc(id) {
          return {
            get: async () => {
              const dataSource = name === 'contacts' ? mockDb.contacts : mockDb.notes;
              const item = dataSource.find(i => i.id === id);
              return {
                exists: !!item,
                data: () => item
              };
            },
            delete: async () => {
              if (name === 'contacts') {
                const index = mockDb.contacts.findIndex(c => c.id === id);
                if (index > -1) mockDb.contacts.splice(index, 1);
              } else {
                const index = mockDb.notes.findIndex(n => n.id === id);
                if (index > -1) mockDb.notes.splice(index, 1);
              }
            }
          };
        }
      };
    }
  };
  
  db = mockDb;
}

module.exports = { db, admin: admin || null, usingMock };
