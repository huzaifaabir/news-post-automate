const express=require('express'),mongoose=require('mongoose'),helmet=require('helmet'),cors=require('cors'),rateLimit=require('express-rate-limit'),{lookup}=require('node:dns/promises'),net=require('node:net'),multer=require('multer'),crypto=require('node:crypto');
const {Portal,PublishedPost,DeviceToken}=require('./models');const {encryptSecret,decryptSecret}=require('./security');
const admin=require('firebase-admin');
let firebaseReady=false,firebaseAttempted=false;
function initFirebase(){if(firebaseReady)return true;if(firebaseAttempted)return false;firebaseAttempted=true;const raw=process.env.FIREBASE_SERVICE_ACCOUNT_JSON;if(!raw)return false;try{const serviceAccount=JSON.parse(raw);if(!admin.apps.length)admin.initializeApp({credential:admin.credential.cert(serviceAccount)});firebaseReady=true;return true;}catch(e){console.error('Firebase Admin initialization failed:',e.message);return false;}}
async function notifyDevices(tokens,{title,body,url}){if(!tokens.length)return {successCount:0,failureCount:0,invalidTokens:[],error:'no_registered_admin_devices'};if(!initFirebase())return {successCount:0,failureCount:tokens.length,invalidTokens:[],error:'firebase_not_configured'};let successCount=0,failureCount=0;const invalidTokens=[];try{for(let i=0;i<tokens.length;i+=500){const batch=tokens.slice(i,i+500);const result=await admin.messaging().sendEachForMulticast({tokens:batch,notification:{title,body},data:{url:url||'',click_action:'FLUTTER_NOTIFICATION_CLICK'},android:{priority:'high',notification:{channelId:'odhikar_newsroom',sound:'default'}}});successCount+=result.successCount;failureCount+=result.failureCount;result.responses.forEach((r,index)=>{if(!r.success){const code=r.error?.code||'unknown';console.error('FCM device delivery failed:',code);if(code==='messaging/registration-token-not-registered'||code==='messaging/invalid-registration-token')invalidTokens.push(batch[index]);}});}return {successCount,failureCount,invalidTokens};}catch(e){console.error('FCM send failed:',e.message);return {successCount,failureCount,invalidTokens,error:e.message};}}
const app=express(),port=Number(process.env.PORT||10000);
app.disable('x-powered-by');app.set('trust proxy',1);app.use(helmet());app.use(cors({origin:process.env.CORS_ORIGIN?process.env.CORS_ORIGIN.split(',').map(x=>x.trim()):false}));app.use(express.json({limit:'1mb'}));
const createLimiter=rateLimit({windowMs:900000,limit:8,standardHeaders:'draft-7',legacyHeaders:false});
const postLimiter=rateLimit({windowMs:900000,limit:20,standardHeaders:'draft-7',legacyHeaders:false});
const upload=multer({storage:multer.memoryStorage(),limits:{fileSize:8*1024*1024},fileFilter:(_,f,cb)=>{const type=String(f.mimetype||'').toLowerCase();cb(null,type.startsWith('image/')||type==='application/octet-stream');}});
function config(){for(const k of ['MONGODB_URI','APP_ENCRYPTION_KEY'])if(!process.env[k])throw Error('Missing '+k);}
function installationId(req){const id=String(req.headers['x-installation-id']||'');return /^[a-f0-9]{32}$/.test(id)?id:null;}
function requireDevice(req,res,next){const id=installationId(req);if(!id)return res.status(400).json({error:'ডিভাইস পরিচয় পাওয়া যায়নি। অ্যাপটি আপডেট করে আবার চালু করুন।'});req.installationId=id;next();}
function privateIp(ip){if(net.isIPv4(ip)){const p=ip.split('.').map(Number);return p[0]===10||p[0]===127||p[0]===0||(p[0]===169&&p[1]===254)||(p[0]===172&&p[1]>=16&&p[1]<=31)||(p[0]===192&&p[1]===168)||p[0]>=224;}const s=ip.toLowerCase();return s==='::'||s==='::1'||s.startsWith('fc')||s.startsWith('fd')||s.startsWith('fe80:');}
async function publicSite(value){let u;try{u=new URL(value);}catch{throw Error('সঠিক Website URL দিন।');}if(u.protocol!=='https:'||u.username||u.password||u.hostname==='localhost'||u.hostname.endsWith('.local')||net.isIP(u.hostname))throw Error('শুধু public HTTPS ওয়েবসাইট ব্যবহার করা যাবে।');const ips=await lookup(u.hostname,{all:true});if(!ips.length||ips.some(x=>privateIp(x.address)))throw Error('ওয়েবসাইটের public address যাচাই করা যায়নি।');return u;}
async function login(portal){
 const site=new URL(portal.siteUrl);
 let path=portal.adminSlug.startsWith('/')?portal.adminSlug:'/'+portal.adminSlug;
 if(path==='/wp-admin'||path==='/wp-admin/')path='/wp-login.php';
 const loginUrl=new URL(path,site);
 if(loginUrl.origin!==site.origin)throw Error('Admin login path একই ওয়েবসাইটের হতে হবে।');
 const password=decryptSecret(portal.credential);
 // Authenticate directly through the connector's short-lived app session.
 // This avoids browser login cookies and REST nonce checks that commonly fail
 // behind WordPress security/cache plugins on Android clients.
 const sessionUrl=new URL('/wp-json/npa/v1/session',site);
 const r=await fetch(sessionUrl,{method:'POST',headers:{'content-type':'application/json','accept':'application/json','user-agent':'OdhikarNews/2.0'},body:JSON.stringify({username:portal.adminEmail,password}),signal:AbortSignal.timeout(25000)});
 const data=await r.json().catch(()=>({}));
 if(!r.ok||!data.token){
   const detail=data.message||data.code||'WordPress connector session could not be created.';
   throw Error('WordPress Connector login failed (HTTP '+r.status+'): '+String(detail).slice(0,220)+'। Odhikar Admin All-in-One 2.1.0 ইনস্টল/আপডেট করুন।');
 }
 const headers={Authorization:'Bearer '+data.token,'accept':'application/json','user-agent':'NewsPostAutomate/1.1'};
 // Identity and capabilities are returned by the authenticated session itself.
 // Avoid the separate /site permission-check route, which can fail on some WP installs.
 const user=data.user||{};const roles=Array.isArray(user.roles)?user.roles:[];
 if(!Number.isInteger(Number(user.id))||Number(user.id)<1)throw Error('Connector session did not return the authenticated user identity.');
 if(typeof user.can_publish!=='boolean'||typeof user.can_upload!=='boolean'||typeof user.can_delete!=='boolean'||typeof user.can_edit_posts!=='boolean')throw Error('Connector plugin পুরোনো। Odhikar Admin All-in-One 2.1.0 ইনস্টল/আপডেট করুন।');
 if(!user.can_edit_posts)throw Error('এই WordPress account-এ news edit করার permission নেই।');
 return {site,headers,roles,canPublish:user.can_publish===true,canUpload:user.can_upload===true,canDelete:user.can_delete===true,user,siteName:data.name||site.hostname};
}
async function khelaLogin(portal){
 const password=decryptSecret(portal.credential);
 const site=new URL(portal.siteUrl);
 const authRes=await fetch(new URL('/api/connector/session',site),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:portal.adminEmail,password}),signal:AbortSignal.timeout(20000)});
 const auth=await authRes.json().catch(()=>({}));
 if(!authRes.ok||!auth.idToken)throw Error(auth.message||'Khela.tv Firebase login যাচাই করা যায়নি।');
 const headers={Authorization:'Bearer '+auth.idToken,Accept:'application/json'};
 const meRes=await fetch(new URL('/api/admin/me',site),{headers,signal:AbortSignal.timeout(20000)});
 const user=await meRes.json().catch(()=>({}));
 if(!meRes.ok||!['superadmin','admin','correspondent'].includes(user.role))throw Error('এই Khela.tv account-এর Admin access নেই বা account নিষ্ক্রিয়।');
 const roles=[user.role],canPublish=['superadmin','admin'].includes(user.role),canDelete=['superadmin','admin'].includes(user.role);
 return {site,headers,user,roles,canPublish,canUpload:true,canDelete,siteName:'Khela.tv'};
}
async function portalLogin(portal){return portal.platform==='wordpress'?login(portal):khelaLogin(portal);}
async function verifyKhela({site,email,password}){
 const fake={siteUrl:site.origin,adminEmail:email,credential:encryptSecret(password)};
 const s=await khelaLogin(fake);
 return {name:s.siteName,canEditPosts:true,canPublishPosts:s.canPublish,canUploadFiles:true,roles:s.roles};
}

async function verify({site,slug,email,password,platform}){if(platform!=='wordpress')return verifyKhela({site,email,password});const temp={siteUrl:site.origin,adminSlug:slug,adminEmail:email,credential:encryptSecret(password)};const s=await login(temp);let name=site.hostname;try{const r=await fetch(new URL('/wp-json/',site),{signal:AbortSignal.timeout(12000)});if(r.ok){const j=await r.json();name=j.name||name;}}catch{}return{name:s.siteName||name,canEditPosts:true,canPublishPosts:s.canPublish,canUploadFiles:s.canUpload,roles:s.roles};}
async function getPortal(req,res,next){try{const p=await Portal.findOne({_id:req.params.id,installationId:req.installationId});if(!p)return res.status(404).json({error:'Automation পাওয়া যায়নি।'});if(!['wordpress','nodejs','reactjs'].includes(p.platform))return res.status(400).json({error:'Unsupported platform'});req.portal=p;next();}catch(e){next(e);}}
async function configureWordPressWebhook(portal,session){
 if(portal.platform!=='wordpress')return;
 let secret;if(!portal.notificationSecretHash||!portal.notificationSecret?.data){secret=crypto.randomBytes(32).toString('hex');portal.notificationSecretHash=crypto.createHash('sha256').update(secret).digest('hex');portal.notificationSecret=encryptSecret(secret);await portal.save();}else{secret=decryptSecret(portal.notificationSecret);}
 const r=await fetch(new URL('/wp-json/npa/v1/notification-config',session.site),{method:'POST',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify({secret}),signal:AbortSignal.timeout(12000)});
 if(!r.ok){const d=await r.json().catch(()=>({}));throw Error(d.message||'WordPress notification webhook configuration failed. Update Odhikar Admin All-in-One plugin.');}
}

app.post('/api/wordpress/events',async(req,res,next)=>{try{
 const siteUrl=new URL(String(req.body.site_url||'')).origin;
 const portals=await Portal.find({siteUrl,platform:'wordpress'}).select('notificationSecretHash');
 const supplied=String(req.body.secret||'');
 const digest=crypto.createHash('sha256').update(supplied).digest('hex');
 const digestBuffer=Buffer.from(digest,'hex');
 const authorized=portals.some(portal=>{
  const stored=String(portal.notificationSecretHash||'');
  if(!/^[a-f0-9]{64}$/.test(stored))return false;
  const storedBuffer=Buffer.from(stored,'hex');
  return storedBuffer.length===digestBuffer.length&&crypto.timingSafeEqual(digestBuffer,storedBuffer);
 });
 if(supplied.length!==64||!authorized)return res.status(401).json({error:'Unauthorized'});
 const eventId=String(req.body.event_id||'');
 if(!/^[a-f0-9]{64}$/.test(eventId))return res.status(400).json({error:'Invalid event id'});
 const status=String(req.body.status||''),authorId=Number(req.body.author_id),title=String(req.body.title||'').slice(0,180),url=String(req.body.url||'');
 if(!['pending','publish'].includes(status))return res.status(202).json({ignored:true});
 const events=mongoose.connection.collection('notificationevents');
 let first=false;try{const result=await events.updateOne({_id:eventId},{$setOnInsert:{siteUrl,postId:Number(req.body.post_id)||0,status,createdAt:new Date()}},{upsert:true});first=result.upsertedCount===1;}catch(e){if(e.code!==11000)throw e;}
 if(!first)return res.json({received:true,duplicate:true});
 let result={successCount:0,failureCount:0};
 if(status==='pending'){
  const devices=await DeviceToken.find({siteUrl,canApprove:true}).select('token');
  result=await notifyDevices(devices.map(x=>x.token),{title:'নতুন নিউজ অনুমোদনের অপেক্ষায়',body:title||'নতুন নিউজ জমা হয়েছে',url});
  if(result.invalidTokens?.length)await DeviceToken.deleteMany({token:{$in:result.invalidTokens}});
 }else if(authorId>0){
  const devices=await DeviceToken.find({siteUrl,wpUserId:authorId}).select('token');
  result=await notifyDevices(devices.map(x=>x.token),{title:'আপনার নিউজ প্রকাশিত হয়েছে',body:title||'নিউজ প্রকাশিত হয়েছে',url});
  if(result.invalidTokens?.length)await DeviceToken.deleteMany({token:{$in:result.invalidTokens}});
 }
 res.json({received:true,duplicate:false,delivered:result.successCount,failed:result.failureCount});
}catch(e){next(e);}});

app.get('/health',(_,res)=>res.json({ok:true,service:'news-post-automate-backend',database:mongoose.connection.readyState===1?'connected':'disconnected',firebase:initFirebase()?'configured':'not_configured'}));
app.post('/api/portals/:id/device-token',requireDevice,getPortal,async(req,res,next)=>{try{const token=String(req.body.token||'').trim();if(token.length<40||token.length>4096)return res.status(400).json({error:'Invalid FCM token'});const session=await portalLogin(req.portal);await configureWordPressWebhook(req.portal,session);const wpUserId=Number(session.user?.id);if(!Number.isInteger(wpUserId)||wpUserId<1)return res.status(400).json({error:'Website user identity unavailable'});await DeviceToken.findOneAndUpdate({token},{$set:{siteUrl:req.portal.siteUrl,wpUserId,installationId:req.installationId,portalId:req.portal._id,roles:session.roles||[],canApprove:session.canPublish===true,updatedAt:new Date()}},{upsert:true,new:true,setDefaultsOnInsert:true});res.json({registered:true,firebase:initFirebase()?'configured':'pending_server_setup'});}catch(e){next(e);}});
app.delete('/api/portals/:id/device-token',requireDevice,getPortal,async(req,res,next)=>{try{await DeviceToken.deleteMany({installationId:req.installationId,portalId:req.portal._id});res.json({unregistered:true});}catch(e){next(e);}});
app.post('/api/portals/:id/notification-test',requireDevice,postLimiter,getPortal,async(req,res,next)=>{try{
 const devices=await DeviceToken.find({installationId:req.installationId,portalId:req.portal._id}).select('token');
 if(!devices.length)return res.status(404).json({error:'এই ফোনের Notification token পাওয়া যায়নি। Notification চালু করে আবার চেষ্টা করুন।'});
 const result=await notifyDevices(devices.map(x=>x.token),{title:'Odhikar Admin — Firebase Test',body:'Firebase Push Notification সফলভাবে পাঠানো হয়েছে কি না পরীক্ষা করুন।',url:req.portal.siteUrl});
 if(result.invalidTokens?.length)await DeviceToken.deleteMany({token:{$in:result.invalidTokens}});
 if(result.error==='firebase_not_configured')return res.status(503).json({error:'সার্ভারে Firebase সেটআপ করা নেই।'});
 if(result.successCount===0)return res.status(502).json({error:result.error||'Firebase কোনো ডিভাইসে নোটিফিকেশন পাঠাতে পারেনি।',delivered:0,failed:result.failureCount});
 res.json({sent:true,delivered:result.successCount,failed:result.failureCount});
}catch(e){next(e);}});
app.get('/api/portals',requireDevice,async(req,res,next)=>{try{const portals=await Portal.find({installationId:req.installationId}).select('-credential -installationId -scopeVersion');res.json({portals});}catch(e){next(e);}});
app.post('/api/portals',requireDevice,createLimiter,async(req,res,next)=>{try{const siteUrl=String(req.body.siteUrl||'').trim(),adminSlug=String(req.body.adminSlug||'').trim(),platform=String(req.body.platform||'wordpress').toLowerCase(),adminEmail=String(req.body.adminEmail||'').trim(),password=String(req.body.password||'');if(!['wordpress','nodejs','reactjs'].includes(platform))return res.status(400).json({error:'Website Type নির্বাচন করুন।'});if(!adminSlug||!adminEmail||!password)return res.status(400).json({error:'সব ওয়েবসাইট লগইন তথ্য পূরণ করুন।'});const emailLower=adminEmail.toLowerCase();const site=await publicSite(siteUrl);if(platform==='wordpress'&&!['odhikar.news','www.odhikar.news'].includes(site.hostname.toLowerCase()))return res.status(400).json({error:'এই অ্যাপটি শুধু odhikar.news ওয়েবসাইটের জন্য।'});if(platform!=='wordpress'&&!/khela-tv\.onrender\.com|khelatvonline\.onrender\.com/i.test(site.hostname))return res.status(400).json({error:'Node.js/React.js Connector আপাতত Khela.tv-এর জন্য চালু। Khela.tv website URL দিন।'});const v=await verify({site,slug:adminSlug,email:adminEmail,password,platform});let p=await Portal.findOne({installationId:req.installationId,siteUrl:site.origin,adminEmailLower:emailLower,scopeVersion:2});if(p){p.adminSlug=adminSlug;p.platform=platform;p.credential=encryptSecret(password);p.siteName=v.name;p.connectionStatus='connected';p.canEditPosts=v.canEditPosts;p.canPublishPosts=v.canPublishPosts;p.canUploadFiles=v.canUploadFiles;p.roles=v.roles;p.lastCheckedAt=new Date();await p.save();}else{p=await Portal.create({installationId:req.installationId,scopeVersion:2,siteUrl:site.origin,siteName:v.name,adminSlug,platform,adminEmail,adminEmailLower:emailLower,credential:encryptSecret(password),connectionStatus:'connected',canEditPosts:v.canEditPosts,canPublishPosts:v.canPublishPosts,canUploadFiles:v.canUploadFiles,roles:v.roles,lastCheckedAt:new Date()});}res.status(201).json({portal:{id:p.id,siteUrl:p.siteUrl,siteName:p.siteName,platform:p.platform,adminEmail:p.adminEmail,connectionStatus:p.connectionStatus,canEditPosts:p.canEditPosts,canPublishPosts:p.canPublishPosts,canUploadFiles:p.canUploadFiles,roles:p.roles}});}catch(e){if(e.code===11000)return res.status(409).json({error:'এই ওয়েবসাইটে এই Admin Email দিয়ে Automation আগেই তৈরি করা হয়েছে।'});if(e.name==='AbortError'||e.name==='TimeoutError')return res.status(504).json({error:'ওয়েবসাইট থেকে সময়মতো উত্তর পাওয়া যায়নি।'});if(/সঠিক|শুধু|Admin|WordPress|ওয়েবসাইট|এই অ্যাকাউন্ট|security|REST/.test(e.message))return res.status(400).json({error:e.message});next(e);}});
app.delete('/api/portals/:id',requireDevice,async(req,res,next)=>{try{const portal=await Portal.findOneAndDelete({_id:req.params.id,installationId:req.installationId});if(!portal)return res.status(404).json({error:'Automation পাওয়া যায়নি।'});await PublishedPost.deleteMany({installationId:req.installationId,portalId:portal._id});res.json({deleted:true,message:'Automation এবং অ্যাপের সংরক্ষিত history মুছে ফেলা হয়েছে। ওয়েবসাইটে আগে প্রকাশিত নিউজ অক্ষত আছে।'});}catch(e){next(e);}});
app.post('/api/portals/:id/profile/avatar',requireDevice,getPortal,upload.single('image'),async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'Profile picture upload is only available for WordPress.'});
 if(!req.file)return res.status(400).json({error:'Profile image is required.'});
 const session=await portalLogin(req.portal);
 if(!session.canUpload)return res.status(403).json({error:'এই WordPress account-এ upload_files permission নেই।'});
 // Use the connector's established Media Library route, then attach the returned ID to the current user's profile.
 const fd=new FormData();fd.append('image',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'profile.jpg');fd.append('caption','Profile picture');
 const r=await fetch(new URL('/wp-json/npa/v1/media',session.site),{method:'POST',headers:session.headers,body:fd,signal:AbortSignal.timeout(40000)});
 const media=await r.json().catch(()=>({}));
 if(!r.ok||!media.id)throw Error(media.message||'Profile image could not be uploaded to WordPress Media Library.');
 const currentResponse=await fetch(new URL('/wp-json/npa/v1/profile',session.site),{headers:session.headers,signal:AbortSignal.timeout(20000)});
 const current=await currentResponse.json().catch(()=>({}));
 if(!currentResponse.ok)throw Error(current.message||'WordPress profile পাওয়া যায়নি।');
 const update=await fetch(new URL('/wp-json/npa/v1/profile',session.site),{method:'PUT',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify({first_name:current.first_name||'',last_name:current.last_name||'',display_name:current.display_name||'',avatar_id:Number(media.id)}),signal:AbortSignal.timeout(25000)});
 const profile=await update.json().catch(()=>({}));
 if(!update.ok)throw Error(profile.message||'ছবি আপলোড হয়েছে, কিন্তু প্রোফাইলে সেট করা যায়নি।');
 res.json({avatar_id:Number(media.id),url:profile.avatar_url||media.url||''});
}catch(e){next(e);}});

app.post('/api/portals/:id/posts/inline-image',requireDevice,getPortal,upload.single('image'),async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'Inline image upload is only available for WordPress.'});
 if(!req.file)return res.status(400).json({error:'ছবি নির্বাচন করুন।'});
 const session=await portalLogin(req.portal);
 if(!session.canUpload)return res.status(403).json({error:'এই অ্যাকাউন্টে ছবি আপলোডের অনুমতি নেই।'});
 const fd=new FormData();
 fd.append('image',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'news-inline-image.jpg');
 fd.append('caption',String(req.body.caption||'News body image'));
 const remote=await fetch(new URL('/wp-json/npa/v1/media',session.site),{method:'POST',headers:session.headers,body:fd,signal:AbortSignal.timeout(40000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok||!data.id||!data.url)throw Error(data.message||'ছবি WordPress Media Library-তে আপলোড করা যায়নি।');
 res.json({id:data.id,url:data.url,caption:data.caption||''});
}catch(e){next(e);}});

app.get('/api/portals/:id/profile',requireDevice,getPortal,async(req,res,next)=>{try{if(req.portal.platform!=='wordpress')return res.status(400).json({error:'Profile settings are only available for WordPress accounts.'});const session=await portalLogin(req.portal);const r=await fetch(new URL('/wp-json/npa/v1/profile',session.site),{headers:session.headers,signal:AbortSignal.timeout(20000)});const data=await r.json().catch(()=>({}));if(!r.ok)throw Error(data.message||'Profile load failed');res.json({profile:data});}catch(e){next(e);}});
app.put('/api/portals/:id/profile',requireDevice,getPortal,async(req,res,next)=>{try{if(req.portal.platform!=='wordpress')return res.status(400).json({error:'Profile settings are only available for WordPress accounts.'});const session=await portalLogin(req.portal);const payload={first_name:String(req.body.first_name||''),last_name:String(req.body.last_name||''),display_name:String(req.body.display_name||''),new_password:String(req.body.new_password||''),avatar_id:Number(req.body.avatar_id||0)};const r=await fetch(new URL('/wp-json/npa/v1/profile',session.site),{method:'PUT',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(25000)});const data=await r.json().catch(()=>({}));if(!r.ok)throw Error(data.message||'Profile update failed');if(payload.new_password){req.portal.credential=encryptSecret(payload.new_password);await req.portal.save();}res.json({profile:data});}catch(e){next(e);}});
app.get('/api/portals/:id/categories',requireDevice,getPortal,async(req,res,next)=>{try{const s=await portalLogin(req.portal);const r=await fetch(new URL(req.portal.platform==='wordpress'?'/wp-json/npa/v1/categories':'/api/admin/categories',s.site),{headers:s.headers,signal:AbortSignal.timeout(20000)});if(!r.ok)throw Error('Website category list পাওয়া যায়নি।');res.json({categories:(await r.json()).filter(x=>x.active!==false).map(x=>({id:x.id||x._id,name:x.name,parent:x.parent||0}))});}catch(e){next(e);}});
app.get('/api/portals/:id/users',requireDevice,getPortal,async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'User Access শুধু WordPress-এর জন্য।'});
 const session=await portalLogin(req.portal);
 const remote=await fetch(new URL('/wp-json/npa/v1/users',session.site),{headers:session.headers,signal:AbortSignal.timeout(25000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(data.message||'WordPress User list পাওয়া যায়নি।');
 res.json({users:data.users||[]});
}catch(e){next(e);}});
app.post('/api/portals/:id/users',requireDevice,getPortal,async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'User Access শুধু WordPress-এর জন্য।'});
 const session=await portalLogin(req.portal);
 const remote=await fetch(new URL('/wp-json/npa/v1/users',session.site),{method:'POST',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify(req.body||{}),signal:AbortSignal.timeout(25000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(data.message||'WordPress User তৈরি করা যায়নি।');
 res.status(201).json(data);
}catch(e){next(e);}});
app.patch('/api/portals/:id/users/:userId',requireDevice,getPortal,async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'User Access শুধু WordPress-এর জন্য।'});
 const session=await portalLogin(req.portal);
 const remote=await fetch(new URL('/wp-json/npa/v1/users/'+encodeURIComponent(req.params.userId),session.site),{method:'PATCH',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify(req.body||{}),signal:AbortSignal.timeout(25000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(data.message||'WordPress User আপডেট করা যায়নি।');
 res.json(data);
}catch(e){next(e);}});
app.delete('/api/portals/:id/users/:userId',requireDevice,getPortal,async(req,res,next)=>{try{
 if(req.portal.platform!=='wordpress')return res.status(400).json({error:'User Access শুধু WordPress-এর জন্য।'});
 const session=await portalLogin(req.portal);
 const remote=await fetch(new URL('/wp-json/npa/v1/users/'+encodeURIComponent(req.params.userId),session.site),{method:'DELETE',headers:session.headers,signal:AbortSignal.timeout(25000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(data.message||'WordPress User Delete করা যায়নি।');
 res.json(data);
}catch(e){next(e);}});

app.post('/api/portals/:id/posts/bulk',requireDevice,postLimiter,getPortal,async(req,res,next)=>{try{
 const action=String(req.body.action||''),ids=Array.isArray(req.body.ids)?[...new Set(req.body.ids.map(x=>String(x)))]:[];
 if(!['publish','delete'].includes(action)||!ids.length||ids.length>100)return res.status(400).json({error:'Bulk action বা নির্বাচিত নিউজ সঠিক নয়।'});
 const session=await portalLogin(req.portal);
 if(action==='publish'&&!session.canPublish)return res.status(403).json({error:'এই অ্যাকাউন্টের Publish permission নেই।'});
 if(action==='delete'&&!session.canDelete)return res.status(403).json({error:'এই অ্যাকাউন্টের Delete permission নেই।'});
 const results=[];
 for(const id of ids){
  try{
   const numeric=Number(id);if(!Number.isInteger(numeric)||numeric<1)throw Error('ভুল News ID');
   const endpoint=new URL('/wp-json/npa/v1/posts/'+numeric+(action==='publish'?'/publish':''),session.site);
   const remote=await fetch(endpoint,{method:action==='publish'?'POST':'DELETE',headers:session.headers,signal:AbortSignal.timeout(25000)});
   const data=await remote.json().catch(()=>({}));
   if(!remote.ok)throw Error(data.message||'Action failed');
   if(action==='publish'){
    await PublishedPost.findOneAndUpdate({installationId:req.installationId,portalId:req.portal._id,wpPostId:id},{$set:{title:data.title||'',status:'publish',url:data.url||'',publishedAt:new Date()}},{upsert:true,new:true,setDefaultsOnInsert:true});
    if(Number(data.author_id)>0){
     const devices=await DeviceToken.find({siteUrl:req.portal.siteUrl,wpUserId:Number(data.author_id)}).select('token');
     await notifyDevices(devices.map(x=>x.token),{title:'আপনার নিউজ প্রকাশিত হয়েছে',body:data.title||'নিউজ প্রকাশিত হয়েছে',url:data.url||''});
    }
   }else{
    await PublishedPost.deleteOne({installationId:req.installationId,portalId:req.portal._id,wpPostId:id});
   }
   results.push({id,success:true});
  }catch(e){results.push({id,success:false,error:e.message});}
 }
 res.json({action,results,successCount:results.filter(x=>x.success).length,failedCount:results.filter(x=>!x.success).length});
}catch(e){next(e);}});

app.get('/api/portals/:id/posts',requireDevice,getPortal,async(req,res,next)=>{try{
 const session=await portalLogin(req.portal);
 const remote=await fetch(new URL('/wp-json/npa/v1/posts',session.site),{headers:session.headers,signal:AbortSignal.timeout(25000)});
 const data=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(data.message||'WordPress news list পাওয়া যায়নি। Plugin 1.2.0 আপডেট করুন।');
 const posts=(data.posts||[]).map(p=>({id:String(p.id),title:p.title,status:p.status,url:p.url,date:p.date,categoryName:p.category_name||'',categoryId:p.category_id||0,content:p.content||'',hasImage:!!p.featured_media,imageUrl:p.image_url||p.image_full_url||'',imageCaption:p.image_caption||'',authorFirstName:p.author_first_name||'',authorLastName:p.author_last_name||'',authorDisplayName:p.author_display_name||'',canEdit:p.can_edit===true,canDelete:p.can_delete===true}));
 res.json({posts,counts:data.counts||{},canPublish:session.canPublish,canUpload:session.canUpload,canDelete:session.canDelete,roles:session.roles});
}catch(e){next(e);}});

app.put('/api/portals/:id/posts/:postId',requireDevice,postLimiter,getPortal,async(req,res,next)=>{try{
 const session=await portalLogin(req.portal);
 const title=String(req.body.title||'').trim(),subtitle=String(req.body.subtitle||'').trim(),content=String(req.body.content||'').trim(),categoryId=Number(req.body.categoryId||0);
 if(!title||!content)return res.status(400).json({error:'Headline ও বিস্তারিত সংবাদ আবশ্যক।'});
 const safeSubtitle=subtitle.replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
 const payload={title,content:(subtitle?'<p><strong>'+safeSubtitle+'</strong></p>':'')+content,category_id:categoryId};
 const remote=await fetch(new URL('/wp-json/npa/v1/posts/'+encodeURIComponent(req.params.postId),session.site),{method:'PATCH',headers:{...session.headers,'content-type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(30000)});
 const result=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(result.message||'নিউজ আপডেট করা যায়নি।');
 await PublishedPost.findOneAndUpdate({installationId:req.installationId,portalId:req.portal._id,wpPostId:String(req.params.postId)},{$set:{title,status:result.status,url:result.url||'',categoryId:categoryId||null,categoryName:'',publishedAt:result.status==='publish'?new Date():null}},{upsert:true,new:true,setDefaultsOnInsert:true});
 res.json({post:{id:String(result.id),title:result.title,status:result.status,url:result.url||''}});
}catch(e){next(e);}});

app.post('/api/portals/:id/posts/:postId/publish',requireDevice,postLimiter,getPortal,async(req,res,next)=>{try{
 const session=await portalLogin(req.portal);
 if(!session.canPublish)return res.status(403).json({error:'এই অ্যাকাউন্টের নিউজ Publish করার অনুমতি নেই।'});
 const remote=await fetch(new URL('/wp-json/npa/v1/posts/'+encodeURIComponent(req.params.postId)+'/publish',session.site),{method:'POST',headers:session.headers,signal:AbortSignal.timeout(25000)});
 const result=await remote.json().catch(()=>({}));
 if(!remote.ok)throw Error(result.message||'নিউজ Publish করা যায়নি।');
 await PublishedPost.findOneAndUpdate({installationId:req.installationId,portalId:req.portal._id,wpPostId:String(req.params.postId)},{$set:{title:result.title,status:'publish',url:result.url||'',publishedAt:new Date()}},{upsert:true,new:true,setDefaultsOnInsert:true});
 
 res.json({post:{id:String(result.id),title:result.title,status:'publish',url:result.url||''}});
}catch(e){next(e);}});
app.post('/api/portals/:id/posts',requireDevice,postLimiter,getPortal,upload.single('image'),async(req,res,next)=>{try{
if(req.portal.platform!=='wordpress'){
 const title=String(req.body.title||'').trim(),subtitle=String(req.body.subtitle||'').trim(),content=String(req.body.content||'').trim(),categoryId=String(req.body.categoryId||'');
 if(!title||!content)return res.status(400).json({error:'Headline ও বিস্তারিত সংবাদ আবশ্যক।'});
 const s=await khelaLogin(req.portal);
 let media=null;
 if(req.file){
  const fd=new FormData();fd.append('file',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'news-image.jpg');
  const ur=await fetch(new URL('/api/admin/upload',s.site),{method:'POST',headers:s.headers,body:fd,signal:AbortSignal.timeout(50000)});
  const uploaded=await ur.json().catch(()=>({}));if(!ur.ok||!uploaded.url)throw Error(uploaded.message||'Khela.tv ImageKit upload ব্যর্থ হয়েছে।');
  media={type:'image',url:uploaded.url,thumbUrl:uploaded.thumbUrl||uploaded.url};
 }
 const body={title,subtitle,content,category:categoryId||undefined,status:s.canPublish?'published':'pending',...(media?{media}:{})};
 const pr=await fetch(new URL('/api/admin/news',s.site),{method:'POST',headers:{...s.headers,'content-type':'application/json'},body:JSON.stringify(body),signal:AbortSignal.timeout(40000)});
 const result=await pr.json().catch(()=>({}));if(!pr.ok)throw Error(result.message||'Khela.tv news submit ব্যর্থ হয়েছে।');
 const status=result.status==='published'?'publish':result.status;
 const url=status==='publish'?new URL('/news/'+encodeURIComponent(result.slug),s.site).toString():'';
 const post=await PublishedPost.create({installationId:req.installationId,portalId:req.portal._id,wpPostId:String(result._id),title:result.title||title,status,url,categoryId:null,categoryName:'',hasImage:!!media,publishedAt:status==='publish'?new Date():null});
 return res.status(201).json({post:{id:post.wpPostId,title:post.title,status:post.status,url:post.url,hasImage:!!media,date:post.createdAt.toISOString()},canPublish:s.canPublish,roles:s.roles});
}
const title=String(req.body.title||'').trim(),subtitle=String(req.body.subtitle||'').trim(),content=String(req.body.content||'').trim(),categoryId=Number(req.body.categoryId||0);if(!title||!content)return res.status(400).json({error:'Headline ও বিস্তারিত সংবাদ আবশ্যক।'});const s=await portalLogin(req.portal);let media=null;if(req.file){if(!s.canUpload)return res.status(403).json({error:'এই WordPress অ্যাকাউন্টের upload_files permission নেই। ছবি ছাড়া নিউজ পাঠাতে পারবেন, অথবা ছবি আপলোডের permission দিন।'});const fd=new FormData();fd.append('image',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'news-image.jpg');fd.append('caption',String(req.body.imageCaption||''));const mr=await fetch(new URL('/wp-json/npa/v1/media',s.site),{method:'POST',headers:s.headers,body:fd,signal:AbortSignal.timeout(40000)});const uploaded=await mr.json();if(!mr.ok||!uploaded.id){const missing=uploaded.code==='rest_no_route'||/No route was found matching/i.test(uploaded.message||'');throw Error(missing?'Odhikar Admin All-in-One 2.1.0 পুরোনো বা নিষ্ক্রিয়। WordPress Dashboard → Plugins থেকে All-in-One আপডেট/Activate করুন।':'WordPress Media Library-তে ছবি আপলোড ব্যর্থ হয়েছে। '+(uploaded.message||'নিউজ Submit করা হয়নি।'));}media=uploaded;}const safeSubtitle=subtitle.replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));const payload={title,content:(subtitle?'<p><strong>'+safeSubtitle+'</strong></p>':'')+content,category_id:categoryId||0,...(media?{featured_media:media.id}:{})};const pr=await fetch(new URL('/wp-json/npa/v1/posts',s.site),{method:'POST',headers:{...s.headers,'content-type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(35000)});const result=await pr.json();if(!pr.ok){const missing=result.code==='rest_no_route'||/No route was found matching/i.test(result.message||'');throw Error(missing?'Odhikar Admin All-in-One 2.1.0 পুরোনো বা নিষ্ক্রিয়। WordPress Dashboard → Plugins থেকে All-in-One আপডেট/Activate করুন, তারপর অ্যাপে আবার চেষ্টা করুন.':(result.message||'WordPress post create failed'));}const categoryName='';const post=await PublishedPost.create({installationId:req.installationId,portalId:req.portal._id,wpPostId:result.id,title,status:result.status,url:result.url||result.link||'',categoryId:categoryId||null,categoryName,hasImage:!!media,publishedAt:result.status==='publish'?new Date():null});res.status(201).json({post:{id:post.wpPostId,title:post.title,status:post.status,url:post.url,hasImage:!!media,date:new Date().toISOString()},notification:null,canPublish:s.canPublish,roles:s.roles});}catch(e){next(e);}});
app.delete('/api/portals/:id/posts/:postId',requireDevice,getPortal,async(req,res,next)=>{try{const s=await portalLogin(req.portal);if(!s.canDelete)return res.status(403).json({error:'এই অ্যাকাউন্টের Delete permission নেই।'});const id=req.params.postId;if(req.portal.platform==='wordpress'){const n=Number(id);if(!Number.isInteger(n)||n<1)return res.status(400).json({error:'ভুল পোস্ট ID।'});const r=await fetch(new URL('/wp-json/npa/v1/posts/'+n,s.site),{method:'DELETE',headers:s.headers,signal:AbortSignal.timeout(25000)});if(!r.ok)return res.status(400).json({error:'WordPress পোস্ট Delete করা যায়নি।'});}else{const r=await fetch(new URL('/api/admin/news/'+encodeURIComponent(id),s.site),{method:'DELETE',headers:s.headers,signal:AbortSignal.timeout(25000)});if(!r.ok)return res.status(400).json({error:'Khela.tv নিউজ Delete করা যায়নি।'});}await PublishedPost.deleteOne({installationId:req.installationId,portalId:req.portal._id,wpPostId:id});res.json({deleted:true});}catch(e){next(e);}});
app.use((e,req,res,next)=>{console.error(e);if(e instanceof multer.MulterError)return res.status(400).json({error:e.code==='LIMIT_FILE_SIZE'?'ছবির সাইজ ৮ MB-এর বেশি হতে পারবে না।':'ছবি আপলোড করা যায়নি।'});res.status(500).json({error:e.message||'সার্ভারে সমস্যা হয়েছে। পরে চেষ্টা করুন।'});});
async function start(){config();await mongoose.connect(process.env.MONGODB_URI,{serverSelectionTimeoutMS:10000});await Portal.updateMany({installationId:{$exists:true},adminEmailLower:{$exists:false}},[{$set:{adminEmailLower:{$toLower:'$adminEmail'}}}]);await Portal.syncIndexes();await PublishedPost.syncIndexes();await DeviceToken.syncIndexes();app.listen(port,'0.0.0.0',()=>console.log('API listening on '+port));}
start().catch(e=>{console.error('Backend startup failed:',e.message);process.exit(1);});
