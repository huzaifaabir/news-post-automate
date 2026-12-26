<?php
/**
 * Plugin Name: Odhikar Admin All-in-One
 * Description: Unified Odhikar Admin Android connector, user management, bulk news actions and browser push notifications.
 * Version: 1.0.0
 * Author: Odhikar News
 * Requires at least: 6.0
 * Requires PHP: 7.4
 */
if (!defined('ABSPATH')) exit;

final class Odhikar_Admin_Connector_150 {
    const NS = 'npa/v1';
    const VERSION = '1.5.2';
    public function __construct() { add_action('rest_api_init', [$this, 'routes']); }
    private function secret() { return wp_salt('auth'); }
    private function token($uid) {
        $payload = rtrim(strtr(base64_encode(wp_json_encode(['uid'=>(int)$uid,'exp'=>time()+8*HOUR_IN_SECONDS,'v'=>1])), '+/', '-_'), '=');
        return $payload.'.'.hash_hmac('sha256', $payload, $this->secret());
    }
    private function user_from_request($request) {
        $h = $request->get_header('authorization');
        if (!$h && isset($_SERVER['HTTP_AUTHORIZATION'])) $h = $_SERVER['HTTP_AUTHORIZATION'];
        if (!preg_match('/Bearer\s+(.+)/i', (string)$h, $m)) return new WP_Error('npa_auth_required', 'Login required.', ['status'=>401]);
        $parts = explode('.', trim($m[1])); if (count($parts)!==2) return new WP_Error('npa_bad_token','Invalid session.',['status'=>401]);
        [$p,$sig]=$parts; if (!hash_equals(hash_hmac('sha256',$p,$this->secret()),$sig)) return new WP_Error('npa_bad_token','Invalid session.',['status'=>401]);
        $raw=base64_decode(strtr($p,'-_','+/')); $data=json_decode($raw,true);
        if (!$data || empty($data['uid']) || empty($data['exp']) || $data['exp']<time()) return new WP_Error('npa_expired','Session expired.',['status'=>401]);
        $u=get_user_by('id',(int)$data['uid']); if (!$u || !user_can($u,'read')) return new WP_Error('npa_user_missing','User unavailable.',['status'=>401]);
        wp_set_current_user($u->ID); return $u;
    }
    private function auth($request) { $u=$this->user_from_request($request); return is_wp_error($u)?$u:true; }
    private function reg($route,$methods,$callback,$permission=null) { register_rest_route(self::NS,$route,['methods'=>$methods,'callback'=>$callback,'permission_callback'=>$permission ?: [$this,'auth']]); }
    public function routes() {
        $this->reg('/session','POST',[$this,'session'], '__return_true');
        $this->reg('/site','GET',[$this,'site']); $this->reg('/categories','GET',[$this,'categories']);
        $this->reg('/posts','GET',[$this,'posts']); $this->reg('/posts','POST',[$this,'create_post']);
        $this->reg('/posts/(?P<id>\d+)','PATCH',[$this,'update_post']); $this->reg('/posts/(?P<id>\d+)/publish','POST',[$this,'publish_post']);
        $this->reg('/posts/(?P<id>\d+)','DELETE',[$this,'delete_post']); $this->reg('/media','POST',[$this,'media']);
        $this->reg('/profile','GET',[$this,'profile']); $this->reg('/profile','PUT',[$this,'update_profile']); $this->reg('/profile/avatar','POST',[$this,'upload_profile_avatar']);
        $this->reg('/users','GET',[$this,'users']); $this->reg('/users','POST',[$this,'create_user']);
        $this->reg('/users/(?P<id>\d+)','PATCH',[$this,'update_user']); $this->reg('/users/(?P<id>\d+)','DELETE',[$this,'delete_user']);
        $this->reg('/posts/bulk','POST',[$this,'bulk_posts']);
    }
    public function session($r) {
        $login = sanitize_text_field((string)($r['username'] ?? ''));
        if (is_email($login)) { $by_email = get_user_by('email', $login); if ($by_email) $login = $by_email->user_login; }
        $creds=['user_login'=>$login,'user_password'=>(string)($r['password'] ?? ''),'remember'=>false];
        $u=wp_signon($creds,is_ssl()); if (is_wp_error($u)) return new WP_Error('npa_login_failed','Username or password is incorrect.',['status'=>401]);
        if (!user_can($u,'edit_posts')) return new WP_Error('npa_no_access','This account cannot edit posts.',['status'=>403]);
        return ['token'=>$this->token($u->ID),'expires_in'=>8*HOUR_IN_SECONDS,'name'=>get_bloginfo('name'),'user'=>array_merge(['id'=>$u->ID,'name'=>$u->display_name,'email'=>$u->user_email],$this->caps($u))];
    }
    private function caps($u) { return ['roles'=>array_values((array)$u->roles),'can_publish'=>user_can($u,'publish_posts'),'can_upload'=>user_can($u,'upload_files'),'can_delete'=>user_can($u,'delete_posts'),'can_edit_posts'=>user_can($u,'edit_posts')]; }
    public function site($r) { $u=wp_get_current_user(); return ['name'=>get_bloginfo('name'),'user'=>array_merge(['id'=>$u->ID,'name'=>$u->display_name,'email'=>$u->user_email],$this->caps($u))]; }
    public function categories($r) { $items=get_categories(['hide_empty'=>false,'taxonomy'=>'category']); return array_map(function($c){return ['id'=>$c->term_id,'name'=>$c->name,'parent'=>$c->parent];},$items); }
    private function post_data($p) { $cat=$p->ID?wp_get_post_categories($p->ID,['fields'=>'all']):[]; $c=$cat?reset($cat):null; $img=get_the_post_thumbnail_url($p,'full'); $a=get_userdata($p->post_author); return ['id'=>$p->ID,'title'=>get_the_title($p),'status'=>$p->post_status,'url'=>get_permalink($p),'date'=>get_post_time('c',true,$p),'category_name'=>$c?$c->name:'','category_id'=>$c?$c->term_id:0,'content'=>$p->post_content,'featured_media'=>(int)get_post_thumbnail_id($p),'image_url'=>$img?:'','image_full_url'=>$img?:'','image_caption'=>get_post_meta($p->ID,'_wp_attachment_image_alt',true),'author_first_name'=>$a?$a->first_name:'','author_last_name'=>$a?$a->last_name:'','author_display_name'=>$a?$a->display_name:'','author_id'=>(int)$p->post_author,'can_edit'=>current_user_can('edit_post',$p->ID),'can_delete'=>current_user_can('delete_post',$p->ID)]; }
    public function posts($r) { $q=new WP_Query(['post_type'=>'post','post_status'=>['publish','pending','draft','future','private'],'posts_per_page'=>100,'orderby'=>'date','order'=>'DESC']); $out=[]; foreach($q->posts as $p)$out[]=$this->post_data($p); $counts=[]; foreach(['publish','pending','draft'] as $s){$x=wp_count_posts('post');$counts[$s]=(int)$x->$s;} return ['posts'=>$out,'counts'=>$counts]; }
    public function create_post($r) { if(!current_user_can('edit_posts'))return new WP_Error('npa_forbidden','Not allowed.',['status'=>403]); $d=$r->get_json_params(); $title=sanitize_text_field($d['title']??''); $content=wp_kses_post($d['content']??''); if(!$title||!$content)return new WP_Error('npa_invalid','Headline and content are required.',['status'=>400]); $status=current_user_can('publish_posts')?'publish':'pending'; $id=wp_insert_post(['post_type'=>'post','post_title'=>$title,'post_content'=>$content,'post_status'=>$status,'post_category'=>[(int)($d['category_id']??0)]],true); if(is_wp_error($id))return $id; if(!empty($d['featured_media'])&&current_user_can('upload_files'))set_post_thumbnail($id,(int)$d['featured_media']); return $this->post_data(get_post($id)); }
    public function update_post($r) { $id=(int)$r['id']; if(!current_user_can('edit_post',$id))return new WP_Error('npa_forbidden','You cannot edit this post.',['status'=>403]); $d=$r->get_json_params(); $args=['ID'=>$id]; if(isset($d['title']))$args['post_title']=sanitize_text_field($d['title']); if(isset($d['content']))$args['post_content']=wp_kses_post($d['content']); if(isset($d['category_id']))$args['post_category']=[(int)$d['category_id']]; $x=wp_update_post($args,true); if(is_wp_error($x))return $x; return $this->post_data(get_post($id)); }
    public function publish_post($r) { $id=(int)$r['id']; if(!current_user_can('publish_posts')||!current_user_can('edit_post',$id))return new WP_Error('npa_forbidden','You cannot publish this post.',['status'=>403]); $x=wp_update_post(['ID'=>$id,'post_status'=>'publish'],true); if(is_wp_error($x))return $x; $d=$this->post_data(get_post($id)); return ['id'=>$id,'title'=>$d['title'],'status'=>'publish','url'=>$d['url'],'author_id'=>$d['author_id']]; }
    public function delete_post($r) { $id=(int)$r['id']; if(!current_user_can('delete_post',$id))return new WP_Error('npa_forbidden','You cannot delete this post.',['status'=>403]); $ok=wp_trash_post($id); if(!$ok)return new WP_Error('npa_delete_failed','Could not delete post.',['status'=>500]); return ['deleted'=>true,'id'=>$id]; }
    public function media($r) { if(!current_user_can('upload_files'))return new WP_Error('npa_forbidden','Upload not allowed.',['status'=>403]); if(empty($_FILES['image']))return new WP_Error('npa_no_file','Image is required.',['status'=>400]); require_once ABSPATH.'wp-admin/includes/file.php'; require_once ABSPATH.'wp-admin/includes/media.php'; require_once ABSPATH.'wp-admin/includes/image.php'; $id=media_handle_upload('image',0); if(is_wp_error($id))return $id; if(isset($_POST['caption']))wp_update_post(['ID'=>$id,'post_excerpt'=>sanitize_text_field(wp_unslash($_POST['caption']))]); return ['id'=>$id,'url'=>wp_get_attachment_url($id),'caption'=>wp_get_attachment_caption($id)]; }
    public function profile($r) { $u=wp_get_current_user(); return ['id'=>$u->ID,'username'=>$u->user_login,'email'=>$u->user_email,'first_name'=>$u->first_name,'last_name'=>$u->last_name,'display_name'=>$u->display_name,'avatar_url'=>((int)get_user_meta($u->ID,'odhikar_custom_avatar_id',true) ? wp_get_attachment_image_url((int)get_user_meta($u->ID,'odhikar_custom_avatar_id',true),'thumbnail') : get_avatar_url($u->ID)),'avatar_id'=>(int)(get_user_meta($u->ID,'odhikar_custom_avatar_id',true) ?: get_user_meta($u->ID,'npa_profile_avatar_id',true) ?: get_user_meta($u->ID,'npa_avatar_id',true))]; }
    public function update_profile($r) { $u=wp_get_current_user(); $d=$r->get_json_params(); $args=['ID'=>$u->ID,'first_name'=>sanitize_text_field($d['first_name']??$u->first_name),'last_name'=>sanitize_text_field($d['last_name']??$u->last_name),'display_name'=>sanitize_text_field($d['display_name']??$u->display_name)]; if(!empty($d['new_password'])){if(strlen($d['new_password'])<10)return new WP_Error('npa_weak_password','Password must be at least 10 characters.',['status'=>400]);$args['user_pass']=$d['new_password'];} $x=wp_update_user($args); if(is_wp_error($x))return $x; if(!empty($d['avatar_id']))update_user_meta($u->ID,'npa_avatar_id',(int)$d['avatar_id']); return $this->profile($r); }

    public function upload_profile_avatar($r) {
        $u=wp_get_current_user();
        if (!$u || !$u->ID || !user_can($u,'edit_posts')) return new WP_Error('npa_forbidden','Profile image permission denied.',['status'=>403]);
        if (empty($_FILES['image']['tmp_name'])) return new WP_Error('npa_missing_avatar','Select a profile image.',['status'=>400]);
        $f=$_FILES['image'];
        if ((int)$f['size'] > 8*1024*1024) return new WP_Error('npa_avatar_too_large','Image must be 8 MB or smaller.',['status'=>400]);
        require_once ABSPATH.'wp-admin/includes/file.php'; require_once ABSPATH.'wp-admin/includes/image.php';
        $checked=wp_check_filetype_and_ext($f['tmp_name'],$f['name']);
        if (empty($checked['type']) || !in_array($checked['type'],['image/jpeg','image/png','image/webp'],true)) return new WP_Error('npa_invalid_avatar','Use JPG, PNG or WEBP.',['status'=>400]);
        $up=wp_handle_upload($f,['test_form'=>false,'mimes'=>['jpg|jpeg'=>'image/jpeg','png'=>'image/png','webp'=>'image/webp']]);
        if (!empty($up['error'])) return new WP_Error('npa_avatar_upload_failed',$up['error'],['status'=>500]);
        $aid=wp_insert_attachment(['post_mime_type'=>$up['type'],'post_title'=>sanitize_file_name(pathinfo($f['name'],PATHINFO_FILENAME)),'post_status'=>'inherit','post_author'=>$u->ID],$up['file']);
        if (is_wp_error($aid) || !$aid) return new WP_Error('npa_avatar_attach_failed','Could not save image.',['status'=>500]);
        $meta=wp_generate_attachment_metadata($aid,$up['file']); if (is_array($meta)) wp_update_attachment_metadata($aid,$meta);
        update_user_meta($u->ID,'odhikar_custom_avatar_id',(int)$aid); update_user_meta($u->ID,'npa_profile_avatar_id',(int)$aid); update_user_meta($u->ID,'npa_avatar_id',(int)$aid);
        return ['avatar_id'=>(int)$aid,'url'=>wp_get_attachment_image_url($aid,'thumbnail') ?: $up['url']];
    }

    private function editable_roles() { require_once ABSPATH.'wp-admin/includes/user.php'; return get_editable_roles(); }
    private function can_manage_users() { return current_user_can('list_users')&&current_user_can('create_users'); }
    private function user_row($u) { return ['id'=>$u->ID,'username'=>$u->user_login,'first_name'=>$u->first_name,'last_name'=>$u->last_name,'name'=>$u->display_name,'email'=>$u->user_email,'website'=>$u->user_url,'role'=>!empty($u->roles)?reset($u->roles):'','roles'=>$u->roles]; }
    public function users($r) { if(!$this->can_manage_users())return new WP_Error('npa_forbidden','User management permission required.',['status'=>403]); return ['users'=>array_map([$this,'user_row'],get_users(['orderby'=>'display_name','order'=>'ASC'])),'roles'=>array_keys($this->editable_roles())]; }
    public function create_user($r) { if(!$this->can_manage_users())return new WP_Error('npa_forbidden','User management permission required.',['status'=>403]); $d=$r->get_json_params(); $role=sanitize_key($d['role']??'contributor'); $editable=$this->editable_roles(); if(!isset($editable[$role]))return new WP_Error('npa_role_forbidden','You cannot assign this role.',['status'=>403]); $email=sanitize_email($d['email']??''); $username=sanitize_user($d['username']??''); if(!$email||!is_email($email)||!$username)return new WP_Error('npa_invalid_user','Valid username and email are required.',['status'=>400]); $pass=(string)($d['password']??wp_generate_password(18,true,true)); if(strlen($pass)<12)return new WP_Error('npa_weak_password','Password must be at least 12 characters.',['status'=>400]); $id=wp_insert_user(['user_login'=>$username,'user_email'=>$email,'user_pass'=>$pass,'first_name'=>sanitize_text_field($d['first_name']??''),'last_name'=>sanitize_text_field($d['last_name']??''),'display_name'=>sanitize_text_field(trim(($d['first_name']??'').' '.($d['last_name']??''))),'user_url'=>esc_url_raw($d['website']??''),'role'=>$role]); if(is_wp_error($id))return $id; return ['user'=>$this->user_row(get_userdata($id)),'generated_password'=>$pass]; }
    public function update_user($r) { if(!current_user_can('edit_users'))return new WP_Error('npa_forbidden','Edit users permission required.',['status'=>403]); $id=(int)$r['id']; $target=get_userdata($id); if(!$target)return new WP_Error('npa_not_found','User not found.',['status'=>404]); if($id===get_current_user_id()||user_can($target,'manage_options'))return new WP_Error('npa_protected_user','This account cannot be changed here.',['status'=>403]); $d=$r->get_json_params(); $args=['ID'=>$id]; foreach(['first_name','last_name','user_email','user_url'] as $k)if(isset($d[$k]))$args[$k]=$k==='user_email'?sanitize_email($d[$k]):($k==='user_url'?esc_url_raw($d[$k]):sanitize_text_field($d[$k])); if(isset($d['role'])){$role=sanitize_key($d['role']);if(!isset($this->editable_roles()[$role]))return new WP_Error('npa_role_forbidden','Role cannot be assigned.',['status'=>403]);$args['role']=$role;} if(!empty($d['password'])){if(strlen($d['password'])<12)return new WP_Error('npa_weak_password','Password too short.',['status'=>400]);$args['user_pass']=$d['password'];} $x=wp_update_user($args); if(is_wp_error($x))return $x; return ['user'=>$this->user_row(get_userdata($id))]; }
    public function delete_user($r) { if(!current_user_can('delete_users'))return new WP_Error('npa_forbidden','Delete users permission required.',['status'=>403]); $id=(int)$r['id']; if($id===get_current_user_id())return new WP_Error('npa_self_delete','You cannot delete your own account.',['status'=>403]); $u=get_userdata($id); if(!$u||user_can($u,'manage_options'))return new WP_Error('npa_protected_user','User not found or protected.',['status'=>403]); require_once ABSPATH.'wp-admin/includes/user.php'; if(!wp_delete_user($id,get_current_user_id()))return new WP_Error('npa_delete_failed','Could not delete user.',['status'=>500]); return ['deleted'=>true,'id'=>$id]; }
    public function bulk_posts($r) { $d=$r->get_json_params(); $ids=array_values(array_unique(array_filter(array_map('absint',(array)($d['ids']??[]))))); $action=sanitize_key($d['action']??''); if(!$ids||count($ids)>100||!in_array($action,['publish','delete'],true))return new WP_Error('npa_invalid_bulk','Select 1–100 posts and a valid action.',['status'=>400]); $done=[];$failed=[]; foreach($ids as $id){$p=get_post($id); if(!$p||$p->post_type!=='post'){$failed[$id]='Post not found';continue;} if($action==='publish'){if(!current_user_can('publish_posts')||!current_user_can('edit_post',$id)){$failed[$id]='Permission denied';continue;} $x=wp_update_post(['ID'=>$id,'post_status'=>'publish'],true); if(is_wp_error($x))$failed[$id]=$x->get_error_message();else $done[]=$id;}else{if(!current_user_can('delete_post',$id)){$failed[$id]='Permission denied';continue;} if(wp_trash_post($id))$done[]=$id;else $failed[$id]='Delete failed';}} return ['action'=>$action,'succeeded'=>$done,'failed'=>$failed,'success_count'=>count($done),'failure_count'=>count($failed)]; }
}
new Odhikar_Admin_Connector_150();
