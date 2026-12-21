# News Post Automate Backend

Node.js + Express API for the News Post Automate Android app.

## Render configuration

- Runtime: Node
- Root Directory: `backend`
- Build Command: `npm install`
- Start Command: `npm start`
- Health Check Path: `/health`

Required Render environment variables:

- `MONGODB_URI`: MongoDB Atlas connection string for database `news_post_automate`
- `JWT_SECRET`: random secret of at least 32 characters
- `APP_ENCRYPTION_KEY`: 32 random bytes encoded as 64 hexadecimal characters

Optional first-run superadmin bootstrap:

- `BOOTSTRAP_ADMIN_EMAIL`
- `BOOTSTRAP_ADMIN_PASSWORD`

The bootstrap user is created only when that email does not already exist. Remove the bootstrap password variable after the first successful startup.

## API currently implemented

- `GET /health`
- `POST /api/auth/login`
- `GET /api/auth/me`
- `GET /api/portals`
- `POST /api/portals`
- `GET /api/admin/users`

WordPress publishing, media upload, and post history endpoints are not implemented yet. Portal creation currently encrypts the supplied credential at rest; it does not yet verify a WordPress login or publish a post.

Never commit real credentials or secrets.
