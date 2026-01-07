const axios = require('axios');
const FormData = require('form-data');
const fs = require('fs');
const path = require('path');

// Load environment variables
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const base = 'http://127.0.0.1:5000';
const API_KEY = process.env.API_KEY;

async function testUpload() {
  console.log('=== Testing Audio Upload Endpoint ===\n');
  
  // Create a test audio file (very basic WAV file header)
  const testAudioPath = path.join(__dirname, 'test-audio.wav');
  
  // Create a minimal valid WAV file (44 bytes header + some silence)
  const wavHeader = Buffer.from([
    0x52, 0x49, 0x46, 0x46, // "RIFF"
    0x24, 0x00, 0x00, 0x00, // File size - 8
    0x57, 0x41, 0x56, 0x45, // "WAVE"
    0x66, 0x6D, 0x74, 0x20, // "fmt "
    0x10, 0x00, 0x00, 0x00, // Subchunk1Size (16 for PCM)
    0x01, 0x00,             // AudioFormat (1 for PCM)
    0x01, 0x00,             // NumChannels (1 = mono)
    0x44, 0xAC, 0x00, 0x00, // SampleRate (44100)
    0x88, 0x58, 0x01, 0x00, // ByteRate
    0x02, 0x00,             // BlockAlign
    0x10, 0x00,             // BitsPerSample (16)
    0x64, 0x61, 0x74, 0x61, // "data"
    0x00, 0x00, 0x00, 0x00  // Subchunk2Size (0 bytes of data)
  ]);
  
  fs.writeFileSync(testAudioPath, wavHeader);
  
  try {
    const form = new FormData();
    form.append('file', fs.createReadStream(testAudioPath), {
      filename: 'test-audio.wav',
      contentType: 'audio/wav'
    });
    
    console.log('POST /upload (Audio transcription)');
    console.log('Note: This requires a valid audio file. Testing with minimal WAV...\n');
    
    const response = await axios.post(`${base}/upload`, form, {
      headers: {
        ...form.getHeaders(),
        'x-api-key': API_KEY
      },
      maxBodyLength: Infinity,
      maxContentLength: Infinity
    });
    
    console.log('✓ Upload successful:', response.data);
    
  } catch (error) {
    if (error.response) {
      console.error('✗ Upload error:', error.response.data);
      console.log('\nNote: The minimal test audio file may not be sufficient for OpenAI Whisper.');
      console.log('To properly test this endpoint, use a real audio file (mp3, m4a, wav, etc.)');
    } else {
      console.error('✗ Error:', error.message);
    }
  } finally {
    // Clean up test file
    if (fs.existsSync(testAudioPath)) {
      fs.unlinkSync(testAudioPath);
      console.log('\nTest audio file cleaned up.');
    }
  }
}

testUpload();
