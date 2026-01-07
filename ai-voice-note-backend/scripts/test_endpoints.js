require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });
const axios = require('axios');

const base = 'http://127.0.0.1:5000';
const API_KEY = process.env.API_KEY;

// Helper to create headers with API key
const getHeaders = () => ({
  'Content-Type': 'application/json',
  'x-api-key': API_KEY
});

async function run() {
  try {
    console.log('=== Testing AI Voice Note Backend Endpoints ===\n');
    
    console.log('GET /health');
    const h = await axios.get(`${base}/health`);
    console.log('✓ Health check:', h.data);

    console.log('\nPOST /session');
    const s = await axios.post(`${base}/session`, { userId: 'dev-user' }, { headers: { 'Content-Type': 'application/json' } });
    console.log('✓ Session created:', s.data);

    console.log('\nPOST /save-note');
    const note = await axios.post(`${base}/save-note`, 
      { title: 'Test Note', transcript: 'Hello world', userId: 'dev-user' }, 
      { headers: getHeaders() }
    );
    console.log('✓ Note saved:', note.data);

    console.log('\nGET /notes');
    const notes = await axios.get(`${base}/notes`, { 
      params: { userId: 'dev-user' },
      headers: getHeaders()
    });
    console.log('✓ Notes retrieved:', notes.data.length, 'notes found');

    console.log('\nPOST /contact');
    const contact = await axios.post(`${base}/contact`, 
      { email: 'test@example.com', subject: 'Test Contact', description: 'Test message', userId: 'dev-user' }, 
      { headers: getHeaders() }
    );
    console.log('✓ Contact submitted:', contact.data);

    console.log('\nPOST /summary (requires OPENAI_API_KEY)');
    try {
      const summary = await axios.post(`${base}/summary`, 
        { transcript: 'I need to buy groceries tomorrow morning and call the dentist to schedule an appointment. Also remember to finish the project report by Friday.' }, 
        { headers: getHeaders() }
      );
      console.log('✓ Summary generated:', summary.data);
    } catch (e) {
      console.error('✗ Summary error:', e.response ? e.response.data : e.message);
    }

    console.log('\n=== All basic tests completed ===');

  } catch (err) {
    console.error('\n✗ Test runner error:', err.response ? err.response.data : err.message);
    if (err.response) {
      console.error('Status:', err.response.status);
      console.error('Headers:', err.response.headers);
    }
    process.exit(1);
  }
}

run();
