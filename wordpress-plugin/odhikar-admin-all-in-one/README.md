# Odhikar Admin All-in-One 1.0.0

A single WordPress plugin package combining the Odhikar Admin Connector 1.5.0 user/news APIs with the Pending News Notifier 1.0.4 browser push module, plus compatibility additions for email login and profile avatar uploads.

## Install safely
1. Back up the WordPress site.
2. Keep the previous connector and notifier plugins active until the new plugin has been tested on a staging copy.
3. Do not activate this alongside either previous connector: both register the same `npa/v1` routes.
4. Once tested, deactivate the old connector and notifier, then activate this plugin.
5. Verify login, site capabilities, categories, post list/create/edit/publish/delete, user management, bulk actions, profile, avatar upload and browser push notifications.

## Firebase
The notifier retains its existing WordPress settings page under Settings → Odhikar Notifications. Existing options and device table use the same option/table names, so they remain available after migration.

## Important
This package has been assembled from the PHP files provided in the repository. It has not yet been tested against the live odhikar.news WordPress site or the Android APK. Browser push is provided by the notifier module; Android push delivery still depends on the app/backend FCM registration and delivery path.


Build workflow: `.github/workflows/build-odhikar-admin-all-in-one.yml`.
