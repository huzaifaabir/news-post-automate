=== News Post Automate Connector ===
Contributors: news-post-automate
Tags: rest-api, publishing, news
Requires at least: 5.6
Requires PHP: 7.4
Stable tag: 1.0.0
License: GPLv2 or later

Connects WordPress to the News Post Automate Android app through authenticated WordPress REST API routes.

== Installation ==
1. Upload the ZIP in Plugins > Add New > Upload Plugin.
2. Activate the plugin.
3. Use a dedicated WordPress account and create an Application Password under Users > Profile.
4. Connect using the HTTPS site URL, username, and Application Password in the app. Never use or share the main admin password.

== API ==
- GET /wp-json/npa/v1/site
- GET /wp-json/npa/v1/categories
- POST /wp-json/npa/v1/posts
- DELETE /wp-json/npa/v1/posts/{id}

Routes use WordPress REST authentication and WordPress capabilities. Posts are published directly only if the connected user has publish_posts; otherwise they are submitted as pending review.

== Security ==
Use HTTPS and the minimum required WordPress role. Application Passwords can be revoked independently from the main account password.
