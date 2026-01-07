# Session Tokens (Short-lived) - Backend Guide

This document describes the optional short-lived token flow implemented by the backend.

Why: mobile apps must not carry long-lived production secrets. The `/session` endpoint issues
short-lived JWTs (15 minutes) signed with `SESSION_SECRET`. Clients use the token to call
protected endpoints instead of embedding a long-lived `API_KEY` in the app bundle.

Endpoint
- `POST /session` — request a token
  - Body: `{ "userId": "<user-id>" }` or `{ "deviceId": "<device-id>" }`
  - Response: `{ "token": "<jwt>", "expiresIn": 900 }`

Validation
- Server middleware `middleware/sessionMiddleware.js` provides `validateSession(req,res,next)`.
  Use this to protect endpoints you want accessible only to clients with issued tokens.

Notes & Security
- `SESSION_SECRET` must be stored in Secret Manager / environment variables and never committed.
- In production, validate the caller (e.g., verify Firebase ID tokens) before issuing a session.
- This flow is additive and non-invasive: current `x-api-key` authentication remains unchanged.

Quick example: request a token from the app and use it in the `Authorization: Bearer <token>` header.
