=== News Post Automate Connector ===
Contributors: news-post-automate
Tags: rest-api, publishing, news
Requires at least: 5.6
Requires PHP: 7.4
Stable tag: 1.2.0
License: GPLv2 or later

Connects Odhikar News to the dedicated Odhikar News Android app through short-lived authenticated REST sessions.

== Installation ==
1. In WordPress, open Plugins > Add New > Upload Plugin.
2. Upload this ZIP and activate News Post Automate Connector.
3. Sign in to the Android app with the email address and password of an existing WordPress account.
4. Use HTTPS only. The app verifies the credentials and WordPress capabilities before allowing access.

== Features ==
- List the current user's news; administrators and editors can see news from all authors.
- Create news with headline, sub-headline, body, category, and optional featured image.
- Users with publish_posts publish directly; contributors without that capability submit as Pending Review.
- Edit and delete news only when WordPress grants the corresponding post capability.
- Users with publish_posts can publish eligible pending news.

== REST API ==
- POST /wp-json/npa/v1/session
- GET /wp-json/npa/v1/site
- GET /wp-json/npa/v1/categories
- GET /wp-json/npa/v1/posts
- POST /wp-json/npa/v1/media
- POST /wp-json/npa/v1/posts
- PATCH /wp-json/npa/v1/posts/{id}
- POST /wp-json/npa/v1/posts/{id}/publish
- DELETE /wp-json/npa/v1/posts/{id}

== Security ==
- All connector requests require HTTPS.
- Login attempts are rate-limited by source IP.
- The connector issues random short-lived bearer sessions; session tokens expire after 10 minutes.
- WordPress capabilities are checked separately for reading, uploading, editing, publishing, and deleting.
- Website passwords are encrypted by the app backend before storage and are not stored in this plugin.
- Use a dedicated WordPress account with only the permissions required for its role.
