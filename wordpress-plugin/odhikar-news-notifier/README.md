# Odhikar News Notifier 1.0.5

Standalone browser push notification plugin for Odhikar News.

This package is the notifier module separated from the former All-in-One build. It registers its own activation/deactivation hooks and initializes the OPNN notification module.

Do not activate another copy of Odhikar Pending News Notifier at the same time: both use the same OPNN class, options, database table and AJAX actions. Deactivate the old notifier before activating this replacement.

This notifier provides browser push. Android app push delivery still depends on the app/backend FCM token registration and webhook integration; this plugin alone does not prove Android push delivery. Test on staging first.