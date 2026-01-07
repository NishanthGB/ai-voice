# 📮 Postman Testing Guide - Device ID Authentication

## 🚀 Backend Server

**Local URL:** `http://localhost:5000`

**To Start:**
```powershell
cd ai-voice-note-backend
npm start
```

## 🔑 Authentication

**Device ID Based** (No API Key needed)
- Header: `x-device-id: your-test-device-id`
- Example: `x-device-id: test-device-123`

⚠️ **Important:** All endpoints (except `/health` and `/`) require the `x-device-id` header!

---

## 📋 All Endpoints to Test

### 1️⃣ Health Check
**No authentication needed**

```
GET http://localhost:5000/health
```

**Expected Response:**
```json
{
  "status": "ok"
}
```

---

### 2️⃣ Root Endpoint
**No authentication needed**

```
GET http://localhost:5000/
```

**Expected Response:**
```json
{
  "name": "AI Voice Note Backend",
  "status": "ok",
  "uptime": 123.456
}
```

---

### 3️⃣ Upload Audio (Transcription)
**Requires:** `x-device-id` header

⚠️ **IMPORTANT LIMITS:**
- **Maximum file size:** 25 MB (OpenAI Whisper API limit)
- **Recommended duration:** 10-15 minutes per file
- **For longer audio:** Split into smaller chunks

```
POST http://localhost:5000/upload
Headers:
  x-device-id: test-device-123
Body: form-data
  audio: [select an audio file - .m4a, .mp3, .wav, etc.]
```

**⏱️ Processing Time:**
- 5-minute audio: ~30-60 seconds
- 15-minute audio: ~2-3 minutes
- 20-minute audio: ~3-5 minutes

**Expected Response:**
```json
{
  "success": true,
  "transcript": "This is the transcribed text from your audio...",
  "metadata": {
    "fileName": "audio.m4a",
    "fileSize": 12345678,
    "duration": 1234,
    "language": "en",
    "model": "whisper-1"
  }
}
```

**If file is too large (>25MB):**
```json
{
  "error": "Audio file too large for transcription. Maximum size is 25MB, your file is 35.2MB.",
  "suggestion": "Please compress your audio file or split it into smaller segments (e.g., 15-20 minute chunks).",
  "fileSize": 36925440,
  "maxSize": 26214400
}
```

**Test with cURL:**
```powershell
curl -X POST http://localhost:5000/upload `
  -H "x-device-id: test-device-123" `
  -F "audio=@path/to/your/audio.m4a"
```

---

### 4️⃣ Generate Summary
**Requires:** `x-device-id` header

```
POST http://localhost:5000/summary
Headers:
  x-device-id: test-device-123
  Content-Type: application/json
Body (raw JSON):
{
  "transcript": "Your transcribed text here. This should be a longer text to get a meaningful summary."
}
```

**Expected Response:**
```json
{
  "title": "Summary Title",
  "summary": "Brief summary of the transcript...",
  "action_items": [
    "Action item 1",
    "Action item 2"
  ]
}
```

---

### 5️⃣ Validate Transcript (Summary)
**Requires:** `x-device-id` header

```
POST http://localhost:5000/summary/validate
Headers:
  x-device-id: test-device-123
  Content-Type: application/json
Body (raw JSON):
{
  "transcript": "Text to validate"
}
```

**Expected Response:**
```json
{
  "valid": true,
  "message": "Transcript is valid"
}
```

---

### 6️⃣ Save Note
**Requires:** `x-device-id` header

```
POST http://localhost:5000/save-note
Headers:
  x-device-id: test-device-123
  Content-Type: application/json
Body (raw JSON):
{
  "title": "My First Note",
  "transcript": "This is the full transcript text...",
  "summary": "This is a brief summary...",
  "action_items": ["Task 1", "Task 2"],
  "userId": "test-device-123"
}
```

**Expected Response:**
```json
{
  "message": "Note saved successfully",
  "noteId": "abc123xyz789"
}
```

---

### 7️⃣ Get All Notes
**Requires:** `x-device-id` header

```
GET http://localhost:5000/notes?userId=test-device-123
Headers:
  x-device-id: test-device-123
```

**Expected Response:**
```json
[
  {
    "id": "note123",
    "title": "My First Note",
    "transcript": "Full transcript...",
    "summary": "Brief summary...",
    "action_items": ["Task 1", "Task 2"],
    "userId": "test-device-123",
    "createdAt": "2026-01-01T12:00:00.000Z"
  }
]
```

---

### 8️⃣ Get Single Note
**Requires:** `x-device-id` header

```
GET http://localhost:5000/note/:noteId
Headers:
  x-device-id: test-device-123
```

Example: `http://localhost:5000/note/abc123xyz789`

---

### 9️⃣ Update Note
**Requires:** `x-device-id` header

```
PUT http://localhost:5000/note/:noteId
Headers:
  x-device-id: test-device-123
  Content-Type: application/json
Body (raw JSON):
{
  "title": "Updated Title",
  "transcript": "Updated transcript...",
  "summary": "Updated summary...",
  "action_items": ["New task"]
}
```

---

### 🔟 Delete Note
**Requires:** `x-device-id` header

```
DELETE http://localhost:5000/note/:noteId
Headers:
  x-device-id: test-device-123
```

**Expected Response:**
```json
{
  "message": "Note deleted successfully"
}
```

---

### 1️⃣1️⃣ Submit Contact Form
**Requires:** `x-device-id` header

```
POST http://localhost:5000/contact
Headers:
  x-device-id: test-device-123
  Content-Type: application/json
Body (raw JSON):
{
  "name": "John Doe",
  "email": "john@example.com",
  "message": "I have a question about the app..."
}
```

**Expected Response:**
```json
{
  "message": "Contact form submitted successfully"
}
```

---

### 1️⃣2️⃣ Create Session (Optional)
**No authentication needed**

```
POST http://localhost:5000/session
Headers:
  Content-Type: application/json
Body (raw JSON):
{
  "deviceId": "test-device-123"
}
```

**Expected Response:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiIs...",
  "deviceId": "test-device-123"
}
```

---

## 🎯 Quick Test Workflow

### Step 1: Check Health
```
GET http://localhost:5000/health
```

### Step 2: Upload Audio
```
POST http://localhost:5000/upload
Header: x-device-id: test-123
Body: audio file
```
→ Save the `transcript` from response

### Step 3: Generate Summary
```
POST http://localhost:5000/summary
Header: x-device-id: test-123
Body: { "transcript": "paste transcript here" }
```
→ Save the `title`, `summary`, and `action_items`

### Step 4: Save Note
```
POST http://localhost:5000/save-note
Header: x-device-id: test-123
Body: {
  "title": "from step 3",
  "transcript": "from step 2",
  "summary": "from step 3",
  "action_items": ["from step 3"],
  "userId": "test-123"
}
```
→ Save the `noteId`

### Step 5: Get All Notes
```
GET http://localhost:5000/notes?userId=test-123
Header: x-device-id: test-123
```

### Step 6: Delete Note
```
DELETE http://localhost:5000/note/[noteId from step 4]
Header: x-device-id: test-123
```

---

## ⚙️ Postman Environment Variables

Create a Postman Environment with these variables:

| Variable | Value |
|----------|-------|
| `baseUrl` | `http://localhost:5000` |
| `deviceId` | `test-device-123` |
| `userId` | `test-device-123` |

Then use in requests:
- URL: `{{baseUrl}}/upload`
- Header: `x-device-id: {{deviceId}}`

---

## ❌ Common Errors

### 401 Unauthorized
```json
{
  "error": "Unauthorized: Device ID required",
  "message": "Please provide x-device-id header"
}
```
**Solution:** Add `x-device-id` header to your request

### 500 Internal Server Error
- Check if `OPENAI_API_KEY` is set in `.env` file
- Check backend logs for specific error

### Cannot connect to server
- Make sure backend is running: `npm start`
- Check correct port: `5000`

---

## 🎨 Import Existing Postman Collection

The project includes a Postman collection file:
```
ai-voice-note-backend/postman_collection_v2.json
```

**To Import:**
1. Open Postman
2. Click **Import**
3. Select `postman_collection_v2.json`
4. Update `baseUrl` to `http://localhost:5000`
5. Add `x-device-id: test-device-123` header to each request

---

## ✅ Testing Checklist

- [ ] Health check works
- [ ] Root endpoint returns server info
- [ ] Upload audio returns transcript
- [ ] Generate summary works with transcript
- [ ] Save note to Firestore
- [ ] Get all notes for user
- [ ] Get single note by ID
- [ ] Update note
- [ ] Delete note
- [ ] Contact form submission
- [ ] All endpoints return proper errors without x-device-id

---

**Backend is ready for testing!** 🚀
