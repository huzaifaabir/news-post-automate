# News Post Automate Connector

## Install
1. In WordPress Admin, open **Plugins → Add New Plugin → Upload Plugin**.
2. Upload the `news-post-automate.zip` package and activate **News Post Automate Connector**.
3. Open **Users → Profile** for the WordPress account that will publish news.
4. Under **Application Passwords**, create a dedicated password named `News Post Automate`.
5. In the Android app, connect using the site URL, WordPress username and this Application Password. Do not use or share the account's normal login password.

## API
The plugin exposes authenticated WordPress REST endpoints under `/wp-json/npa/v1/`:
- `GET site` — site identity and current user's capabilities
- `GET categories` — available post categories
- `POST posts` — creates a post as Published when the authenticated user has `publish_posts`; otherwise Pending Review
- `DELETE posts/{id}` — moves a post to Trash when WordPress permits that user to delete it

WordPress Application Passwords are sent using HTTP Basic authentication over HTTPS. WordPress checks the actual connected user's capabilities for every action. The plugin does not create an app-specific role or bypass WordPress permissions.

## Notes
- Use HTTPS on the website.
- The account must have permission to edit posts to connect and submit news.
- This first connector version accepts an existing WordPress media attachment ID for a featured image. The app/backend media-upload flow is being added separately.
