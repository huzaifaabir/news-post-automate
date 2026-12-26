<?php
/**
 * Plugin Name: Odhikar News Notifier
 * Description: Browser push notifications for pending and published Odhikar News posts.
 * Version: 1.0.5
 * Author: Odhikar News
 * Requires at least: 5.8
 * Requires PHP: 7.4
 * License: GPL-2.0-or-later
 */
if (!defined('ABSPATH')) { exit; }
require_once __DIR__ . '/includes/notifier.php';
register_activation_hook(__FILE__, ['OPNN', 'activate']);
register_deactivation_hook(__FILE__, ['OPNN', 'deactivate']);
