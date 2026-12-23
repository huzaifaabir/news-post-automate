# News Post Automate Backend

Node.js + Express API for the News Post Automate Android app.

## Render configuration

- Runtime: Node
- Root Directory: `backend`
- Build Command: `npm install`
- Start Command: `npm start`
- Health Check Path: `/health`

Required Render environment variables:

- `MONGODB_URI`: MongoDB Atlas connection string
- `JWT_SECRET`: random secret of at least 32 characters
- `APP_ENCRYPTION_KEY`: 32 random bytes encoded as 64 hexadecimal characters

## Account and portal behavior

- Users register and log in with an email and password.
- Passwords are hashed with bcrypt; API sessions use signed JWTs.
- A user account can be used on multiple devices at the same time.
- Portals are owned by the account, not by an individual device.
- One website can be connected more than once when each connection uses a different WordPress admin username/email.
- The same website + same admin username/email cannot be added twice to one account.
- Website passwords are encrypted at rest using AES-256-GCM.
- When an existing installation logs into an account, legacy portals created by that installation are claimed by that account where there is no duplicate.

## API endpoints

- `GET /health`
- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/auth/me`
- `GET /api/portals` (Bearer token required)
- `POST /api/portals` (Bearer token required)

WordPress publishing, media upload, and post history endpoints are not implemented yet. Portal creation currently verifies a WordPress login and the ability to open the dashboard and new-post screen; websites that require a CAPTCHA or block automated login verification may reject this check.

Never commit real credentials or secrets.
