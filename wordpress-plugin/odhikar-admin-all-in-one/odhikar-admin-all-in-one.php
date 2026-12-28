<?php
/**
 * Plugin Name: Odhikar Admin All-in-One
 * Description: Complete secure WordPress integration for the Odhikar Admin Android app.
 * Version: 2.1.4
 * Requires at least: 5.6
 * Requires PHP: 7.4
 * Author: Odhikar Admin
 * License: GPL-2.0-or-later
 */
if (!defined('ABSPATH')) { exit; }

final class Odhikar_Admin_All_In_One {
    const NS = 'npa/v1';

    public static function init() {
        add_action('rest_api_init', [__CLASS__, 'routes']);
        add_action('transition_post_status', [__CLASS__, 'notify_status_transition'], 10, 3);
        add_action('admin_menu', [__CLASS__, 'register_app_page_admin']);
        add_shortcode('odhikar_app_download', [__CLASS__, 'render_app_download_page']);
        add_action('admin_post_npa_save_app_apk_link', [__CLASS__, 'handle_app_apk_link_save']);
        add_action('init', [__CLASS__, 'ensure_app_download_page']);
    }


    public static function ensure_app_download_page() {
        $page = get_page_by_path('app', OBJECT, 'page');
        if (!$page) {
            wp_insert_post(['post_title' => 'Odhikar Admin App', 'post_name' => 'app', 'post_type' => 'page', 'post_status' => 'publish', 'post_content' => '[odhikar_app_download]']);
        }
    }

    public static function register_app_page_admin() {
        add_menu_page('Odhikar Admin App', 'App Download', 'manage_options', 'npa-app-download', [__CLASS__, 'render_app_download_admin'], 'dashicons-smartphone', 58);
    }

    public static function render_app_download_admin() {
        if (!current_user_can('manage_options')) return;
        $attachment_id = (int) get_option('npa_app_apk_attachment_id', 0);
        $version = (string) get_option('npa_app_apk_version', '2.5.3+13');
        $url = (string) get_option('npa_app_apk_download_url', '');
        if (!$url && $attachment_id) $url = (string) wp_get_attachment_url($attachment_id);
        if (!empty($_GET['npa_app_link_saved'])) echo '<div class="notice notice-success is-dismissible"><p>APK Download Link সংরক্ষণ করা হয়েছে। /app পেজ আপডেট হয়েছে।</p></div>';
        echo '<div class="wrap"><h1>Odhikar Admin App</h1><p>এখানে APK আপলোড করতে হবে না। Google Drive-এ APK আপলোড করে শেয়ার লিংকটি বসান।</p>';
        if ($url) echo '<p><strong>বর্তমান APK:</strong> ' . esc_html($version) . ' · <a href="' . esc_url($url) . '" target="_blank" rel="noopener">Download Link পরীক্ষা করুন</a></p>';
        else echo '<p>এখনো কোনো APK Download Link যুক্ত করা হয়নি।</p>';
        echo '<form method="post" action="' . esc_url(admin_url('admin-post.php')) . '">';
        wp_nonce_field('npa_save_app_apk_link');
        echo '<input type="hidden" name="action" value="npa_save_app_apk_link"><table class="form-table"><tr><th><label for="npa_app_version">App version</label></th><td><input id="npa_app_version" name="app_version" type="text" class="regular-text" value="' . esc_attr($version) . '" required><p class="description">উদাহরণ: 2.5.3+13</p></td></tr><tr><th><label for="npa_app_apk_url">Google Drive APK Share Link</label></th><td><input id="npa_app_apk_url" name="app_apk_url" type="url" class="large-text" value="' . esc_attr($url) . '" placeholder="https://drive.google.com/file/d/..." required><p class="description">Google Drive-এ General access → Anyone with the link → Viewer করে লিংক কপি করুন।</p></td></tr></table>';
        submit_button('Download Link Save করুন');
        echo '</form><p>Shortcode: [odhikar_app_download]</p></div>';
    }

    public static function handle_app_apk_link_save() {
        if (!current_user_can('manage_options')) wp_die('অনুমতি নেই।');
        check_admin_referer('npa_save_app_apk_link');
        $raw_url = esc_url_raw(trim((string) ($_POST['app_apk_url'] ?? '')));
        if (!$raw_url || !wp_http_validate_url($raw_url) || strtolower((string) wp_parse_url($raw_url, PHP_URL_SCHEME)) !== 'https') wp_die('সঠিক HTTPS Download/Share Link দিন।');
        $host = strtolower((string) wp_parse_url($raw_url, PHP_URL_HOST));
        if ($host === 'drive.google.com' && preg_match('~/file/d/([a-zA-Z0-9_-]+)~', $raw_url, $m)) {
            $raw_url = 'https://drive.google.com/uc?export=download&id=' . rawurlencode($m[1]);
        } elseif ($host === 'drive.google.com' && preg_match('/[?&]id=([a-zA-Z0-9_-]+)/', $raw_url, $m)) {
            $raw_url = 'https://drive.google.com/uc?export=download&id=' . rawurlencode($m[1]);
        }
        update_option('npa_app_apk_download_url', $raw_url, false);
        $version = sanitize_text_field((string) ($_POST['app_version'] ?? '2.5.3+13'));
        update_option('npa_app_apk_version', $version ?: '2.5.3+13', false);
        wp_safe_redirect(add_query_arg('npa_app_link_saved', '1', admin_url('admin.php?page=npa-app-download'))); exit;
    }

    public static function render_app_download_page() {
        $attachment_id = (int) get_option('npa_app_apk_attachment_id', 0);
        $version = (string) get_option('npa_app_apk_version', '2.5.3+13');
        $url = (string) get_option('npa_app_apk_download_url', '');
        if (!$url && $attachment_id) $url = (string) wp_get_attachment_url($attachment_id);
        ob_start(); ?>
        <style>
        .npa-app-wrap{max-width:860px;margin:36px auto;padding:0 18px;color:#163b40}
        .npa-app-card{background:linear-gradient(135deg,#0c373d,#00a9bd);border-radius:24px;padding:38px 30px;color:#fff;text-align:center;box-shadow:0 18px 48px rgba(12,55,61,.18)}
        .npa-app-mark{width:86px;height:86px;object-fit:contain;border-radius:20px;background:#fff;padding:8px;margin:0 auto 16px;display:block}
        .npa-app-card h1{color:#fff;font-size:clamp(26px,5vw,38px);margin:0 0 10px;font-weight:800}
        .npa-app-card p{color:rgba(255,255,255,.88);margin:0 auto 20px;max-width:560px}
        .npa-app-version{display:inline-block;background:rgba(255,255,255,.16);border:1px solid rgba(255,255,255,.25);border-radius:30px;padding:7px 14px;font-size:13px;margin-bottom:20px}
        .npa-app-download{display:inline-block;background:#fff;color:#0c373d!important;text-decoration:none!important;font-weight:800;padding:14px 28px;border-radius:12px;box-shadow:0 8px 22px rgba(0,0,0,.14)}
        .npa-app-help{background:#fff;border:1px solid #e5eeee;border-radius:18px;padding:24px;margin-top:20px}
        .npa-app-help h2{font-size:20px;margin:0 0 12px;color:#0c373d}.npa-app-help ol{margin:0;padding-left:22px}.npa-app-help li{margin:9px 0;line-height:1.7}
        .npa-app-note{font-size:13px;color:#647779;margin-top:14px}
        @media(max-width:600px){.npa-app-card{padding:30px 18px;border-radius:18px}.npa-app-help{padding:19px}}
        </style>
        <div class="npa-app-wrap"><section class="npa-app-card">
          <img class="npa-app-mark" src="<?php echo esc_url(get_site_icon_url(192)); ?>" alt="Odhikar Admin">
          <h1>Odhikar Admin</h1><p>Odhikar News Desk-এর জন্য সহজে সংবাদ তৈরি, সম্পাদনা এবং প্রকাশের অফিসিয়াল অ্যাপ।</p>
          <div class="npa-app-version">সর্বশেষ ভার্সন: <?php echo esc_html($version); ?></div><br>
          <?php if ($url): ?><a class="npa-app-download" href="<?php echo esc_url($url); ?>" download>↓ APK Download করুন</a>
          <?php else: ?><span class="npa-app-version">নতুন APK শিগগিরই যুক্ত করা হবে</span><?php endif; ?>
        </section><section class="npa-app-help"><h2>কীভাবে Install করবেন?</h2><ol>
          <li>উপরের APK Download বাটনে চাপ দিন।</li><li>ডাউনলোড শেষ হলে APK ফাইলটি Open করুন।</li>
          <li>ফোনে অনুমতি চাইলে এই ফাইল/ব্রাউজারের জন্য Install unknown apps অনুমতি দিন।</li>
          <li>Install চাপ দিয়ে অ্যাপ চালু করুন এবং আপনার Odhikar WordPress account দিয়ে Login করুন।</li>
        </ol><p class="npa-app-note">আগের Odhikar Admin অ্যাপ আপডেট করতে একই ফোনে নতুন APK Install করুন। Signature বা package mismatch হলে ইনস্টল নাও হতে পারে।</p></section></div>
        <?php return ob_get_clean();
    }

    public static function routes() {
        register_rest_route(self::NS, '/session', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'create_session'],
            'permission_callback' => '__return_true'
        ]);
        register_rest_route(self::NS, '/notification-config', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'save_notification_config'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/profile', [
            'methods' => 'GET',
            'callback' => [__CLASS__, 'get_profile'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/profile', [
            'methods' => 'PUT',
            'callback' => [__CLASS__, 'update_profile'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/profile/avatar', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'upload_profile_avatar'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/site', [
            'methods' => 'GET',
            'callback' => [__CLASS__, 'site_info'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/categories', [
            'methods' => 'GET',
            'callback' => [__CLASS__, 'categories'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/media', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'upload_media'],
            'permission_callback' => [__CLASS__, 'can_upload']
        ]);
        register_rest_route(self::NS, '/posts', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'create_post'],
            'permission_callback' => [__CLASS__, 'can_publish']
        ]);
        register_rest_route(self::NS, '/posts', [
            'methods' => 'GET',
            'callback' => [__CLASS__, 'list_posts'],
            'permission_callback' => [__CLASS__, 'can_access']
        ]);
        register_rest_route(self::NS, '/posts/(?P<id>\\d+)', [
            'methods' => 'PATCH',
            'callback' => [__CLASS__, 'update_post'],
            'permission_callback' => [__CLASS__, 'can_manage_post']
        ]);
        register_rest_route(self::NS, '/posts/(?P<id>\\d+)/publish', [
            'methods' => 'POST',
            'callback' => [__CLASS__, 'publish_post'],
            'permission_callback' => [__CLASS__, 'can_publish_post']
        ]);
        register_rest_route(self::NS, '/posts/(?P<id>\\d+)', [
            'methods' => 'DELETE',
            'callback' => [__CLASS__, 'delete_post'],
            'permission_callback' => [__CLASS__, 'can_delete']
        ]);
        register_rest_route(self::NS, '/users', [
            ['methods' => 'GET', 'callback' => [__CLASS__, 'list_users'], 'permission_callback' => [__CLASS__, 'can_manage_users']],
            ['methods' => 'POST', 'callback' => [__CLASS__, 'create_user'], 'permission_callback' => [__CLASS__, 'can_manage_users']]
        ]);
        register_rest_route(self::NS, '/users/(?P<id>\\d+)', [
            ['methods' => 'PATCH', 'callback' => [__CLASS__, 'update_user'], 'permission_callback' => [__CLASS__, 'can_manage_users']],
            ['methods' => 'DELETE', 'callback' => [__CLASS__, 'delete_user'], 'permission_callback' => [__CLASS__, 'can_manage_users']]
        ]);
    }

    public static function save_notification_config($request) {
        $user = self::app_user();
        if (!$user || !user_can($user, 'edit_posts')) return new WP_Error('npa_forbidden', 'Not allowed.', ['status' => 403]);
        $secret = sanitize_text_field((string) $request->get_param('secret'));
        if (!preg_match('/^[a-f0-9]{64}$/', $secret)) return new WP_Error('npa_invalid_secret', 'Invalid notification secret.', ['status' => 400]);
        update_option('npa_notification_secret', $secret, false);
        return rest_ensure_response(['configured' => true]);
    }

    public static function notify_status_transition($new_status, $old_status, $post) {
        if (!$post || $post->post_type !== 'post' || $new_status === $old_status) return;
        if (!in_array($new_status, ['pending', 'publish'], true)) return;
        if ($new_status === 'publish' && $old_status !== 'pending') return;
        $secret = (string) get_option('npa_notification_secret', '');
        if (!preg_match('/^[a-f0-9]{64}$/', $secret)) return;
        $event_id = hash('sha256', home_url('/') . '|' . $post->ID . '|' . $new_status . '|' . $post->post_modified_gmt);
        $payload = [
            'secret' => $secret,
            'site_url' => home_url('/'),
            'event_id' => $event_id,
            'post_id' => (int) $post->ID,
            'author_id' => (int) $post->post_author,
            'title' => get_the_title($post),
            'status' => $new_status,
            'old_status' => $old_status,
            'url' => get_permalink($post)
        ];
        wp_remote_post('https://news-post-automate-api.onrender.com/api/wordpress/events', [
            'timeout' => 8,
            'blocking' => true,
            'headers' => ['Content-Type' => 'application/json'],
            'body' => wp_json_encode($payload)
        ]);
    }

    // App sessions avoid WordPress browser-cookie/REST-nonce failures on mobile clients.
    private static function app_user() {
        $header = isset($_SERVER['HTTP_AUTHORIZATION']) ? sanitize_text_field(wp_unslash($_SERVER['HTTP_AUTHORIZATION'])) : '';
        if (!$header && function_exists('getallheaders')) {
            $all = getallheaders();
            $header = $all['Authorization'] ?? $all['authorization'] ?? '';
        }
        if (!preg_match('/^Bearer\\s+([a-f0-9]{64})$/i', trim($header), $m)) return false;
        $uid = get_transient('npa_session_' . hash('sha256', strtolower($m[1])));
        if (!$uid) return false;
        $user = get_user_by('id', (int) $uid);
        if (!$user || !user_can($user, 'read')) return false;
        wp_set_current_user($user->ID);
        return $user;
    }

    public static function create_session($request) {
        $ip = isset($_SERVER['REMOTE_ADDR']) ? sanitize_text_field(wp_unslash($_SERVER['REMOTE_ADDR'])) : 'unknown';
        $login = sanitize_text_field((string) $request->get_param('username'));
        $attempt_key = 'npa_login_' . hash('sha256', $ip . '|' . strtolower($login));
        $attempts = (int) get_transient($attempt_key);
        if ($attempts >= 8) {
            return new WP_Error('npa_rate_limited', 'Too many login attempts. Please wait 15 minutes.', ['status' => 429]);
        }
        $password = (string) $request->get_param('password');
        if ($login === '' || $password === '') {
            return new WP_Error('npa_missing_credentials', 'Admin username/email and password are required.', ['status' => 400]);
        }
        // Accept either the WordPress username or the account email address.
        if (is_email($login)) {
            $by_email = get_user_by('email', $login);
            if ($by_email) $login = $by_email->user_login;
        }
        $user = wp_authenticate($login, $password);
        if (is_wp_error($user)) {
            set_transient($attempt_key, $attempts + 1, 15 * MINUTE_IN_SECONDS);
            return new WP_Error('npa_login_failed', 'WordPress login failed. Check the username/email and password.', ['status' => 401]);
        }
        delete_transient($attempt_key);
        if (!user_can($user, 'edit_posts') && !user_can($user, 'manage_options')) {
            return new WP_Error('npa_forbidden', 'This account cannot access the News Post Automate connector.', ['status' => 403]);
        }
        $token = bin2hex(random_bytes(32));
        set_transient('npa_session_' . hash('sha256', $token), (int) $user->ID, 10 * MINUTE_IN_SECONDS);
        return rest_ensure_response([
            'token' => $token,
            'expires_in' => 600,
            'name' => get_bloginfo('name'),
            'url' => home_url('/'),
            'user' => [
                'id' => (int) $user->ID,
                'name' => $user->display_name,
                'username' => $user->user_login,
                'roles' => array_values((array) $user->roles),
                'can_publish' => user_can($user, 'publish_posts'),
                'can_upload' => user_can($user, 'upload_files'),
                'can_delete' => (user_can($user, 'delete_posts') || user_can($user, 'manage_options')),
                'can_edit_posts' => user_can($user, 'edit_posts')
            ]
        ]);
    }

    public static function can_access() {
        $user = self::app_user();
        return $user && (user_can($user, 'edit_posts') || user_can($user, 'manage_options'));
    }
    public static function can_upload() {
        $user = self::app_user();
        return $user && user_can($user, 'upload_files');
    }
    public static function can_publish() {
        $user = self::app_user();
        return $user && user_can($user, 'edit_posts');
    }
    public static function can_manage_post($request) {
        $user = self::app_user();
        $post = get_post((int) $request['id']);
        return $user && $post && user_can($user, 'edit_post', $post->ID);
    }
    public static function can_publish_post($request) {
        $user = self::app_user();
        $post = get_post((int) $request['id']);
        return $user && $post && user_can($user, 'edit_post', $post->ID) && user_can($user, 'publish_posts');
    }
    public static function can_delete($request) {
        $user = self::app_user();
        $post = get_post((int) $request['id']);
        return $user && $post && user_can($user, 'delete_post', $post->ID);
    }

    public static function site_info() {
        $logo_id = (int) get_theme_mod('custom_logo');
        $logo = $logo_id ? wp_get_attachment_image_url($logo_id, 'full') : get_site_icon_url();
        $user = self::app_user();
        if (!$user) return new WP_Error('npa_unauthorized', 'Connector session expired. Please reconnect.', ['status' => 401]);
        return rest_ensure_response([
            'name' => get_bloginfo('name'),
            'url' => home_url('/'),
            'description' => get_bloginfo('description'),
            'logo' => $logo ?: null,
            'user' => [
                'id' => get_current_user_id(),
                'name' => $user->display_name,
                'username' => $user->user_login,
                'roles' => array_values($user->roles),
                'can_publish' => current_user_can('publish_posts'),
                'can_edit_posts' => current_user_can('edit_posts'),
                'can_upload' => current_user_can('upload_files'),
                'can_delete' => (current_user_can('delete_posts') || current_user_can('manage_options') || is_super_admin())
            ],
            'plugin_version' => '2.1.3'
        ]);
    }

    public static function get_profile() {
        $user = self::app_user();
        if (!$user) return new WP_Error('npa_unauthorized', 'Connector session expired.', ['status' => 401]);
        // Odhikar Profile Avatar plugin stores the custom image under this key.
        $avatar_id = (int) get_user_meta($user->ID, 'odhikar_custom_avatar_id', true);
        if (!$avatar_id) $avatar_id = (int) get_user_meta($user->ID, 'npa_profile_avatar_id', true);
        $avatar = $avatar_id ? wp_get_attachment_image_url($avatar_id, 'thumbnail') : get_avatar_url($user->ID, ['size' => 256]);
        $first_name = (string) get_user_meta($user->ID, 'first_name', true);
        $last_name = (string) get_user_meta($user->ID, 'last_name', true);
        if ($first_name === '') $first_name = (string) $user->first_name;
        if ($last_name === '') $last_name = (string) $user->last_name;
        return rest_ensure_response([
            'id' => (int) $user->ID,
            'first_name' => $first_name,
            'last_name' => $last_name,
            'display_name' => (string) $user->display_name,
            'display_name_options' => array_values(array_unique(array_filter([
                trim($user->first_name . ' ' . $user->last_name),
                $user->user_nicename,
                $user->user_login,
                $user->display_name
            ]))),
            'avatar_url' => $avatar ?: '',
            'email' => (string) $user->user_email,
            'username' => (string) $user->user_login,
            'roles' => array_values((array) $user->roles)
        ]);
    }

    public static function upload_profile_avatar($request) {
        $user = self::app_user();
        if (!$user || !user_can($user, 'edit_posts')) {
            return new WP_Error('npa_avatar_forbidden', 'প্রোফাইল ছবি পরিবর্তনের অনুমতি নেই।', ['status' => 403]);
        }
        if (empty($_FILES['image']) || empty($_FILES['image']['tmp_name'])) {
            return new WP_Error('npa_missing_avatar', 'প্রোফাইল ছবি নির্বাচন করুন।', ['status' => 400]);
        }
        $file = $_FILES['image'];
        if ((int) $file['size'] > 8 * 1024 * 1024) {
            return new WP_Error('npa_avatar_too_large', 'ছবির সাইজ ৮ MB-এর বেশি হতে পারবে না।', ['status' => 400]);
        }
        require_once ABSPATH . 'wp-admin/includes/file.php';
        require_once ABSPATH . 'wp-admin/includes/image.php';
        $checked = wp_check_filetype_and_ext($file['tmp_name'], $file['name']);
        $allowed = ['image/jpeg', 'image/png', 'image/webp'];
        if (empty($checked['type']) || !in_array($checked['type'], $allowed, true)) {
            return new WP_Error('npa_invalid_avatar', 'JPG, PNG অথবা WEBP ছবি ব্যবহার করুন।', ['status' => 400]);
        }
        $uploaded = wp_handle_upload($file, ['test_form' => false, 'mimes' => ['jpg|jpeg' => 'image/jpeg', 'png' => 'image/png', 'webp' => 'image/webp']]);
        if (!empty($uploaded['error'])) {
            return new WP_Error('npa_avatar_upload_failed', $uploaded['error'], ['status' => 500]);
        }
        $attachment = [
            'post_mime_type' => $uploaded['type'],
            'post_title' => sanitize_file_name(pathinfo($file['name'], PATHINFO_FILENAME)),
            'post_content' => '',
            'post_status' => 'inherit',
            'post_author' => $user->ID
        ];
        $attachment_id = wp_insert_attachment($attachment, $uploaded['file']);
        if (is_wp_error($attachment_id) || !$attachment_id) {
            return new WP_Error('npa_avatar_attach_failed', 'ছবিটি Media Library-তে সংরক্ষণ করা যায়নি।', ['status' => 500]);
        }
        $metadata = wp_generate_attachment_metadata($attachment_id, $uploaded['file']);
        if (is_array($metadata)) wp_update_attachment_metadata($attachment_id, $metadata);
        update_user_meta($user->ID, 'odhikar_custom_avatar_id', (int) $attachment_id);
        update_user_meta($user->ID, 'npa_profile_avatar_id', (int) $attachment_id);
        $url = wp_get_attachment_image_url($attachment_id, 'thumbnail');
        return rest_ensure_response(['avatar_id' => (int) $attachment_id, 'url' => $url ?: $uploaded['url']]);
    }

    public static function update_profile($request) {
        $user = self::app_user();
        if (!$user) return new WP_Error('npa_unauthorized', 'Connector session expired.', ['status' => 401]);
        $first = sanitize_text_field((string) $request->get_param('first_name'));
        $last = sanitize_text_field((string) $request->get_param('last_name'));
        $display = sanitize_text_field((string) $request->get_param('display_name'));
        $password = (string) $request->get_param('new_password');
        $avatar_id = absint($request->get_param('avatar_id'));
        if ($password !== '' && strlen($password) < 8) return new WP_Error('npa_weak_password', 'নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে।', ['status' => 400]);
        $allowed = array_unique(array_filter([trim($first . ' ' . $last), $user->user_nicename, $user->user_login, $user->display_name]));
        if ($display === '' || !in_array($display, $allowed, true)) {
            return new WP_Error('npa_invalid_display_name', 'Display name তালিকা থেকে নির্বাচন করুন।', ['status' => 400]);
        }
        $result = wp_update_user(['ID' => $user->ID, 'first_name' => $first, 'last_name' => $last, 'display_name' => $display]);
        if (is_wp_error($result)) return $result;
        if ($avatar_id) {
            if (get_post_type($avatar_id) !== 'attachment' || !wp_attachment_is_image($avatar_id)) {
                return new WP_Error('npa_invalid_avatar', 'নির্বাচিত প্রোফাইল ছবিটি বৈধ নয়।', ['status' => 400]);
            }
            // The app session is authenticated as this exact user; allow updating their own avatar.
            // Keep the Odhikar Profile Avatar plugin and app in sync.
            update_user_meta($user->ID, 'odhikar_custom_avatar_id', $avatar_id);
            update_user_meta($user->ID, 'npa_profile_avatar_id', $avatar_id);
        }
        if ($password !== '') wp_set_password($password, $user->ID);
        return self::get_profile();
    }

    public static function categories() {
        $terms = get_categories(['hide_empty' => false]);
        $items = [];
        foreach ($terms as $term) {
            $items[] = ['id' => (int) $term->term_id, 'name' => $term->name, 'slug' => $term->slug];
        }
        return rest_ensure_response($items);
    }

    public static function upload_media($request) {
        if (empty($_FILES['image']) || !isset($_FILES['image']['tmp_name'])) {
            return new WP_Error('npa_missing_image', 'A news image is required.', ['status' => 400]);
        }
        $file = $_FILES['image'];
        $allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
        $type = wp_check_filetype_and_ext($file['tmp_name'], $file['name']);
        if (empty($type['type']) || !in_array($type['type'], $allowed, true)) {
            return new WP_Error('npa_invalid_image', 'Only JPG, PNG, WEBP and GIF images are allowed.', ['status' => 400]);
        }
        if ((int) $file['size'] > 8 * 1024 * 1024) {
            return new WP_Error('npa_image_too_large', 'Image must be 8 MB or smaller.', ['status' => 400]);
        }
        require_once ABSPATH . 'wp-admin/includes/file.php';
        require_once ABSPATH . 'wp-admin/includes/image.php';
        require_once ABSPATH . 'wp-admin/includes/media.php';
        $id = media_handle_upload('image', 0);
        if (is_wp_error($id)) { return $id; }
        $caption = sanitize_text_field((string) $request->get_param('caption'));
        if ($caption !== '') {
            wp_update_post(['ID' => $id, 'post_excerpt' => $caption]);
        }
        return rest_ensure_response(['id' => (int) $id, 'url' => wp_get_attachment_url($id), 'caption' => $caption]);
    }

    public static function list_posts() {
        $query = new WP_Query([
            'post_type' => 'post',
            'post_status' => ['publish', 'pending', 'draft', 'future', 'private'],
            'author' => current_user_can('edit_others_posts') ? '' : get_current_user_id(),
            'posts_per_page' => 100,
            'orderby' => 'date',
            'order' => 'DESC'
        ]);
        $items = [];
        foreach ($query->posts as $post) {
            $cats = get_the_category($post->ID);
            $thumb = get_post_thumbnail_id($post->ID);
            $author = get_userdata((int) $post->post_author);
            $author_first = $author ? (string) get_user_meta($author->ID, 'first_name', true) : '';
            $author_last = $author ? (string) get_user_meta($author->ID, 'last_name', true) : '';
            if ($author_first === '' && $author) $author_first = (string) $author->first_name;
            if ($author_last === '' && $author) $author_last = (string) $author->last_name;
            $items[] = [
                'id' => (int) $post->ID,
                'author_id' => (int) $post->post_author,
                'author_first_name' => $author_first,
                'author_last_name' => $author_last,
                'author_display_name' => $author ? (string) $author->display_name : '',
                'title' => get_the_title($post->ID),
                'content' => $post->post_content,
                'status' => get_post_status($post->ID),
                'url' => get_permalink($post->ID),
                'date' => get_post_time('c', true, $post->ID),
                'category_id' => !empty($cats) ? (int) $cats[0]->term_id : 0,
                'category_name' => !empty($cats) ? $cats[0]->name : '',
                'featured_media' => (int) $thumb,
                'image_url' => $thumb ? (string) (wp_get_attachment_image_url($thumb, 'large') ?: wp_get_attachment_url($thumb)) : '',
                'image_full_url' => $thumb ? (string) (wp_get_attachment_image_url($thumb, 'full') ?: wp_get_attachment_url($thumb)) : '',
                'image_caption' => $thumb ? (string) get_post_field('post_excerpt', $thumb) : '',
                'can_edit' => current_user_can('edit_post', $post->ID),
                'can_delete' => current_user_can('delete_post', $post->ID)
            ];
        }
        $counts = wp_count_posts('post');
        return rest_ensure_response(['posts' => $items, 'counts' => [
            'all' => (int) $counts->publish + (int) $counts->pending + (int) $counts->draft + (int) $counts->future + (int) $counts->private,
            'publish' => (int) $counts->publish,
            'pending' => (int) $counts->pending,
            'draft' => (int) $counts->draft
        ]]);
    }

    public static function update_post($request) {
        $id = (int) $request['id'];
        $post = get_post($id);
        if (!$post || $post->post_type !== 'post') {
            return new WP_Error('npa_post_not_found', 'News not found.', ['status' => 404]);
        }
        $title = sanitize_text_field((string) $request->get_param('title'));
        $content = wpautop(wp_kses_post((string) $request->get_param('content')));
        if ($title === '' || trim(wp_strip_all_tags($content)) === '') {
            return new WP_Error('npa_missing_fields', 'Title and content are required.', ['status' => 400]);
        }
        $result = wp_update_post([
            'ID' => $id,
            'post_title' => $title,
            'post_content' => $content
        ], true);
        if (is_wp_error($result)) return $result;
        $category_id = absint($request->get_param('category_id'));
        if ($category_id && term_exists($category_id, 'category')) {
            wp_set_post_categories($id, [$category_id], false);
        }
        $image_id = absint($request->get_param('featured_media'));
        if ($image_id && get_post_type($image_id) === 'attachment') {
            set_post_thumbnail($id, $image_id);
        }
        return rest_ensure_response([
            'id' => $id,
            'author_id' => (int) get_post_field('post_author', $id),
            'title' => get_the_title($id),
            'status' => get_post_status($id),
            'url' => get_permalink($id)
        ]);
    }

    public static function publish_post($request) {
        $id = (int) $request['id'];
        $post = get_post($id);
        if (!$post || $post->post_type !== 'post') {
            return new WP_Error('npa_post_not_found', 'News not found.', ['status' => 404]);
        }
        $result = wp_update_post(['ID' => $id, 'post_status' => 'publish'], true);
        if (is_wp_error($result)) return $result;
        return rest_ensure_response([
            'id' => $id,
            'author_id' => (int) get_post_field('post_author', $id),
            'title' => get_the_title($id),
            'status' => get_post_status($id),
            'url' => get_permalink($id)
        ]);
    }

    public static function create_post($request) {
        $title = sanitize_text_field($request->get_param('title'));
        $subtitle = sanitize_text_field((string) $request->get_param('subtitle'));
        $content = wpautop(wp_kses_post($request->get_param('content')));
        if (!$title || !$content) {
            return new WP_Error('npa_missing_fields', 'Title and content are required.', ['status' => 400]);
        }
        $request_key = sanitize_text_field($request->get_header('x-npa-request-id'));
        if ($request_key) {
            $existing = get_posts([
                'post_type' => 'post', 'post_status' => 'any', 'numberposts' => 1,
                'meta_key' => '_npa_request_id', 'meta_value' => $request_key,
                'fields' => 'ids'
            ]);
            if ($existing) {
                $id = (int) $existing[0];
                return rest_ensure_response(['id' => $id, 'status' => get_post_status($id), 'url' => get_permalink($id), 'title' => get_the_title($id), 'duplicate' => true]);
            }
        }
        $category_id = absint($request->get_param('category_id'));
        $status = current_user_can('publish_posts') ? 'publish' : 'pending';
        $postarr = [
            'post_title' => $title,
            'post_content' => $content,
            'post_status' => $status,
            'post_type' => 'post',
            'post_author' => get_current_user_id()
        ];
        if ($category_id) {
            $term = get_term($category_id, 'category');
            if ($term && !is_wp_error($term)) { $postarr['post_category'] = [$category_id]; }
        }
        $post_id = wp_insert_post($postarr, true);
        if (is_wp_error($post_id)) { return $post_id; }
        if ($subtitle !== '') {
            // SmartMag / Bunyad stores the Post Options subtitle with this meta key.
            update_post_meta($post_id, '_bunyad_sub_title', $subtitle);
        }
        if ($request_key) { update_post_meta($post_id, '_npa_request_id', $request_key); }
        $image_id = absint($request->get_param('featured_media'));
        if ($image_id && get_post_type($image_id) === 'attachment') {
            set_post_thumbnail($post_id, $image_id);
        }
        return rest_ensure_response([
            'id' => (int) $post_id,
            'author_id' => (int) get_post_field('post_author', $post_id),
            'status' => get_post_status($post_id),
            'url' => get_permalink($post_id),
            'title' => get_the_title($post_id)
        ]);
    }

    public static function delete_post($request) {
        $id = (int) $request['id'];
        $deleted = wp_trash_post($id);
        if (!$deleted) { return new WP_Error('npa_delete_failed', 'Could not move post to trash.', ['status' => 500]); }
        return rest_ensure_response(['id' => $id, 'status' => 'deleted']);
    }

    public static function can_manage_users() {
        $user = self::app_user();
        // WordPress administrators and multisite super admins must be allowed
        // even when a site's custom role map omits one of the granular user caps.
        return $user && (
            user_can($user, 'manage_options') ||
            is_super_admin($user->ID) ||
            (
                user_can($user, 'list_users') &&
                user_can($user, 'create_users') &&
                user_can($user, 'edit_users')
            )
        );
    }

    private static function allowed_role($role) {
        $allowed = ['subscriber', 'contributor', 'editor', 'administrator'];
        return in_array($role, $allowed, true) && wp_roles()->is_role($role);
    }

    public static function list_users() {
        $users = get_users(['number' => 200, 'orderby' => 'display_name', 'order' => 'ASC']);
        $items = [];
        foreach ($users as $u) {
            $items[] = [
                'id' => (int) $u->ID, 'username' => $u->user_login,
                'first_name' => $u->first_name, 'last_name' => $u->last_name,
                'display_name' => $u->display_name, 'email' => $u->user_email,
                'website' => $u->user_url, 'roles' => array_values((array) $u->roles),
                'avatar_url' => get_avatar_url($u->ID, ['size' => 96])
            ];
        }
        return rest_ensure_response(['users' => $items]);
    }

    public static function create_user($request) {
        if (!current_user_can('promote_users')) return new WP_Error('npa_user_forbidden', 'ব্যবহারকারী তৈরি করার অনুমতি নেই।', ['status' => 403]);
        $username = sanitize_user((string) $request->get_param('username'), true);
        $email = sanitize_email((string) $request->get_param('email'));
        $password = (string) $request->get_param('password');
        $role = sanitize_key((string) $request->get_param('role'));
        if ($username === '' || !is_email($email) || strlen($password) < 8 || !self::allowed_role($role)) {
            return new WP_Error('npa_user_invalid', 'Username, সঠিক Email, কমপক্ষে ৮ অক্ষরের Password এবং বৈধ Role দিন।', ['status' => 400]);
        }
        if ($role === 'administrator' && !is_super_admin() && !current_user_can('promote_users')) {
            return new WP_Error('npa_user_role_forbidden', 'Administrator Role দেওয়ার অনুমতি নেই।', ['status' => 403]);
        }
        $id = wp_insert_user([
            'user_login' => $username, 'user_email' => $email, 'user_pass' => $password,
            'first_name' => sanitize_text_field((string) $request->get_param('first_name')),
            'last_name' => sanitize_text_field((string) $request->get_param('last_name')),
            'user_url' => esc_url_raw((string) $request->get_param('website')), 'role' => $role
        ]);
        if (is_wp_error($id)) return $id;
        return new WP_REST_Response(['user' => ['id' => (int) $id, 'username' => $username]], 201);
    }

    public static function update_user($request) {
        $id = absint($request['id']);
        $target = get_user_by('id', $id);
        if (!$target) return new WP_Error('npa_user_not_found', 'ব্যবহারকারী পাওয়া যায়নি।', ['status' => 404]);
        $payload = ['ID' => $id];
        foreach (['email' => 'user_email', 'first_name' => 'first_name', 'last_name' => 'last_name', 'website' => 'user_url'] as $key => $field) {
            if ($request->has_param($key)) $payload[$field] = $key === 'email' ? sanitize_email((string) $request->get_param($key)) : ($key === 'website' ? esc_url_raw((string) $request->get_param($key)) : sanitize_text_field((string) $request->get_param($key)));
        }
        if (!empty($payload['user_email']) && !is_email($payload['user_email'])) return new WP_Error('npa_user_email', 'সঠিক Email দিন।', ['status' => 400]);
        $result = wp_update_user($payload);
        if (is_wp_error($result)) return $result;
        $password = (string) $request->get_param('password');
        if ($password !== '') {
            if (strlen($password) < 8) return new WP_Error('npa_user_password', 'Password কমপক্ষে ৮ অক্ষরের হতে হবে।', ['status' => 400]);
            wp_set_password($password, $id);
        }
        $role = sanitize_key((string) $request->get_param('role'));
        if ($role !== '') {
            if (!self::allowed_role($role) || !current_user_can('promote_users')) return new WP_Error('npa_user_role', 'এই Role পরিবর্তনের অনুমতি নেই।', ['status' => 403]);
            $target->set_role($role);
        }
        return rest_ensure_response(['updated' => true, 'id' => $id]);
    }

    public static function delete_user($request) {
        $id = absint($request['id']);
        if ($id === get_current_user_id()) return new WP_Error('npa_user_self_delete', 'নিজের অ্যাকাউন্ট Delete করা যাবে না।', ['status' => 400]);
        if (!current_user_can('delete_users') || !current_user_can('promote_users')) return new WP_Error('npa_user_delete_forbidden', 'ব্যবহারকারী Delete করার অনুমতি নেই।', ['status' => 403]);
        if (!get_user_by('id', $id)) return new WP_Error('npa_user_not_found', 'ব্যবহারকারী পাওয়া যায়নি।', ['status' => 404]);
        require_once ABSPATH . 'wp-admin/includes/user.php';
        if (!wp_delete_user($id, get_current_user_id())) return new WP_Error('npa_user_delete_failed', 'ব্যবহারকারী Delete করা যায়নি।', ['status' => 500]);
        return rest_ensure_response(['deleted' => true]);
    }

}
Odhikar_Admin_All_In_One::init();
