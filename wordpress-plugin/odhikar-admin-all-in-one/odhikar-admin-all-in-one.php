<?php
/**
 * Plugin Name: Odhikar Admin All-in-One
 * Description: Unified Odhikar Admin connector, user management, bulk news actions and Firebase browser notifications.
 * Version: 1.0.0
 * Author: Odhikar News
 * Requires at least: 6.0
 * Requires PHP: 7.4
 * License: GPL-2.0-or-later
 */
if (!defined('ABSPATH')) { exit; }
define('ODHIKAR_AIO_FILE', __FILE__);
require_once __DIR__ . '/includes/connector.php';
require_once __DIR__ . '/includes/notifier.php';
register_activation_hook(__FILE__, ['OPNN', 'activate']);
register_deactivation_hook(__FILE__, ['OPNN', 'deactivate']);
