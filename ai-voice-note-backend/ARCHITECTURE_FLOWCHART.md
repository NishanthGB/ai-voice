# AI Voice Note App - Complete Architecture Flow

## System Architecture for 10K+ Devices

```mermaid
graph TB
    subgraph "iOS App Layer (10K+ Devices)"
        A[iOS App<br/>SwiftUI] -->|HTTP Requests<br/>+ x-device-id header| B{API Base URL<br/>Cloud Run}
    end
    
    subgraph "Google Cloud Run (Auto-Scaling)"
        B -->|All Requests| C[Express Server<br/>Node.js 18]
        C --> D[Auth Middleware<br/>Device ID Validation]
        D -->|Valid| E[Route Handler]
        D -->|Invalid| F[401 Unauthorized]
        
        E --> G{Router}
        
        subgraph "Public Endpoints (No Auth)"
            G -->|GET /health| H1[Health Check]
            G -->|GET /| H2[Server Info]
        end
        
        subgraph "Device Authenticated Endpoints"
            G -->|POST /upload| I1[Upload Audio]
            G -->|POST /summary| I2[Generate Summary]
            G -->|POST /save-note| I3[Save Note]
            G -->|GET /notes| I4[Get Notes]
            G -->|DELETE /note/:id| I5[Delete Note]
            G -->|POST /contact| I6[Contact Form]
            G -->|POST /session| I7[Create Session]
        end
    end
    
    subgraph "Upload Flow (/upload)"
        I1 -->|1. Multer receives| J1[Temp File Storage<br/>/usr/src/app/uploads]
        J1 -->|2. Validate size| J2{File < 25MB?}
        J2 -->|No| J3[Return 400<br/>File too large]
        J2 -->|Yes| J4[Copy to temp with<br/>original filename]
        J4 -->|3. Stream to| J5[OpenAI Whisper API<br/>Model: whisper-1]
        J5 -->|Uses| J6[OPENAI_API_KEY<br/>from Secret Manager]
        J5 -->|4. Returns| J7[Transcript Text]
        J7 -->|5. Cleanup temp files| J8[Delete uploads]
        J7 -->|6. Response| J9[Return transcript<br/>+ metadata to app]
    end
    
    subgraph "Summary Flow (/summary)"
        I2 -->|1. Receive transcript| K1[Validate transcript]
        K1 -->|2. Check length| K2{Length > 10K chars?}
        K2 -->|Yes| K3[Chunk transcript<br/>8K chunks]
        K2 -->|No| K4[Process full text]
        K3 --> K5[Process chunks<br/>in parallel]
        K5 --> K6[Combine results]
        K4 --> K7[Single OpenAI call]
        K6 --> K8[OpenAI GPT-4<br/>Chat Completion]
        K7 --> K8
        K8 -->|Uses| K9[OPENAI_API_KEY<br/>from Secret Manager]
        K8 -->|Returns| K10[Title + Summary<br/>+ Action Items<br/>+ Corrected Text]
        K10 --> K11[Return JSON to app]
    end
    
    subgraph "Notes CRUD Flow"
        I3 -->|1. Save Note| L1[Firebase Admin SDK]
        I4 -->|2. Get Notes| L1
        I5 -->|3. Delete Note| L1
        L1 -->|Authenticate with| L2[Firebase Service Account<br/>from serviceAccountKey.json<br/>bundled in Docker image]
        L1 -->|Query/Write| L3[Cloud Firestore<br/>Collection: 'notes']
        L3 -->|Filter by| L4[deviceId field]
        L3 -->|Order by| L5[createdAt desc]
        L3 -->|Verify ownership| L6[deviceId match]
        L3 --> L7[Return notes array]
    end
    
    subgraph "Secret Manager (GCP)"
        M1[OPENAI_API_KEY<br/>Version 8 latest]
        M2[Runtime Service Account<br/>965903915503-compute]
        M2 -->|Has role| M3[secretmanager.secretAccessor]
        M3 -->|Can read| M1
    end
    
    subgraph "Persistent Storage"
        N1[(Cloud Firestore<br/>Project: ai-voice-note-82ce3)]
        N1 --> N2[Collection: notes<br/>Documents with fields:]
        N2 --> N3[• id auto-generated<br/>• title<br/>• transcript<br/>• corrected_transcript<br/>• summary<br/>• action_items array<br/>• deviceId indexed<br/>• userId backward compat<br/>• createdAt timestamp<br/>• updatedAt timestamp]
    end
    
    subgraph "Scalability Features for 10K+ Devices"
        O1[Cloud Run Auto-Scaling<br/>Max 10 instances<br/>2 vCPU + 1GB RAM each]
        O2[Device-ID Based Auth<br/>No shared API keys<br/>Each device unique ID]
        O3[Firestore Horizontal Scaling<br/>Indexed by deviceId<br/>Automatic sharding]
        O4[OpenAI Rate Limits<br/>Handled per request<br/>Timeout: 10 min]
        O5[Stateless Architecture<br/>No session storage<br/>All state in Firestore]
    end
    
    subgraph "Build & Deploy Pipeline"
        P1[Source Code<br/>ai-voice-note-backend/]
        P1 -->|Dockerfile| P2[Cloud Build]
        P2 -->|Build Image| P3[gcr.io/ai-voice-note-82ce3/<br/>ai-voice-note-backend:latest]
        P3 -->|Deploy to| P4[Cloud Run Service<br/>us-central1]
        P4 -->|Expose| P5[Public URL<br/>https://ai-voice-note-backend-<br/>965903915503.us-central1.run.app]
    end
    
    J5 -.->|API Call| M1
    K8 -.->|API Call| M1
    L1 -.->|Write/Read| N1
    C -.->|Runs in| O1
    D -.->|Uses| O2
    L1 -.->|Scales with| O3
    
    style A fill:#e1f5ff
    style B fill:#fff4e1
    style N1 fill:#e8f5e9
    style M1 fill:#fce4ec
    style O1 fill:#f3e5f5
    style O2 fill:#f3e5f5
    style O3 fill:#f3e5f5
    style P5 fill:#fff9c4
```

## Endpoint Details

### 1. Health & Info (No Auth)
- **GET /health** → Returns `{"status": "ok"}`
- **GET /** → Returns server name and uptime

### 2. Upload Audio (Device Auth Required)
**Flow:**
1. Client sends audio file via multipart/form-data with `x-device-id` header
2. Multer saves to `/usr/src/app/uploads/` (ephemeral container storage)
3. Server validates file size < 25 MB (OpenAI Whisper limit)
4. Server copies to temp file with original filename (for format detection)
5. Streams file to OpenAI Whisper API using `OPENAI_API_KEY` from Secret Manager
6. Returns transcript text + metadata
7. Cleans up temp files automatically

**Storage:** Temporary (deleted after processing)  
**Limit:** 25 MB per file  
**Supported formats:** mp3, m4a, wav, flac, ogg, opus, webm, mp4, mpeg, mpga

### 3. Generate Summary (Device Auth Required)
**Flow:**
1. Client sends `{"transcript": "..."}` with `x-device-id` header
2. Server checks transcript length
3. If > 10K chars: chunks into 8K segments, processes in parallel
4. If < 10K chars: single OpenAI GPT-4 call
5. Returns title, summary, corrected_transcript, action_items array

**Storage:** None (stateless, returns immediately)  
**AI Model:** GPT-4 (gpt-4)  
**Processing:** Chunked for long transcripts to avoid token limits

### 4. Save Note (Device Auth Required)
**Flow:**
1. Client sends note data: `{title, transcript, corrected_transcript, summary, action_items}`
2. Server adds `deviceId`, `createdAt`, `updatedAt`
3. Writes to Firestore `notes` collection
4. Returns `noteId`

**Storage:** Cloud Firestore, collection `notes`  
**Indexed by:** `deviceId` (for fast queries)

### 5. Get Notes (Device Auth Required)
**Flow:**
1. Client requests with `x-device-id` header
2. Server queries Firestore: `WHERE deviceId == x-device-id ORDER BY createdAt DESC`
3. Returns array of notes

**Storage:** Read from Firestore `notes` collection  
**Scalability:** Indexed queries, horizontal scaling

### 6. Delete Note (Device Auth Required)
**Flow:**
1. Client sends DELETE to `/note/:noteId` with `x-device-id` header
2. Server verifies note exists and belongs to device
3. Deletes from Firestore
4. Returns success

**Storage:** Deletes from Firestore

### 7. Contact Form (Device Auth Required)
**Flow:**
1. Client sends `{email, subject, description}` with `x-device-id`
2. Server saves to Firestore `contacts` collection
3. Returns success

**Storage:** Cloud Firestore, collection `contacts`

### 8. Create Session (Optional)
**Flow:**
1. Client sends `{userId, deviceId}`
2. Server generates JWT token (optional feature)
3. Returns token

**Note:** Backend primarily uses device-ID auth, not JWT sessions

## Scalability for 10K+ Devices

### Architecture Features
1. **Stateless Backend**
   - No in-memory sessions
   - All state in Firestore
   - Horizontal scaling ready

2. **Cloud Run Auto-Scaling**
   - Current: Max 10 instances
   - Each instance: 2 vCPU, 1 GB RAM
   - Scales 0→10 based on traffic
   - Can increase to 100+ instances if needed

3. **Device-ID Authentication**
   - No shared API keys
   - Each device has unique ID
   - No credential leakage risk
   - Middleware validates on every request

4. **Firestore Horizontal Scaling**
   - Automatically shards data
   - Indexed queries by `deviceId`
   - Supports millions of documents
   - Sub-100ms read latency

5. **OpenAI Rate Limits**
   - Handled per-request (not shared)
   - 10-minute timeout per transcription
   - Parallel chunk processing for long transcripts
   - Client-side error handling

6. **iOS Deployment Target**
   - Set to iOS 15.0 (supports devices from iPhone 6s to latest)
   - Covers ~95% of active iOS devices

## Storage Summary

| Data Type | Storage Location | Persistence | Scalability |
|-----------|-----------------|-------------|-------------|
| Audio Files (temp) | Container `/usr/src/app/uploads` | Ephemeral (deleted after processing) | N/A |
| Notes | Firestore `notes` collection | Permanent | Horizontal sharding, indexed |
| Contact Forms | Firestore `contacts` collection | Permanent | Same as notes |
| Secrets (OpenAI key) | Secret Manager | Permanent, versioned | Access control via IAM |
| Firebase Service Account | Bundled in Docker image | Permanent (read-only) | N/A |
| Docker Image | Container Registry `gcr.io/...` | Permanent, versioned | Multiple regions |
| Logs | Cloud Logging | 30 days default | Automatic |

## Security Features

1. **Device-ID Authentication** (`x-device-id` header)
   - Validated by `authMiddleware.js`
   - Required for all endpoints except health/info
   - Stored with each note for ownership

2. **Secret Management**
   - OpenAI API key in Secret Manager (never in code)
   - Runtime SA has `secretAccessor` role only
   - Firebase service account in Docker image (read-only)

3. **Data Isolation**
   - Each device only sees own notes
   - Firestore queries filtered by `deviceId`
   - Delete operations verify ownership

4. **Rate Limiting** (Future Enhancement)
   - Can add Cloud Armor or API Gateway
   - Per-device rate limits via middleware

## Configuration Files

### Backend
- `server.js` - Express app entry point
- `Dockerfile` - Container build instructions
- `cloudbuild.yaml` - Cloud Build config
- `.gcloudignore` - Files to exclude from builds
- `package.json` - Dependencies

### Controllers
- `transcriptionController.js` - Upload & Whisper integration
- `summaryController.js` - GPT-4 summarization
- `noteController.js` - Firestore CRUD for notes
- `contactController.js` - Contact form handler
- `sessionController.js` - JWT token generation

### Config
- `config/openaiConfig.js` - OpenAI client setup
- `config/firebaseConfig.js` - Firestore connection
- `config/serviceAccountKey.json` - Firebase credentials

### Middleware
- `middleware/authMiddleware.js` - Device-ID validation
- `middleware/sessionMiddleware.js` - JWT validation (optional)
- `middleware/errorHandler.js` - Global error handling

### Routes
- `routes/transcriptionRoutes.js` - `/upload`
- `routes/summaryRoutes.js` - `/summary`
- `routes/noteRoutes.js` - `/save-note`, `/notes`, `/note/:id`
- `routes/contactRoutes.js` - `/contact`
- `routes/sessionRoutes.js` - `/session`

## Testing with Postman

1. Import `postman_collection_v2.json`
2. Import `postman_environment_production.json`
3. Set environment to "Production (GCP)"
4. Set `deviceId` variable (e.g., `test-device-123`)
5. Run requests (auth headers auto-populated)

### Test Flow
1. Health Check → No auth required
2. Upload Audio → Returns transcript
3. Generate Summary → Returns title + summary + action items
4. Save Note → Stores in Firestore
5. Get Notes → Returns saved notes
6. Delete Note → Removes from Firestore

## Production Deployment

**Current Deployment:**
- Service: `ai-voice-note-backend`
- Region: `us-central1`
- URL: `https://ai-voice-note-backend-965903915503.us-central1.run.app`
- Revision: `ai-voice-note-backend-00006-bpr`
- Image: `gcr.io/ai-voice-note-82ce3/ai-voice-note-backend:latest`

**Deploy Command:**
```bash
gcloud run deploy ai-voice-note-backend \
  --image gcr.io/ai-voice-note-82ce3/ai-voice-note-backend:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 1Gi \
  --cpu 2 \
  --timeout 600 \
  --max-instances 10 \
  --set-env-vars NODE_ENV=production \
  --update-secrets OPENAI_API_KEY=OPENAI_API_KEY:latest \
  --project=ai-voice-note-82ce3
```

## iOS App Integration

1. Update `Info.plist` or `APIClient.swift`:
   ```swift
   let API_BASE_URL = "https://ai-voice-note-backend-965903915503.us-central1.run.app"
   ```

2. Set device ID header in all requests:
   ```swift
   request.setValue(deviceId, forHTTPHeaderField: "x-device-id")
   ```

3. Remove any hardcoded API keys (server handles OpenAI keys)

## Monitoring & Logs

**View Logs:**
```bash
gcloud run services logs read ai-voice-note-backend \
  --region us-central1 \
  --project=ai-voice-note-82ce3 \
  --limit=100
```

**View Metrics:**
- Cloud Console → Cloud Run → ai-voice-note-backend → Metrics
- Monitor: Request count, latency, error rate, instance count

## Cost Optimization

1. **Cloud Run:** Pay per request (first 2M requests/month free)
2. **Firestore:** Pay per read/write (50K reads/day free)
3. **OpenAI API:** Pay per token (charged to your OpenAI account)
4. **Secret Manager:** $0.06 per secret version per month
5. **Container Registry:** Storage costs only

**Estimated cost for 10K devices:**
- Assuming 10 notes per user per month = 100K notes
- Firestore: ~$0.18 (100K writes + 200K reads)
- Cloud Run: ~$5-10 (depending on traffic)
- OpenAI: Variable (based on audio/transcript length)
- Total backend: ~$15-30/month (excluding OpenAI usage)

---

## Quick Reference

| Component | Technology | Purpose |
|-----------|-----------|---------|
| Backend | Node.js 18 + Express | API server |
| Hosting | Google Cloud Run | Serverless container platform |
| Database | Cloud Firestore | NoSQL document store |
| AI | OpenAI Whisper + GPT-4 | Transcription + Summarization |
| Secrets | Secret Manager | Secure key storage |
| Build | Cloud Build | CI/CD pipeline |
| Auth | Device ID (x-device-id header) | Per-device authentication |
| iOS | Swift/SwiftUI | Mobile client |
| Deployment Target | iOS 15.0+ | Supports 10K+ devices |

---

**Last Updated:** January 2, 2026  
**Version:** Production v1.0  
**Status:** ✅ Deployed and operational
