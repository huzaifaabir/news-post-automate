const express=require('express'),mongoose=require('mongoose'),helmet=require('helmet'),cors=require('cors'),rateLimit=require('express-rate-limit'),{lookup}=require('node:dns/promises'),net=require('node:net'),multer=require('multer');
const {Portal,PublishedPost}=require('./models');const {encryptSecret,decryptSecret}=require('./security');
const app=express(),port=Number(process.env.PORT||10000);
app.disable('x-powered-by');app.use(helmet());app.use(cors({origin:process.env.CORS_ORIGIN?process.env.CORS_ORIGIN.split(',').map(x=>x.trim()):false}));app.use(express.json({limit:'1mb'}));
const createLimiter=rateLimit({windowMs:900000,limit:8,standardHeaders:'draft-7',legacyHeaders:false});
const postLimiter=rateLimit({windowMs:900000,limit:20,standardHeaders:'draft-7',legacyHeaders:false});
const upload=multer({storage:multer.memoryStorage(),limits:{fileSize:8*1024*1024},fileFilter:(_,f,cb)=>cb(null,['image/jpeg','image/png','image/webp','image/gif'].includes(f.mimetype))});
function config(){for(const k of ['MONGODB_URI','APP_ENCRYPTION_KEY'])if(!process.env[k])throw Error('Missing '+k);}
function installationId(req){const id=String(req.headers['x-installation-id']||'');return /^[a-f0-9]{32}$/.test(id)?id:null;}
function requireDevice(req,res,next){const id=installationId(req);if(!id)return res.status(400).json({error:'ডিভাইস পরিচয় পাওয়া যায়নি। অ্যাপটি আপডেট করে আবার চালু করুন।'});req.installationId=id;next();}
function privateIp(ip){if(net.isIPv4(ip)){const p=ip.split('.').map(Number);return p[0]===10||p[0]===127||p[0]===0||(p[0]===169&&p[1]===254)||(p[0]===172&&p[1]>=16&&p[1]<=31)||(p[0]===192&&p[1]===168)||p[0]>=224;}const s=ip.toLowerCase();return s==='::'||s==='::1'||s.startsWith('fc')||s.startsWith('fd')||s.startsWith('fe80:');}
async function publicSite(value){let u;try{u=new URL(value);}catch{throw Error('সঠিক Website URL দিন।');}if(u.protocol!=='https:'||u.username||u.password||u.hostname==='localhost'||u.hostname.endsWith('.local')||net.isIP(u.hostname))throw Error('শুধু public HTTPS ওয়েবসাইট ব্যবহার করা যাবে।');const ips=await lookup(u.hostname,{all:true});if(!ips.length||ips.some(x=>privateIp(x.address)))throw Error('ওয়েবসাইটের public address যাচাই করা যায়নি।');return u;}
function cookies(h){const a=typeof h.getSetCookie==='function'?h.getSetCookie():[h.get('set-cookie')||''];return a.map(x=>x.split(';')[0]).filter(Boolean).join('; ');}
async function login(portal){
 const site=new URL(portal.siteUrl);let path=portal.adminSlug.startsWith('/')?portal.adminSlug:'/'+portal.adminSlug;if(path==='/wp-admin'||path==='/wp-admin/')path='/wp-login.php';
 const loginUrl=new URL(path,site);if(loginUrl.origin!==site.origin)throw Error('Admin login path একই ওয়েবসাইটের হতে হবে।');
 const password=decryptSecret(portal.credential);const form=new URLSearchParams({log:portal.adminEmail,pwd:password,'wp-submit':'Log In',redirect_to:new URL('/wp-admin/',site).toString(),testcookie:'1'});
 const r=await fetch(loginUrl,{method:'POST',redirect:'manual',headers:{'content-type':'application/x-www-form-urlencoded','user-agent':'NewsPostAutomate/1.0'},body:form.toString(),signal:AbortSignal.timeout(25000)});
 let cookie=cookies(r.headers);if(!cookie.includes('wordpress_logged_in_')){const t=(await r.text()).slice(0,100000);if(/captcha|challenge|cloudflare|wordfence|security check/i.test(t))throw Error('ওয়েবসাইটের security challenge লগইন আটকে দিয়েছে।');throw Error('WordPress login ব্যর্থ। সংরক্ষিত Admin Email/Password বা Login Path পরীক্ষা করুন।');}
 const dash=await fetch(new URL('/wp-admin/',site),{headers:{cookie,'user-agent':'NewsPostAutomate/1.0'},redirect:'follow',signal:AbortSignal.timeout(25000)});if(!dash.ok)throw Error('WordPress Dashboard access পাওয়া যায়নি।');
 const html=await dash.text();let nonce=(html.match(/["']nonce["']\s*:\s*["']([a-f0-9]{10})["']/i)||html.match(/wpApiSettings\s*=\s*\{[^}]*"nonce"\s*:\s*"([a-f0-9]{10})"/i)||[])[1];
 if(!nonce){const m=html.match(/wpApiSettings[^;]{0,300}/);if(m){const n=m[0].match(/nonce.{0,20}?([a-f0-9]{10})/i);if(n)nonce=n[1];}}
 if(!nonce)throw Error('WordPress REST nonce পাওয়া যায়নি। সাইটের security/plugin বাধা দিতে পারে।');
 const headers={cookie,'X-WP-Nonce':nonce,'user-agent':'NewsPostAutomate/1.0','accept':'application/json'};
 const me=await fetch(new URL('/wp-json/npa/v1/site',site),{headers,signal:AbortSignal.timeout(20000)});if(!me.ok)throw Error('News Post Automate Connector plugin পাওয়া যায়নি বা অ্যাকাউন্টের access নেই। WordPress সাইটে Connector plugin আপডেট ও activate করুন।');const info=await me.json();const user=info.user||{};const roles=Array.isArray(user.roles)?user.roles:[];if(typeof user.can_publish!=='boolean'||typeof user.can_upload!=='boolean'||typeof user.can_delete!=='boolean')throw Error('Connector plugin থেকে প্রকৃত WordPress permission পাওয়া যায়নি।');
 return {site,cookie,nonce,headers,roles,canPublish:user.can_publish===true,canUpload:user.can_upload===true,canDelete:user.can_delete===true,user,siteName:info.name};
}

async function khelaLogin(portal){
 const key=process.env.KHELA_FIREBASE_WEB_API_KEY;
 if(!key)throw Error('Khela.tv সংযোগ চালু করতে Render-এ KHELA_FIREBASE_WEB_API_KEY সেট করতে হবে।');
 const password=decryptSecret(portal.credential);
 const authRes=await fetch('https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key='+encodeURIComponent(key),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:portal.adminEmail,password,returnSecureToken:true}),signal:AbortSignal.timeout(20000)});
 const auth=await authRes.json().catch(()=>({}));
 if(!authRes.ok||!auth.idToken)throw Error(auth.error?.message==='EMAIL_NOT_FOUND'||auth.error?.message==='INVALID_PASSWORD'?'Khela.tv Admin email অথবা password সঠিক নয়।':'Khela.tv Firebase login যাচাই করা যায়নি।');
 const site=new URL(portal.siteUrl);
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
app.get('/health',(_,res)=>res.json({ok:true,service:'news-post-automate-backend',database:mongoose.connection.readyState===1?'connected':'disconnected'}));
app.get('/api/portals',requireDevice,async(req,res,next)=>{try{const portals=await Portal.find({installationId:req.installationId}).select('-credential -installationId -scopeVersion');res.json({portals});}catch(e){next(e);}});
app.post('/api/portals',requireDevice,createLimiter,async(req,res,next)=>{try{const siteUrl=String(req.body.siteUrl||'').trim(),adminSlug=String(req.body.adminSlug||'').trim(),platform=String(req.body.platform||'wordpress').toLowerCase(),adminEmail=String(req.body.adminEmail||'').trim(),password=String(req.body.password||'');if(!['wordpress','nodejs','reactjs'].includes(platform))return res.status(400).json({error:'Website Type নির্বাচন করুন।'});if(!adminSlug||!adminEmail||!password)return res.status(400).json({error:'সব ওয়েবসাইট লগইন তথ্য পূরণ করুন।'});const emailLower=adminEmail.toLowerCase();if(await Portal.exists({installationId:req.installationId,adminEmailLower:emailLower}))return res.status(409).json({error:'এই Admin Email দিয়ে এই ডিভাইসে Automation আগেই তৈরি করা হয়েছে।'});if(platform!=='wordpress'&&!/khela-tv\.onrender\.com|khelatvonline\.onrender\.com/i.test(new URL(siteUrl).hostname))return res.status(400).json({error:'Node.js/React.js Connector আপাতত Khela.tv-এর জন্য চালু। Khela.tv website URL দিন।'});const site=await publicSite(siteUrl);const v=await verify({site,slug:adminSlug,email:adminEmail,password,platform});const p=await Portal.create({installationId:req.installationId,scopeVersion:2,siteUrl:site.origin,siteName:v.name,adminSlug,platform,adminEmail,adminEmailLower:emailLower,credential:encryptSecret(password),connectionStatus:'connected',canEditPosts:v.canEditPosts,canPublishPosts:v.canPublishPosts,canUploadFiles:v.canUploadFiles,roles:v.roles,lastCheckedAt:new Date()});res.status(201).json({portal:{id:p.id,siteUrl:p.siteUrl,siteName:p.siteName,platform:p.platform,adminEmail:p.adminEmail,connectionStatus:p.connectionStatus,canEditPosts:p.canEditPosts,canPublishPosts:p.canPublishPosts,canUploadFiles:p.canUploadFiles,roles:p.roles}});}catch(e){if(e.code===11000)return res.status(409).json({error:'এই Admin Email দিয়ে এই ডিভাইসে Automation আগেই তৈরি করা হয়েছে।'});if(e.name==='AbortError'||e.name==='TimeoutError')return res.status(504).json({error:'ওয়েবসাইট থেকে সময়মতো উত্তর পাওয়া যায়নি।'});if(/সঠিক|শুধু|Admin|WordPress|ওয়েবসাইট|এই অ্যাকাউন্ট|security|REST/.test(e.message))return res.status(400).json({error:e.message});next(e);}});
app.get('/api/portals/:id/categories',requireDevice,getPortal,async(req,res,next)=>{try{const s=await portalLogin(req.portal);const r=await fetch(new URL(req.portal.platform==='wordpress'?'/wp-json/npa/v1/categories':'/api/admin/categories',s.site),{headers:s.headers,signal:AbortSignal.timeout(20000)});if(!r.ok)throw Error('Website category list পাওয়া যায়নি।');res.json({categories:(await r.json()).map(x=>({id:x.id||x._id,name:x.name,parent:x.parent||0}))});}catch(e){next(e);}});
app.get('/api/portals/:id/posts',requireDevice,getPortal,async(req,res,next)=>{try{
const s=await portalLogin(req.portal);
const saved=await PublishedPost.find({installationId:req.installationId,portalId:req.portal._id}).sort({createdAt:-1}).limit(100);
const posts=[];
for(const item of saved){
 let status=item.status,url=item.url,date=item.createdAt,categoryName=item.categoryName;
 if(req.portal.platform==='wordpress'){
  try{const r=await fetch(new URL('/wp-json/wp/v2/posts/'+item.wpPostId+'?context=edit',s.site),{headers:s.headers,signal:AbortSignal.timeout(12000)});if(r.ok){const p=await r.json();status=p.status;url=p.link;date=p.date;item.status=status;item.url=url;await item.save();}}catch{}
 }else{
  try{const r=await fetch(new URL('/api/admin/news?status=all&q='+encodeURIComponent(item.title),s.site),{headers:s.headers,signal:AbortSignal.timeout(12000)});if(r.ok){const data=await r.json();const p=(data.items||[]).find(x=>String(x._id)===String(item.wpPostId));if(p){status=p.status==='published'?'publish':p.status;url=status==='publish'?new URL('/news/'+encodeURIComponent(p.slug),s.site).toString():'';date=p.updatedAt||p.createdAt;categoryName=p.category?.name||categoryName;item.status=status;item.url=url;item.categoryName=categoryName;await item.save();}}}catch{}
 }
 posts.push({id:item.wpPostId,title:item.title,status,url,date,categoryName,hasImage:item.hasImage});
}
res.json({posts,canPublish:s.canPublish,canUpload:s.canUpload,canDelete:s.canDelete,roles:s.roles});
}catch(e){next(e);}});

app.post('/api/portals/:id/posts',requireDevice,postLimiter,getPortal,upload.single('image'),async(req,res,next)=>{try{
if(req.portal.platform!=='wordpress'){
 const title=String(req.body.title||'').trim(),subtitle=String(req.body.subtitle||'').trim(),content=String(req.body.content||'').trim(),categoryId=String(req.body.categoryId||'');
 if(!title||!content)return res.status(400).json({error:'Headline ও বিস্তারিত সংবাদ আবশ্যক।'});
 if(!req.file)return res.status(400).json({error:'নিউজের ছবি নির্বাচন করুন।'});
 const s=await khelaLogin(req.portal);
 const fd=new FormData();fd.append('file',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'news-image');
 const ur=await fetch(new URL('/api/admin/upload',s.site),{method:'POST',headers:s.headers,body:fd,signal:AbortSignal.timeout(50000)});
 const media=await ur.json().catch(()=>({}));if(!ur.ok||!media.url)throw Error(media.message||'Khela.tv ImageKit upload ব্যর্থ হয়েছে।');
 const body={title,subtitle,content,category:categoryId||undefined,status:s.canPublish?'published':'pending',media:{type:'image',url:media.url,thumbUrl:media.thumbUrl||media.url}};
 const pr=await fetch(new URL('/api/admin/news',s.site),{method:'POST',headers:{...s.headers,'content-type':'application/json'},body:JSON.stringify(body),signal:AbortSignal.timeout(40000)});
 const result=await pr.json().catch(()=>({}));if(!pr.ok)throw Error(result.message||'Khela.tv news submit ব্যর্থ হয়েছে।');
 const status=result.status==='published'?'publish':result.status;
 const url=status==='publish'?new URL('/news/'+encodeURIComponent(result.slug),s.site).toString():'';
 const post=await PublishedPost.create({installationId:req.installationId,portalId:req.portal._id,wpPostId:String(result._id),title:result.title||title,status,url,categoryId:null,categoryName:'',hasImage:true,publishedAt:status==='publish'?new Date():null});
 return res.status(201).json({post:{id:post.wpPostId,title:post.title,status:post.status,url:post.url,hasImage:true,date:post.createdAt.toISOString()},canPublish:s.canPublish,roles:s.roles});
}
const title=String(req.body.title||'').trim(),subtitle=String(req.body.subtitle||'').trim(),content=String(req.body.content||'').trim(),categoryId=Number(req.body.categoryId||0);if(!title||!content)return res.status(400).json({error:'Headline ও বিস্তারিত সংবাদ আবশ্যক।'});if(!req.file)return res.status(400).json({error:'নিউজের ছবি নির্বাচন করুন। ছবি ছাড়া নিউজ Submit করা যাবে না।'});const s=await portalLogin(req.portal);if(!s.canUpload)return res.status(403).json({error:'এই WordPress অ্যাকাউন্টের upload_files permission নেই। তাই ছবি আপলোড ও নিউজ Submit করা যাবে না।'});const fd=new FormData();fd.append('image',new Blob([req.file.buffer],{type:req.file.mimetype}),req.file.originalname||'news-image');const mr=await fetch(new URL('/wp-json/npa/v1/media',s.site),{method:'POST',headers:s.headers,body:fd,signal:AbortSignal.timeout(40000)});const media=await mr.json();if(!mr.ok||!media.id)throw Error(media.message||'WordPress Media Library-তে ছবি আপলোড ব্যর্থ হয়েছে। নিউজ Submit করা হয়নি।');const safeSubtitle=subtitle.replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));const payload={title,content:(subtitle?'<p><strong>'+safeSubtitle+'</strong></p>':'')+content,category_id:categoryId||0,featured_media:media.id};const pr=await fetch(new URL('/wp-json/npa/v1/posts',s.site),{method:'POST',headers:{...s.headers,'content-type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(35000)});const result=await pr.json();if(!pr.ok)throw Error(result.message||'WordPress post create failed');const categoryName=categoryId?String((await (await fetch(new URL('/wp-json/npa/v1/categories',s.site),{headers:s.headers})).json()).find(x=>x.id===categoryId)?.name||''):'';const post=await PublishedPost.create({installationId:req.installationId,portalId:req.portal._id,wpPostId:result.id,title,status:result.status,url:result.url||result.link||'',categoryId:categoryId||null,categoryName,hasImage:true,publishedAt:result.status==='publish'?new Date():null});res.status(201).json({post:{id:post.wpPostId,title:post.title,status:post.status,url:post.url,hasImage:true,date:new Date().toISOString()},canPublish:s.canPublish,roles:s.roles});}catch(e){next(e);}});
app.delete('/api/portals/:id/posts/:postId',requireDevice,getPortal,async(req,res,next)=>{try{const s=await portalLogin(req.portal);if(!s.canDelete)return res.status(403).json({error:'এই অ্যাকাউন্টের Delete permission নেই।'});const id=req.params.postId;if(req.portal.platform==='wordpress'){const n=Number(id);if(!Number.isInteger(n)||n<1)return res.status(400).json({error:'ভুল পোস্ট ID।'});const r=await fetch(new URL('/wp-json/npa/v1/posts/'+n,s.site),{method:'DELETE',headers:s.headers,signal:AbortSignal.timeout(25000)});if(!r.ok)return res.status(400).json({error:'WordPress পোস্ট Delete করা যায়নি।'});}else{const r=await fetch(new URL('/api/admin/news/'+encodeURIComponent(id),s.site),{method:'DELETE',headers:s.headers,signal:AbortSignal.timeout(25000)});if(!r.ok)return res.status(400).json({error:'Khela.tv নিউজ Delete করা যায়নি।'});}await PublishedPost.deleteOne({installationId:req.installationId,portalId:req.portal._id,wpPostId:id});res.json({deleted:true});}catch(e){next(e);}});
app.use((e,req,res,next)=>{console.error(e);if(e instanceof multer.MulterError)return res.status(400).json({error:e.code==='LIMIT_FILE_SIZE'?'ছবির সাইজ ৮ MB-এর বেশি হতে পারবে না।':'ছবি আপলোড করা যায়নি।'});res.status(500).json({error:e.message||'সার্ভারে সমস্যা হয়েছে। পরে চেষ্টা করুন।'});});
async function start(){config();await mongoose.connect(process.env.MONGODB_URI,{serverSelectionTimeoutMS:10000});await Portal.updateMany({installationId:{$exists:true},adminEmailLower:{$exists:false}},[{$set:{adminEmailLower:{$toLower:'$adminEmail'}}}]);await Portal.syncIndexes();await PublishedPost.syncIndexes();app.listen(port,'0.0.0.0',()=>console.log('API listening on '+port));}
start().catch(e=>{console.error('Backend startup failed:',e.message);process.exit(1);});
