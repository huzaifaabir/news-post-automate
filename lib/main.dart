import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// Push setup registers the current device token with the backend after portal restore.
final localNotifications=FlutterLocalNotificationsPlugin();
Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 await Firebase.initializeApp();
 const android=AndroidInitializationSettings('@mipmap/ic_launcher');
 await localNotifications.initialize(const InitializationSettings(android:android));
 final androidNotifications=localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
 await androidNotifications?.createNotificationChannel(const AndroidNotificationChannel('odhikar_newsroom','Odhikar Newsroom',description:'নিউজ ডেস্কের জরুরি আপডেট',importance:Importance.max,playSound:true));
 await FirebaseMessaging.instance.setAutoInitEnabled(true);
 FirebaseMessaging.onBackgroundMessage(odhikarFirebaseBackgroundHandler);
 runApp(const App());
}
@pragma('vm:entry-point')
Future<void> odhikarFirebaseBackgroundHandler(RemoteMessage message) async { await Firebase.initializeApp(); }
const api='https://news-post-automate-api.onrender.com';
const bg=Colors.white,panel=Colors.white,accent=Color(0xFF0C373D),bright=Color(0xFF00CBE7),muted=Color(0xFF667477);
const store=FlutterSecureStorage();

class Api{
 static String? installationId;
 static Map<String,String> get headers=>{'X-Installation-ID':installationId??''};
 static Future<Map<String,dynamic>> upload(String path,Map<String,String> fields,File file)async{final q=http.MultipartRequest('POST',Uri.parse(api+path));q.headers.addAll(headers);q.fields.addAll(fields);q.files.add(await http.MultipartFile.fromPath('image',file.path));final r=await http.Response.fromStream(await q.send().timeout(const Duration(seconds:90)));Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']??'Upload failed');return d;}
 static Future<Map<String,dynamic>> call(String path,{String method='GET',Map<String,dynamic>? body})async{
  final h=<String,String>{'Content-Type':'application/json'};
  if(installationId!=null)h['X-Installation-ID']=installationId!;
  late http.Response r;
  try{final u=Uri.parse(api+path);if(method=='POST'){r=await http.post(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else if(method=='DELETE'){r=await http.delete(u,headers:h).timeout(const Duration(seconds:45));}else if(method=='PUT'){r=await http.put(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else if(method=='PATCH'){r=await http.patch(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else{r=await http.get(u,headers:h).timeout(const Duration(seconds:45));}}
  catch(_){throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করুন।');}
  Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}
  if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']?.toString()??('Request failed: '+r.statusCode.toString()));
  return d;
 }
}

String htmlToPlainText(String html) {
  return html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|h[1-6]|li)\s*>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String plainTextToHtml(String text) {
  String escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  return text.trim().split(RegExp(r'\n\s*\n')).where((p) => p.trim().isNotEmpty)
      .map((p) => '<p>' + escape(p.trim()).replaceAll('\n', '<br>') + '</p>')
      .join();
}
String constrainEditorImages(String html) {
  return html.replaceAllMapped(
    RegExp(r'<img\b([^>]*)>', caseSensitive: false),
    (match) {
      var attributes = match.group(1) ?? '';
      attributes = attributes
          .replaceAll(RegExp(r'\sstyle\s*=\s*"[^"]*"', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s(?:width|height)\s*=\s*("[^"]*"|[^\s>]+)', caseSensitive: false), '');
      return '<img$attributes style="width:75%;max-width:75%;height:auto;display:block;margin:12px auto;object-fit:contain;border-radius:8px;" />';
    },
  );
}
class App extends StatelessWidget{
 const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'Odhikar Admin',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.light,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.light(primary:accent,secondary:bright,surface:panel),useMaterial3:true,textTheme:const TextTheme(titleLarge:TextStyle(fontWeight:FontWeight.w800,letterSpacing:-.3),titleMedium:TextStyle(fontWeight:FontWeight.w700),bodyMedium:TextStyle(height:1.4)),visualDensity:VisualDensity.standard,pageTransitionsTheme:PageTransitionsTheme(builders:{TargetPlatform.android:FadeUpwardsPageTransitionsBuilder(),TargetPlatform.iOS:FadeUpwardsPageTransitionsBuilder()}),appBarTheme:const AppBarTheme(backgroundColor:Colors.white,foregroundColor:Color(0xFF202027),surfaceTintColor:Colors.white,elevation:0),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(16)),side:BorderSide(color:Color(0xFFECECEF)))),floatingActionButtonTheme:const FloatingActionButtonThemeData(backgroundColor:accent,foregroundColor:Colors.white),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Color(0xFFF5F5F6),labelStyle:const TextStyle(color:Color(0xFF62626B)),hintStyle:const TextStyle(color:Color(0xFF9999A1)),border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFFE4E4E8))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:accent,width:1.5)))),home:const Gate());
}
class Gate extends StatefulWidget{const Gate({super.key});@override State<Gate>createState()=>_GateState();}
class _GateState extends State<Gate>{
 bool ready=false;Map<String,dynamic>? savedPortal;
 @override void initState(){super.initState();init();}
 Future<void>init()async{
  try{
   final values=await Future.wait([store.read(key:'installation_id'),store.read(key:'active_portal')]);
   var id=values[0];
   if(id==null){final r=Random.secure();id=List.generate(32,(_)=>r.nextInt(16).toRadixString(16)).join();await store.write(key:'installation_id',value:id);}
   Api.installationId=id;
   final saved=values[1];
   if(saved!=null){try{savedPortal=Map<String,dynamic>.from(jsonDecode(saved) as Map);}catch(e){debugPrint('Saved portal cache invalid: $e');await store.delete(key:'active_portal');}}
  }catch(e){debugPrint('Local session restore failed: $e');}
  if(mounted)setState(()=>ready=true);
 }
 @override Widget build(BuildContext c)=>!ready?const SplashScreen():savedPortal!=null?Workspace(key:const ValueKey('workspace'),portal:savedPortal!):const Home();
}
class SplashScreen extends StatefulWidget{const SplashScreen({super.key});@override State<SplashScreen>createState()=>_SplashScreenState();}
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin{
 late final AnimationController controller;
 @override void initState(){super.initState();controller=AnimationController(vsync:this,duration:const Duration(milliseconds:1500))..repeat(reverse:true);}
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(body:Container(width:double.infinity,height:double.infinity,decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright])),child:Center(child:AnimatedBuilder(animation:controller,builder:(context,child){final t=Curves.easeInOut.transform(controller.value);return Opacity(opacity:.78+.22*t,child:Transform.scale(scale:.94+.06*t,child:child));},child:SizedBox(width:150,height:150,child:Image.asset('assets/odhikar.png',fit:BoxFit.contain))))));
}
class Home extends StatefulWidget{const Home({super.key});@override State<Home>createState()=>_HomeState();}
class _HomeState extends State<Home>{
 final email=TextEditingController(),password=TextEditingController();

 List<Map<String,String>> savedAccounts=[];
 bool hide=true,busy=false,remember=true;String?error;
 @override void initState(){super.initState();restoreLogin();}
 Future<void>restoreLogin()async{try{final raw=await store.read(key:'saved_login_accounts');if(raw!=null){final decoded=jsonDecode(raw);if(decoded is List){savedAccounts=decoded.whereType<Map>().map((x)=>Map<String,String>.from(x.map((k,v)=>MapEntry(k.toString(),v.toString())))).where((x)=>(x['email']??'').isNotEmpty&&(x['password']??'').isNotEmpty).toList();}}final old=await Future.wait([store.read(key:'saved_login_email'),store.read(key:'saved_login_password')]);if(old[0]!=null&&old[1]!=null&&!savedAccounts.any((x)=>x['email']==old[0])){savedAccounts.add({'email':old[0]!,'password':old[1]!});await store.write(key:'saved_login_accounts',value:jsonEncode(savedAccounts));}await store.delete(key:'saved_login_email');await store.delete(key:'saved_login_password');if(mounted)setState((){});}catch(e){debugPrint('Saved account restore failed: $e');}}
 void selectSavedAccount(String value){final item=savedAccounts.firstWhere((x)=>x['email']==value,orElse:()=>{});email.text=value;password.text=item['password']??'';setState(()=>remember=true);}
 Future<void>saveAccount(String e,String p)async{savedAccounts.removeWhere((x)=>x['email']?.toLowerCase()==e.toLowerCase());savedAccounts.insert(0,{'email':e,'password':p});if(savedAccounts.length>10)savedAccounts=savedAccounts.take(10).toList();await store.write(key:'saved_login_accounts',value:jsonEncode(savedAccounts));}
 @override void dispose(){email.dispose();password.dispose();super.dispose();}
 Future<void>login()async{
  final e=email.text.trim(),p=password.text;
  if(e.isEmpty||!e.contains('@')){setState(()=>error='সঠিক ইমেইল ঠিকানা লিখুন।');return;}
  if(p.isEmpty){setState(()=>error='পাসওয়ার্ড লিখুন।');return;}
  setState((){busy=true;error=null;});
  try{
   final r=await Api.call('/api/portals',method:'POST',body:{'siteUrl':'https://odhikar.news','adminSlug':'/wp-login.php','platform':'wordpress','adminEmail':e,'password':p});
   final raw=r['portal'];if(raw==null)throw Exception('ওয়েবসাইট থেকে লগইন তথ্য পাওয়া যায়নি।');
   if(!mounted)return;
   final portal=Map<String,dynamic>.from(raw);
   await store.write(key:'active_portal',value:jsonEncode(portal));
   if(remember){await saveAccount(e,p);}
  await Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>Workspace(portal:portal)));
  }catch(e){if(mounted)setState(()=>error=e.toString().replaceFirst('Exception: ','').replaceAll('WordPress Connector login failed (HTTP 401):','ইমেইল অথবা পাসওয়ার্ড সঠিক নয়:'));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:750),curve:Curves.easeOutCubic,builder:(context,value,child)=>Opacity(opacity:value,child:Transform.translate(offset:Offset(0,22*(1-value)),child:child)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const SizedBox(height:20),
  Center(child:Container(width:112,height:112,padding:const EdgeInsets.all(14),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright]),borderRadius:BorderRadius.circular(28),boxShadow:[BoxShadow(color:bright.withOpacity(.22),blurRadius:24,offset:const Offset(0,10))]),child:Image.asset('assets/odhikar.png',fit:BoxFit.contain, errorBuilder:(_,__,___)=>const Icon(Icons.newspaper_rounded,color:accent,size:64)))),
  const SizedBox(height:22),
  const Text('অধিকার অ্যাডমিন',textAlign:TextAlign.center,style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,color:Color(0xFF202027))),
  const SizedBox(height:7),
  const Text('নিউজ পাঠাতে আপনার ওয়েবসাইট অ্যাকাউন্ট দিয়ে লগইন করুন',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:14)),
  const SizedBox(height:34),
  const Text('ইমেইল',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  Autocomplete<String>(optionsBuilder:(value){final q=value.text.trim().toLowerCase();if(q.isEmpty)return const Iterable<String>.empty();return savedAccounts.map((x)=>x['email']??'').where((x)=>x.toLowerCase().contains(q));},onSelected:selectSavedAccount,fieldViewBuilder:(context,controller,focusNode,onSubmitted){return TextField(controller:controller,focusNode:focusNode,onChanged:(value)=>email.text=value,keyboardType:TextInputType.emailAddress,autocorrect:false,autofillHints:const [AutofillHints.username],decoration:const InputDecoration(hintText:'ইমেইল লিখুন বা সংরক্ষিত অ্যাকাউন্ট বেছে নিন'));},optionsViewBuilder:(context,onSelected,options)=>Align(alignment:Alignment.topLeft,child:Material(elevation:6,borderRadius:BorderRadius.circular(12),child:ConstrainedBox(constraints:const BoxConstraints(maxHeight:220),child:ListView(shrinkWrap:true,padding:EdgeInsets.zero,children:options.map((option)=>ListTile(leading:const Icon(Icons.account_circle_outlined),title:Text(option),subtitle:const Text('সংরক্ষিত অ্যাকাউন্ট'),onTap:()=>onSelected(option))).toList()))))),
  const SizedBox(height:18),
  const Text('পাসওয়ার্ড',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  TextField(controller:password,obscureText:hide,autofillHints:const [AutofillHints.password],decoration:InputDecoration(hintText:'ওয়েবসাইটের পাসওয়ার্ড',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),
  CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,controlAffinity:ListTileControlAffinity.leading,value:remember,onChanged:busy?null:(v)async{final keep=v??false;setState(()=>remember=keep);if(!keep){savedAccounts.removeWhere((x)=>x['email']?.toLowerCase()==email.text.trim().toLowerCase());await store.write(key:'saved_login_accounts',value:jsonEncode(savedAccounts));}},title:const Text('লগইন তথ্য সংরক্ষণ করুন',style:TextStyle(fontSize:13,color:muted))),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:13))),
  const SizedBox(height:24),
  SizedBox(height:52,child:FilledButton(onPressed:busy?null:login,child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2)):const Text('লগইন করুন',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)))),
  const SizedBox(height:20),
  const Text('ODHIKAR.NEWS  •  SECURE ADMIN ACCESS',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12))
 ])))))));
}
class Workspace extends StatefulWidget{final Map<String,dynamic> portal;const Workspace({super.key,required this.portal});@override State<Workspace>createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace> with WidgetsBindingObserver{
 final headline=TextEditingController(),subtitle=TextEditingController(),imageCaption=TextEditingController();
 final body=TextEditingController();
 String notificationStatus='নোটিফিকেশন সেটআপ হচ্ছে…';
 bool notificationEnabled=false,notificationBusy=false,_pushListenersAttached=false,_refreshInProgress=false;
 Timer? _autoRefreshTimer;
 List<dynamic>categories=[],posts=[];Map<String,dynamic> profile={},counts={};String?categoryId;File?image;String?imagePath;bool loading=true,initialLoading=true,sending=false,canPublish=false,canUpload=true,canDelete=false;String?error;VoidCallback? _composerRefresh;Set<String> selectedPostIds={};
 String get pid=>(widget.portal['id']??widget.portal['_id']).toString();
 String get imageStoreKey=>'selected_news_image_$pid';
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);restoreSelectedImage();refresh();_startAutoRefresh();loadProfile();setupPushNotifications();}
 void _startAutoRefresh(){_autoRefreshTimer?.cancel();_autoRefreshTimer=Timer.periodic(const Duration(seconds:10),(_){if(mounted&&WidgetsBinding.instance.lifecycleState==AppLifecycleState.resumed){refresh(silent:true);}});}
 @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.resumed){refresh(silent:true);} }
 Future<void> loadProfile()async{try{final r=await Api.call('/api/portals/$pid/profile');if(mounted)setState(()=>profile=Map<String,dynamic>.from(r['profile']??{}));}catch(e){debugPrint('Profile load failed: $e');}}
 Future<void> openComposer()async{
  final draftKey='news_draft_$pid';Map<String,dynamic>? draft;
  try{final raw=await store.read(key:draftKey);if(raw!=null){final v=jsonDecode(raw);if(v is Map)draft=Map<String,dynamic>.from(v);}}catch(e){debugPrint('Draft read failed: $e');}
  headline.text=(draft?['headline']??'').toString();subtitle.text=(draft?['subtitle']??'').toString();imageCaption.text=(draft?['imageCaption']??'').toString();categoryId=draft?['categoryId']?.toString();body.text=htmlToPlainText((draft?['content']??'').toString());
  final path=(draft?['imagePath']??imagePath)?.toString();if(path!=null&&path.isNotEmpty&&await File(path).exists()){imagePath=path;image=File(path);}else if(draft==null){image=null;imagePath=null;}
  int step=0;bool saved=false;String preview='';
  try{await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,refreshDialog){
   _composerRefresh=()=>refreshDialog((){});
   Future<void> closeDraft()async{final text=body.text;final plain=text.trim();if(headline.text.trim().isNotEmpty||subtitle.text.trim().isNotEmpty||plain.isNotEmpty){await store.write(key:draftKey,value:jsonEncode({'headline':headline.text,'subtitle':subtitle.text,'content':text,'categoryId':categoryId,'imageCaption':imageCaption.text,'imagePath':image?.path??imagePath,'savedAt':DateTime.now().toIso8601String()}));if(image!=null)await store.write(key:imageStoreKey,value:image!.path);saved=true;}if(d.mounted)Navigator.pop(d);}
   final author=(profile['display_name']??profile['name']??profile['user_login']??'').toString();final matches=categories.where((x)=>x['id'].toString()==(categoryId??'')).toList();final cat=matches.isEmpty?'':(matches.first['name']??'').toString();
   Widget editor()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('বিস্তারিত সংবাদ *',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),
    const Padding(padding:EdgeInsets.only(top:6,bottom:8),child:Text('এখানে সরাসরি সংবাদ লিখুন। প্রতিটি অনুচ্ছেদের মাঝে একটি খালি লাইন রাখুন।',style:TextStyle(color:muted,fontSize:12))),
    TextField(
      controller:body,
      keyboardType:TextInputType.multiline,
      textCapitalization:TextCapitalization.sentences,
      textInputAction:TextInputAction.newline,
      minLines:12,
      maxLines:null,
      scrollPadding:const EdgeInsets.only(bottom:220),
      decoration:const InputDecoration(
        hintText:'এখানে বিস্তারিত সংবাদ লিখুন…',
        alignLabelWithHint:true,
        contentPadding:EdgeInsets.all(14),
        border:OutlineInputBorder(),
      ),
    ),
   ]);
   Widget content;
   if(step==0){content=Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    TextFormField(controller:headline,decoration:const InputDecoration(labelText:'শিরোনাম *',hintText:'সংবাদের শিরোনাম লিখুন')),
    const SizedBox(height:14),
    TextFormField(controller:subtitle,decoration:const InputDecoration(labelText:'উপশিরোনাম (ঐচ্ছিক)',hintText:'উপশিরোনাম লিখুন')),
    const SizedBox(height:16),
    editor()
   ]);}
   else if(step==1){content=Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    DropdownButtonFormField<String>(value:categoryId,decoration:const InputDecoration(labelText:'বিভাগ *'),items:categories.map((x)=>DropdownMenuItem<String>(value:x['id'].toString(),child:Text(x['name'].toString()))).toList(),onChanged:(v)=>refreshDialog(()=>categoryId=v)),
    const SizedBox(height:14),const Text('প্রধান ছবি',style:TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:8),
    GestureDetector(onTap:image==null&&canUpload?pick:null,child:CustomPaint(painter:DashedUploadBorder(),child:Container(width:double.infinity,padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFFFFBFB),borderRadius:BorderRadius.circular(12)),child:image!=null?Column(children:[ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.file(image!,width:double.infinity,height:150,fit:BoxFit.cover)),TextButton.icon(onPressed:()async{await store.delete(key:imageStoreKey);refreshDialog((){image=null;imagePath=null;});},icon:const Icon(Icons.delete_outline_rounded,color:Colors.redAccent),label:const Text('ছবি মুছুন'))]):const Column(children:[Icon(Icons.cloud_upload_rounded,color:accent,size:34),SizedBox(height:8),Text('ছবি নির্বাচন করতে ট্যাপ করুন')])))),
    const SizedBox(height:18),
    TextFormField(controller:imageCaption,decoration:const InputDecoration(labelText:'ছবির ক্যাপশন (ঐচ্ছিক)'))
   ]);}
   else{content=Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('নিউজ প্রিভিউ',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:12),
    if(cat.isNotEmpty)Text(cat,style:const TextStyle(color:accent,fontWeight:FontWeight.bold)),
    Text(headline.text,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    if(subtitle.text.trim().isNotEmpty)Text(subtitle.text,style:const TextStyle(fontSize:16,color:muted)),
    if(author.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text('লেখক: $author',style:const TextStyle(color:muted,fontSize:12))),
    if(image!=null)Image.file(image!,width:double.infinity,height:190,fit:BoxFit.cover),
    if(imageCaption.text.trim().isNotEmpty)Text(imageCaption.text,style:const TextStyle(color:muted,fontSize:12)),
    const SizedBox(height:14),const Text('বিস্তারিত সংবাদ',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:6),
    SelectableText(preview,style:const TextStyle(fontSize:15,height:1.6))
   ]);}
   return Dialog(insetPadding:const EdgeInsets.all(14),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520,maxHeight:850),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Padding(padding:const EdgeInsets.fromLTRB(16,12,6,8),child:Row(children:[const Expanded(child:Text('নতুন নিউজ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(tooltip:'বন্ধ করুন — লেখা থাকলে Draft হবে',onPressed:sending?null:closeDraft,icon:const Icon(Icons.close))])),
    Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:List.generate(3,(i)=>Expanded(child:Container(height:4,margin:EdgeInsets.only(right:i==2?0:6),decoration:BoxDecoration(color:i<=step?accent:const Color(0xFFE5E5E8),borderRadius:BorderRadius.circular(4))))))),
    Padding(padding:const EdgeInsets.fromLTRB(16,10,16,4),child:Align(alignment:Alignment.centerLeft,child:Text(['ধাপ ১ / ৩ · শিরোনাম','ধাপ ২ / ৩ · বিভাগ ও সংবাদ','ধাপ ৩ / ৩ · প্রিভিউ'][step],style:const TextStyle(color:muted,fontSize:12)))),
    Expanded(child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:content)),
    if(sending)const Padding(padding:EdgeInsets.fromLTRB(16,4,16,0),child:Row(children:[SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)),SizedBox(width:10),Expanded(child:Text('নিউজ পাঠানো হচ্ছে… অনুগ্রহ করে অপেক্ষা করুন',style:TextStyle(color:accent,fontSize:12,fontWeight:FontWeight.w600)))])),
    Padding(padding:const EdgeInsets.fromLTRB(16,8,16,16),child:Row(children:[
     if(step>0)Expanded(child:OutlinedButton(onPressed:sending?null:()=>refreshDialog(()=>step--),child:const Text('পূর্ববর্তী')))else const Spacer(),const SizedBox(width:8),
     Expanded(child:FilledButton(onPressed:sending?null:()async{
      if(step==0){
       if(headline.text.trim().isEmpty){await showDialog<void>(context:d,builder:(a)=>AlertDialog(title:const Text('শিরোনাম প্রয়োজন'),content:const Text('পরবর্তী ধাপে যাওয়ার আগে সংবাদের শিরোনাম লিখুন।'),actions:[FilledButton(onPressed:()=>Navigator.pop(a),child:const Text('ঠিক আছে'))]));return;}
       preview=body.text.trim();
       if(preview.isEmpty){await showDialog<void>(context:d,builder:(a)=>AlertDialog(title:const Text('বিস্তারিত সংবাদ প্রয়োজন'),content:const Text('পরবর্তী ধাপে যাওয়ার আগে বিস্তারিত সংবাদ লিখুন।'),actions:[FilledButton(onPressed:()=>Navigator.pop(a),child:const Text('ঠিক আছে'))]));return;}
       refreshDialog(()=>step=1);return;
      }
      if(step==1){if(categoryId==null){await showDialog<void>(context:d,builder:(a)=>AlertDialog(title:const Text('বিভাগ নির্বাচন করুন'),content:const Text('পরবর্তী ধাপে যাওয়ার আগে একটি বিভাগ নির্বাচন করুন।'),actions:[FilledButton(onPressed:()=>Navigator.pop(a),child:const Text('ঠিক আছে'))]));return;}refreshDialog(()=>step=2);return;}
      await submit();
     },child:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):Text(step==2?(canPublish?'Publish':'Review-এর জন্য পাঠান'):'পরবর্তী')))
    ]))
   ])));
  }));}finally{_composerRefresh=null;if(saved&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('আপনার লেখা Draft হিসেবে সংরক্ষণ করা হয়েছে।')));}
 }
Future<void> setupPushNotifications() async {
  if(notificationBusy)return;
  if((await store.read(key:'notify_enabled'))=='false'){if(mounted)setState(()=>notificationEnabled=false);return;}
  if(mounted)setState(()=>notificationBusy=true);
  try {
   final messaging=FirebaseMessaging.instance;
   final androidNotifications=localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
   final localGranted=await androidNotifications?.requestNotificationsPermission();
   final permission=await messaging.requestPermission(alert:true,badge:true,sound:true,provisional:false);
   if(permission.authorizationStatus==AuthorizationStatus.denied||localGranted==false){
    if(mounted)setState(()=>notificationStatus='নোটিফিকেশন অনুমতি বন্ধ। ফোনের Settings → Apps → Odhikar Admin → Notifications থেকে Allow করে আবার চেষ্টা করুন।');
    return;
   }
   final token=await messaging.getToken();
   if(token==null||token.isEmpty)throw Exception('Firebase device token পাওয়া যায়নি। Firebase Android configuration পরীক্ষা করুন।');
   final registration=await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':token});
   if(registration['registered']!=true)throw Exception('সার্ভারে device token নিবন্ধন হয়নি।');
   final firebaseReady=registration['firebase']=='configured';
   if(mounted)setState((){
    notificationEnabled=firebaseReady;
    notificationStatus=firebaseReady?'নোটিফিকেশন চালু আছে':'ডিভাইস নিবন্ধিত, কিন্তু সার্ভারের Firebase সেটআপ সম্পূর্ণ নয়।';
   });
   if(!_pushListenersAttached){
    _pushListenersAttached=true;
    messaging.onTokenRefresh.listen((fresh) async {try{await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':fresh});}catch(e){debugPrint('Push token refresh registration failed: $e');}});
    FirebaseMessaging.onMessage.listen((message)async{if((await store.read(key:'notify_enabled'))=='false')return;final title=message.notification?.title??'নতুন নোটিফিকেশন';final messageBody=message.notification?.body??'';final sound=(await store.read(key:'notify_sound'))!='false';final vibration=(await store.read(key:'notify_vibration'))!='false';final channel='odhikar_newsroom_${sound?1:0}_${vibration?1:0}';final details=AndroidNotificationDetails(channel,'Odhikar Newsroom',channelDescription:'নিউজ ডেস্কের জরুরি আপডেট',importance:Importance.max,priority:Priority.high,playSound:sound,enableVibration:vibration);await localNotifications.show(message.hashCode,title,messageBody,NotificationDetails(android:details));});
    FirebaseMessaging.onMessageOpenedApp.listen((message){final url=message.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){launchUrl(uri,mode:LaunchMode.externalApplication);}});
    final initial=await messaging.getInitialMessage();if(initial!=null){final url=initial.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){await launchUrl(uri,mode:LaunchMode.externalApplication);}}
   }
  } catch(e) {
   debugPrint('Push notification setup failed: $e');
   if(mounted)setState(()=>notificationStatus='নোটিফিকেশন চালু হয়নি: ${e.toString().replaceFirst('Exception: ','')}');
  } finally {
   if(mounted)setState(()=>notificationBusy=false);
  }
 }
 Future<void>restoreSelectedImage()async{
  try{
   final saved=await store.read(key:imageStoreKey);
   if(saved!=null&&await File(saved).exists()){imagePath=saved;image=File(saved);if(mounted)setState((){});}
   final lost=await ImagePicker().retrieveLostData();
   if(!lost.isEmpty&&lost.files!=null&&lost.files!.isNotEmpty){
    final recovered=File(lost.files!.first.path);
    if(await recovered.exists()&&mounted){
     WidgetsBinding.instance.addPostFrameCallback((_)async{
      if(!mounted)return;
      try{
       final cropped=await showDialog<File>(context:context,barrierDismissible:false,builder:(_)=>CropEditorDialog(source:recovered));
       if(cropped!=null&&await cropped.exists()){
        await store.write(key:imageStoreKey,value:cropped.path);
        if(mounted){setState((){imagePath=cropped.path;image=cropped;});_composerRefresh?.call();}
       }
      }catch(e){debugPrint('Recovered image crop failed: $e');}
     });
    }
   }
  }catch(e){debugPrint('Image recovery failed: $e');}
 }
@override void dispose(){_autoRefreshTimer?.cancel();WidgetsBinding.instance.removeObserver(this);headline.dispose();subtitle.dispose();imageCaption.dispose();body.dispose();searchController.dispose();super.dispose();}
 Future<void>logout()async{
  final confirm=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(
   title:const Text('লগআউট করতে চান?'),
   content:const Text('আপনি কি এই অ্যাকাউন্ট থেকে লগআউট করতে নিশ্চিত?'),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('না')),
    FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('হ্যাঁ, লগআউট')),
   ],
  ));
  if(confirm!=true||!mounted)return;
  try{await Api.call('/api/portals/$pid/device-token',method:'DELETE').timeout(const Duration(seconds:5));}catch(_){}
  await store.delete(key:'active_portal');
  if(!mounted)return;
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder:(_)=>const Home()),(route)=>false);
 }
 Future<void>refresh({bool silent=false})async{
  if(!mounted||_refreshInProgress)return;
  _refreshInProgress=true;
  if(!silent)setState(()=>loading=true);
  try{
   final results=await Future.wait([
    Api.call('/api/portals/$pid/categories'),
    Api.call('/api/portals/$pid/posts'),
   ]);
   final a=results[0],b=results[1];
   categories=a['categories']??[];
   posts=b['posts']??[];
   counts=Map<String,dynamic>.from(b['counts']??{});
   canPublish=b['canPublish']==true;
   canUpload=widget.portal['platform']=='wordpress'?b['canUpload']==true:true;
   canDelete=b['canDelete']==true;
   error=null;
  }catch(e){error=e.toString();}
  if(mounted)setState(()=>{loading=false,initialLoading=false});
  _refreshInProgress=false;
 }
 Future<void>pick()async{
  try{
   XFile? selected;
   try{
    selected=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:100);
   }catch(e){
    debugPrint('Gallery picker returned with activity error: $e');
   }
   if(selected==null){
    final lost=await ImagePicker().retrieveLostData();
    if(!lost.isEmpty&&lost.files!=null&&lost.files!.isNotEmpty)selected=lost.files!.first;
    if(selected==null&&lost.exception!=null)throw Exception(lost.exception);
   }
   if(selected==null)return;
   final source=File(selected.path);
   if(!await source.exists())throw Exception('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।');
   if(!mounted)return;
   final cropped=await showDialog<File>(
    context:context,
    barrierDismissible:false,
    builder:(_)=>CropEditorDialog(source:source),
   );
   if(cropped==null||!await cropped.exists())return;
   await store.write(key:imageStoreKey,value:cropped.path);
   if(!mounted)return;
   setState((){image=cropped;imagePath=cropped.path;});
   _composerRefresh?.call();
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('ছবি প্রস্তুত। এখন নিউজ পাঠাতে পারবেন।')));
  }catch(e){
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('ছবি নির্বাচন করা যায়নি: $e')));
  }
 }
 Future<void>showResultDialog({required String title,required bool published,String? url})async{
 if(!mounted)return;
 await showDialog<void>(context:context,builder:(d)=>AlertDialog(
  icon:Icon(published?Icons.check_circle:Icons.hourglass_top,color:published?Colors.green:Colors.orange,size:38),
  title:Text(published?'নিউজ প্রকাশিত হয়েছে':'নিউজ পাঠানো হয়েছে'),
  content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(title),
   const SizedBox(height:12),
   Text(published?'নিউজটি অধিকার নিউজ ওয়েবসাইটে প্রকাশিত হয়েছে।':'নিউজটি Pending Review-তে আছে। অনুমোদনের পর প্রকাশিত হবে।'),
   if(published&&url!=null&&url.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:SelectableText(url))
  ]),
  actions:[
   if(published&&url!=null&&url.isNotEmpty)TextButton.icon(onPressed:(){Clipboard.setData(ClipboardData(text:url));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নিউজ লিংক কপি হয়েছে।')));},icon:const Icon(Icons.copy),label:const Text('লিংক কপি')),
   TextButton(onPressed:()=>Navigator.pop(d),child:const Text('বন্ধ করুন')),
   if(published&&url!=null&&url.isNotEmpty)FilledButton(onPressed:()async{final u=Uri.tryParse(url);if(u!=null)await launchUrl(u,mode:LaunchMode.externalApplication);},child:const Text('নিউজ দেখুন'))
  ]));
}
Future<void>submit()async{
 if(sending)return;
 setState(()=>sending=true);
 _composerRefresh?.call();
 try{
  await Future.delayed(const Duration(milliseconds:40));
  if(headline.text.trim().isEmpty)throw Exception('সংবাদের শিরোনাম লিখুন।');
  if(categoryId==null)throw Exception('একটি বিভাগ নির্বাচন করুন।');
  if(body.text.trim().isEmpty)throw Exception('বিস্তারিত সংবাদ লিখুন।');
  final editorHtml=plainTextToHtml(body.text);
  final selected=image??(imagePath==null?null:File(imagePath!));
  if(selected!=null&&!await selected.exists())throw Exception('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।');
  if(selected!=null&&!canUpload)throw Exception('এই অ্যাকাউন্টে ছবি আপলোডের অনুমতি নেই। ছবি ছাড়া নিউজ পাঠাতে পারবেন।');
  final title=headline.text.trim();
  final fields={'title':title,'subtitle':subtitle.text.trim(),'content':editorHtml,'categoryId':(categoryId??0).toString(),'imageCaption':imageCaption.text.trim()};
  final r=selected!=null
   ?await Api.upload('/api/portals/$pid/posts',fields,selected)
   :await Api.call('/api/portals/$pid/posts',method:'POST',body:fields);
  if(!mounted)return;
  final p=Map<String,dynamic>.from(r['post']??{});
  final status=(p['status']??'').toString();
  if(status.isEmpty)throw Exception('সার্ভার থেকে পোস্টের অবস্থা নিশ্চিত করা যায়নি। নিউজ তালিকা Refresh করে যাচাই করুন।');
  headline.clear();subtitle.clear();body.clear();imageCaption.clear();
  await store.delete(key:imageStoreKey);
  await store.delete(key:'news_draft_$pid');
  setState((){image=null;imagePath=null;});
  if(Navigator.of(context).canPop())Navigator.of(context).pop();
  await refresh();
  if(mounted)await showResultDialog(title:title,published:status=='publish',url:p['url']?.toString());
 }catch(e){
  if(mounted){
   final message=e.toString().replaceFirst('Exception: ','');
   await showDialog<void>(context:context,builder:(d)=>AlertDialog(
    icon:const Icon(Icons.error_outline_rounded,color:Colors.redAccent,size:38),
    title:const Text('নিউজ পাঠানো যায়নি'),
    content:Text(message),
    actions:[FilledButton(onPressed:()=>Navigator.pop(d),child:const Text('ঠিক আছে'))],
   ));
  }
 }finally{
  if(mounted){setState(()=>sending=false);_composerRefresh?.call();}
 }
}
Future<void>publishPost(Map<String,dynamic>p)async{
 try{
  final r=await Api.call('/api/portals/$pid/posts/${p['id']}/publish',method:'POST');
  await refresh();
  if(mounted)await showResultDialog(title:(r['post']?['title']??p['title']??'নিউজ').toString(),published:true,url:r['post']?['url']?.toString());
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
}
Future<void>editPost(Map<String,dynamic>p)async{
 final t=TextEditingController(text:(p['title']??'').toString());
 final c=TextEditingController(text:(p['content']??'').toString().replaceAll(RegExp(r'<[^>]*>'),'').replaceAll('&nbsp;',' ').trim());
 String cat=(p['categoryId']??0).toString();
 final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setD)=>AlertDialog(
  title:const Text('নিউজ সম্পাদনা'),
  content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   if((p['imageUrl']??'').toString().startsWith('http'))ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(p['imageUrl'].toString(),width:double.infinity,height:170,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(height:110,width:double.infinity,color:const Color(0xFFEAF1F1),alignment:Alignment.center,child:const Icon(Icons.broken_image_outlined,color:muted)))),
   if(!(p['imageUrl']??'').toString().startsWith('http'))Container(height:90,width:double.infinity,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(12)),alignment:Alignment.center,child:const Text('এই নিউজে কোনো ছবি পাওয়া যায়নি',style:TextStyle(color:muted))),
   Padding(padding:const EdgeInsets.only(top:2,bottom:8),child:Text('প্রেরক: ${[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' ').isNotEmpty?[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' '):(p['authorDisplayName']??'নাম পাওয়া যায়নি')}',style:const TextStyle(color:muted,fontWeight:FontWeight.w600))),
   const SizedBox(height:10),
   TextField(controller:t,decoration:const InputDecoration(labelText:'Headline')),
   const SizedBox(height:12),
   TextField(controller:c,minLines:7,maxLines:12,decoration:const InputDecoration(labelText:'বিস্তারিত সংবাদ')),
   const SizedBox(height:12),
   DropdownButtonFormField<String>(value:cat=='0'?null:cat,decoration:const InputDecoration(labelText:'Category'),items:categories.map((x)=>DropdownMenuItem<String>(value:x['id'].toString(),child:Text(x['name'].toString()))).toList(),onChanged:(v){if(v!=null)setD(()=>cat=v);})
  ]))),
  actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('বাতিল')),if(p['status']=='pending'&&canPublish)TextButton.icon(onPressed:(){Navigator.pop(d,false);publishPost(p);},icon:const Icon(Icons.publish),label:const Text('Publish')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('সংরক্ষণ'))]
 )));
 if(ok!=true){t.dispose();c.dispose();return;}
 try{
  await Api.call('/api/portals/$pid/posts/${p['id']}',method:'PUT',body:{'title':t.text.trim(),'content':c.text.trim(),'categoryId':cat});
  await refresh();
  if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নিউজ আপডেট হয়েছে।')));
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
 t.dispose();c.dispose();
}
 int get publishedCount=>(counts['publish'] as num?)?.toInt()??posts.where((p)=>p['status']=='publish').length;
 int get pendingCount=>(counts['pending'] as num?)?.toInt()??posts.where((p)=>p['status']=='pending').length;
 int get draftCount=>(counts['draft'] as num?)?.toInt()??posts.where((p)=>p['status']=='draft').length;
 String selectedFilter='all';
 final searchController=TextEditingController();
 String searchQuery='';
 bool matchesSearch(Map<String,dynamic> p){final q=searchQuery.trim().toLowerCase();if(q.isEmpty)return true;final author=['authorFirstName','authorLastName','authorDisplayName','author'].map((k)=>(p[k]??'').toString()).join(' ');final values=[p['title'],author,p['categoryName'],p['date'],p['status']].map((x)=>(x??'').toString().toLowerCase());return values.any((x)=>x.contains(q));}
 Widget statCard(String filter,String label,int value,IconData icon,{bool pending=false})=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(15),onTap:()=>setState(()=>selectedFilter=filter),child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:13),decoration:BoxDecoration(color:selectedFilter==filter?const Color(0xFFEAF1F1):Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:selectedFilter==filter?accent:const Color(0xFFECECEF),width:selectedFilter==filter?1.5:1)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,size:19,color:pending?const Color(0xFFE58A20):accent),const SizedBox(height:8),Text(value.toString(),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800,color:Color(0xFF202027))),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:muted,fontWeight:FontWeight.w600))]))));

  List<Map<String,dynamic>> get filteredPosts=>posts.where((raw)=>raw is Map&&(selectedFilter=='all'||raw['status']==selectedFilter)&&matchesSearch(Map<String,dynamic>.from(raw))).map((raw)=>Map<String,dynamic>.from(raw)).toList();
  void selectAllVisible(){setState(()=>selectedPostIds=filteredPosts.map((p)=>p['id'].toString()).toSet());}
  Future<void>bulkAction(String action)async{
   final selected=filteredPosts.where((p)=>selectedPostIds.contains(p['id'].toString())).toList();final chosen=action=='publish'?selected.where((p)=>p['status']=='pending'||p['status']=='draft').toList():selected;if(chosen.isEmpty)return;
   final label=action=='publish'?'প্রকাশ':'Delete';
   final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:Text('${chosen.length}টি নিউজ $label করবেন?'),content:Text(action=='publish'?'নির্বাচিত Pending/Draft নিউজগুলো Publish করা হবে।':'নির্বাচিত নিউজগুলো Trash-এ পাঠানো হবে।'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('বাতিল')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:Text('হ্যাঁ, $label করুন'))]));
   if(ok!=true)return;
   try{final r=await Api.call('/api/portals/$pid/posts/bulk',method:'POST',body:{'action':action,'ids':chosen.map((p)=>p['id'].toString()).toList()});final a=(r['successCount'] as num?)?.toInt()??0;final b=(r['failedCount'] as num?)?.toInt()??0;if(mounted)setState(()=>selectedPostIds.clear());await refresh();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$aটি সম্পন্ন হয়েছে • $bটি ব্যর্থ হয়েছে')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
  }
  Future<void>openSettings()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>SettingsPage(pid:pid)));}
 String status(dynamic s)=>s=='publish'?'প্রকাশিত':s=='pending'?'অনুমোদনের অপেক্ষায়':s=='draft'?'Draft':s=='future'?'Scheduled':s.toString();
 String get roleLabel{final roles=(widget.portal['roles'] as List? ?? const []).map((e)=>e.toString().toLowerCase()).toList();if(roles.contains('administrator'))return 'Administrator';if(roles.contains('editor'))return 'Editor';if(roles.contains('contributor'))return 'Contributor';return roles.isEmpty?'WordPress User':roles.first.replaceAll('_',' ');}
 void copyNewsLink(Map<String,dynamic> p){final url=(p['url']??'').toString();if(url.isEmpty)return;Clipboard.setData(ClipboardData(text:url));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নিউজ লিংক কপি হয়েছে।')));}
 Future<void>removePost(Map<String,dynamic>p)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('নিউজ Delete করবেন?'),content:Text(p['title']??''),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(ok!=true)return;try{await Api.call('/api/portals/$pid/posts/${p['id']}',method:'DELETE');await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 void showDetails(Map<String,dynamic>p)=>showDialog(context:context,builder:(c)=>AlertDialog(title:Row(children:[const Expanded(child:Text('News Details')),IconButton(onPressed:()=>Navigator.pop(c),icon:const Icon(Icons.close))]),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(p['title']??'',style:const TextStyle(fontWeight:FontWeight.bold)),if((p['imageUrl']??'').toString().startsWith('http'))Padding(padding:const EdgeInsets.only(top:10,bottom:10),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(p['imageUrl'].toString(),width:double.infinity,height:190,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(height:110,width:double.infinity,color:const Color(0xFFEAF1F1),alignment:Alignment.center,child:const Icon(Icons.broken_image_outlined,color:muted))))),Padding(padding:const EdgeInsets.only(top:2,bottom:8),child:Text('প্রেরক: ${[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' ').isNotEmpty?[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' '):(p['authorDisplayName']??'নাম পাওয়া যায়নি')}',style:const TextStyle(color:muted,fontWeight:FontWeight.w600))),const SizedBox(height:10),Text('Status: ${status(p['status'])}'),Text('Category: ${p['categoryName']??'—'}'),Text('Date: ${p['date']??'—'}'),const SizedBox(height:12),const Text('সংবাদের বিস্তারিত',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:6),SelectableText((p['content']??'').toString().replaceAll(RegExp(r'<[^>]*>'),' ').replaceAll('&nbsp;',' ').trim()),if((p['imageCaption']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text('ছবির ক্যাপশন: ${p['imageCaption']}')),if(p['status']=='publish'&&p['url']!=null)SelectableText(p['url']),])),actions:[if(p['canEdit']==true)TextButton(onPressed:(){Navigator.pop(c);editPost(p);},child:const Text('Edit')),if(p['status']=='pending'&&canPublish)FilledButton(onPressed:(){Navigator.pop(c);publishPost(p);},child:const Text('Publish')),if(p['status']=='publish'&&p['url']!=null)TextButton(onPressed:()=>Clipboard.setData(ClipboardData(text:p['url'].toString())),child:const Text('Copy Link')),if(p['status']=='publish'&&p['url']!=null)FilledButton(onPressed:()async{final u=Uri.tryParse(p['url'].toString());if(u!=null)await launchUrl(u,mode:LaunchMode.externalApplication);},child:const Text('Open News')),if(p['canDelete']==true)TextButton(onPressed:(){Navigator.pop(c);removePost(p);},child:const Text('Delete'))]));
 @override Widget build(BuildContext c)=>initialLoading?const SplashScreen():Scaffold(appBar:AppBar(title:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text((profile['first_name']??'').toString().trim().isNotEmpty?profile['first_name'].toString().trim():((profile['display_name']??'অধিকার অ্যাডমিন').toString().trim().split(RegExp(r'\\s+')).first),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),Text(roleLabel,style:const TextStyle(fontSize:11,color:accent,fontWeight:FontWeight.w700))]),actions:[IconButton(tooltip:'Settings',onPressed:openSettings,icon:const Icon(Icons.settings_outlined)),IconButton(onPressed:refresh,icon:const Icon(Icons.refresh))]),body:RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.fromLTRB(16,12,16,28),children:[
 Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:18,vertical:19),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright]),borderRadius:BorderRadius.circular(18),boxShadow:[BoxShadow(color:bright.withOpacity(.18),blurRadius:18,offset:const Offset(0,7))]),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('অধিকার নিউজ ডেস্কে স্বাগতম',style:TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w800)),SizedBox(height:5),Text('আপনার নিউজ ডেস্ক, সব সংবাদ এক জায়গায়।',style:TextStyle(color:Colors.white70,fontSize:13))])),
 const SizedBox(height:12),
 const SizedBox(height:13),Row(children:[statCard('publish','প্রকাশিত',publishedCount,Icons.check_circle_outline),const SizedBox(width:8),statCard('pending','পেন্ডিং',pendingCount,Icons.hourglass_empty,pending:true),const SizedBox(width:8),statCard('draft','Draft',draftCount,Icons.drafts_outlined)]),
 const SizedBox(height:18),TextField(controller:searchController,onChanged:(v)=>setState(()=>searchQuery=v),decoration:InputDecoration(hintText:'শিরোনাম, লেখক, তারিখ বা ক্যাটাগরি খুঁজুন',prefixIcon:const Icon(Icons.search),suffixIcon:searchQuery.isEmpty?null:IconButton(onPressed:(){searchController.clear();setState(()=>searchQuery='');},icon:const Icon(Icons.close)),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFE6E9EC))),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFE6E9EC))))),
 const SizedBox(height:18),Row(children:[Expanded(child:Text(selectedFilter=='all'?'সকল নিউজ':selectedFilter=='publish'?'প্রকাশিত নিউজ':selectedFilter=='pending'?'Pending নিউজ':'Draft নিউজ',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),if(selectedFilter!='all')TextButton(onPressed:()=>setState(()=>selectedFilter='all'),child:const Text('সব দেখুন')),TextButton.icon(onPressed:refresh,icon:const Icon(Icons.refresh),label:const Text('রিফ্রেশ'))]),
  if(selectedPostIds.isNotEmpty)Card(color:const Color(0xFFEAF1F1),child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),child:Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:8,runSpacing:6,children:[Text('${selectedPostIds.length}টি নিউজ নির্বাচিত',style:const TextStyle(fontWeight:FontWeight.w700,color:accent)),TextButton(onPressed:()=>setState(()=>selectedPostIds.clear()),child:const Text('বাতিল')),TextButton(onPressed:selectAllVisible,child:const Text('সব নির্বাচন')),if(canPublish&&filteredPosts.any((p)=>selectedPostIds.contains(p['id'].toString())&&(p['status']=='pending'||p['status']=='draft')))FilledButton.icon(onPressed:()=>bulkAction('publish'),icon:const Icon(Icons.publish,size:18),label:const Text('Publish')),if(canDelete)FilledButton.tonalIcon(onPressed:()=>bulkAction('delete'),icon:const Icon(Icons.delete_outline,size:18),label:const Text('Delete'))]))),
if(loading)const Center(child:Padding(padding:EdgeInsets.all(20),child:CircularProgressIndicator())),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(!loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('এখনো কোনো নিউজ পাওয়া যায়নি।',textAlign:TextAlign.center)),if(!loading&&posts.isNotEmpty&&posts.where((raw)=>raw is Map&&(selectedFilter=='all'||raw['status']==selectedFilter)&&matchesSearch(Map<String,dynamic>.from(raw))).isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('আপনার খোঁজের সঙ্গে মিলে এমন কোনো নিউজ পাওয়া যায়নি।',textAlign:TextAlign.center)),
  ...filteredPosts.map((p) {
      final live=p['status']=='publish';
   return Card(
    child:ListTile(
     onLongPress:(){if(!selectedPostIds.contains(p['id'].toString()))setState(()=>selectedPostIds.add(p['id'].toString()));},
     onTap:(){if(selectedPostIds.isNotEmpty){setState((){final id=p['id'].toString();if(selectedPostIds.contains(id)){selectedPostIds.remove(id);}else{selectedPostIds.add(id);}});}else{showDetails(p);}},
     leading:((p['imageUrl']??p['image_url']??p['thumbnail']??'').toString().startsWith('http'))?ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network((p['imageUrl']??p['image_url']??p['thumbnail']).toString(),width:64,height:64,fit:BoxFit.cover,cacheWidth:192,cacheHeight:192,loadingBuilder:(context,child,progress)=>progress==null?child:Container(width:64,height:64,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))),errorBuilder:(_,__,___)=>Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.broken_image_outlined,color:muted)))):Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:Icon(live?Icons.check_circle:Icons.hourglass_top,color:live?Colors.green:Colors.orange)),
     title:Row(children:[if(selectedPostIds.contains(p['id'].toString()))const Padding(padding:EdgeInsets.only(right:6),child:Icon(Icons.check_circle,color:accent,size:20)),Expanded(child:Text(p['title']??'',maxLines:2,overflow:TextOverflow.ellipsis))]),
     subtitle:Text('${status(p['status'])} • ${p['categoryName']??'ক্যাটাগরি নেই'}\n${p['date']??''}'),
     isThreeLine:true,
     trailing:IconButton(
      tooltip:live?'ব্রাউজারে নিউজ খুলুন':'নিউজের বিস্তারিত দেখুন',
      onPressed:()async{
       final url=(p['url']??'').toString();
       if(live&&url.isNotEmpty){
        final uri=Uri.tryParse(url);
        if(uri!=null)await launchUrl(uri,mode:LaunchMode.externalApplication);
       }else{
        showDetails(p);
       }
      },
      icon:Icon(live?Icons.open_in_new_rounded:Icons.chevron_right_rounded,color:accent),
     ),
    ),
   );
  }),
 ])),floatingActionButton:FloatingActionButton(onPressed:openComposer,shape:const CircleBorder(),child:const Icon(Icons.add_rounded,size:30)));
 }


class SettingsPage extends StatefulWidget{
 final String pid;const SettingsPage({super.key,required this.pid});
 @override State<SettingsPage> createState()=>_SettingsPageState();
}
class _SettingsPageState extends State<SettingsPage>{
 bool checkingUsers=true,canManageUsers=false;
 @override void initState(){super.initState();_checkUsersPermission();}
 Future<void> _checkUsersPermission()async{
  try{await Api.call('/api/portals/${widget.pid}/users');canManageUsers=true;}
  catch(_){canManageUsers=false;}
  if(mounted)setState(()=>checkingUsers=false);
 }
 Future<void> _logout(BuildContext context)async{final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Logout করবেন?'),content:const Text('আপনি অ্যাকাউন্ট থেকে বের হয়ে যাবেন।'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('না')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('হ্যাঁ, Logout'))]));if(ok==true){await store.delete(key:'active_portal');if(context.mounted)Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder:(_)=>const Home()),(r)=>false);}}
 Widget _tile(BuildContext c,IconData icon,String title,String subtitle,Widget page)=>Card(child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFEAF1F1),child:Icon(icon,color:accent)),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(subtitle),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>page))));
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Settings')),body:ListView(padding:const EdgeInsets.all(16),children:[
  _tile(context,Icons.person_outline,'Profile','Profile image, first name, last name ও display name',ProfilePage(pid:widget.pid)),
  _tile(context,Icons.lock_outline,'Security','Password পরিবর্তন',SecurityPage(pid:widget.pid)),
  if(checkingUsers)const Card(child:ListTile(leading:SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2)),title:Text('WordPress permission যাচাই হচ্ছে…')))
  else if(canManageUsers)_tile(context,Icons.groups_outlined,'Users','WordPress-এর সব User ও access management',UserAccessPage(pid:widget.pid)),
  _tile(context,Icons.notifications_outlined,'Notification','Notification, sound ও vibration',NotificationSettingsPage(pid:widget.pid)),
  const SizedBox(height:12),Card(child:ListTile(leading:const Icon(Icons.logout,color:Colors.red),title:const Text('Logout',style:TextStyle(color:Colors.red,fontWeight:FontWeight.w700)),onTap:()=>_logout(context))),
 ]));
}
class SecurityPage extends StatefulWidget{final String pid;const SecurityPage({super.key,required this.pid});@override State<SecurityPage>createState()=>_SecurityPageState();}
class _SecurityPageState extends State<SecurityPage>{
 final next=TextEditingController(),confirm=TextEditingController();bool busy=false,hide=true,loading=true;Map<String,dynamic> profile={};
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{try{final r=await Api.call('/api/portals/${widget.pid}/profile');profile=Map<String,dynamic>.from(r['profile']??{});}catch(e){debugPrint('Security profile read failed: $e');}finally{if(mounted)setState(()=>loading=false);}}
 Future<void> _save()async{if(next.text.length<8||next.text!=confirm.text){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে এবং দুই ঘর মিলতে হবে।')));return;}setState(()=>busy=true);try{await Api.call('/api/portals/${widget.pid}/profile',method:'PUT',body:{'first_name':profile['first_name']??'','last_name':profile['last_name']??'','display_name':profile['display_name']??'','new_password':next.text,'avatar_id':0});if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Password পরিবর্তন হয়েছে।')));Navigator.pop(context);}}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>busy=false);}}
 @override void dispose(){next.dispose();confirm.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Security')),body:ListView(padding:const EdgeInsets.all(20),children:[const Text('WordPress account password',style:TextStyle(color:muted)),const SizedBox(height:16),TextField(controller:next,obscureText:hide,decoration:InputDecoration(labelText:'New Password',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),const SizedBox(height:12),TextField(controller:confirm,obscureText:true,decoration:const InputDecoration(labelText:'Confirm New Password')),const SizedBox(height:22),FilledButton(onPressed:busy||loading?null:_save,child:busy?const CircularProgressIndicator(color:Colors.white):const Text('Change Password'))]));
}
class NotificationSettingsPage extends StatefulWidget{final String pid;const NotificationSettingsPage({super.key,required this.pid});@override State<NotificationSettingsPage>createState()=>_NotificationSettingsPageState();}
class _NotificationSettingsPageState extends State<NotificationSettingsPage>{
 bool enabled=true,sound=true,vibration=true,loading=true,phoneTesting=false,pushTesting=false;
 String? testResult;
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{enabled=(await store.read(key:'notify_enabled'))!='false';sound=(await store.read(key:'notify_sound'))!='false';vibration=(await store.read(key:'notify_vibration'))!='false';if(mounted)setState(()=>loading=false);}
 Future<void> _set(String key,bool value)async{await store.write(key:key,value:value.toString());}
 Future<void> _testPhone()async{
  if(phoneTesting)return;setState(()=>phoneTesting=true);
  try{
   final android=localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
   final allowed=await android?.requestNotificationsPermission();
   if(allowed==false)throw Exception('ফোনে Notification permission বন্ধ আছে। Android Settings থেকে চালু করুন।');
   await localNotifications.show(99001,'Odhikar Admin — Phone Test','ফোনের Local Notification কাজ করছে কি না পরীক্ষা করুন।',const NotificationDetails(android:AndroidNotificationDetails('odhikar_newsroom','Odhikar Newsroom',channelDescription:'নিউজ ডেস্কের জরুরি আপডেট',importance:Importance.max,priority:Priority.high,playSound:true,enableVibration:true)));
   if(mounted)setState(()=>testResult='Phone Test পাঠানো হয়েছে। ফোনে নোটিফিকেশন এসেছে কি না দেখুন।');
  }catch(e){if(mounted)setState(()=>testResult='Phone Test ব্যর্থ: ${e.toString().replaceFirst('Exception: ','')}');}
  finally{if(mounted)setState(()=>phoneTesting=false);}
 }
 Future<void> _testFirebase()async{
  if(pushTesting)return;setState(()=>pushTesting=true);
  try{
   await FirebaseMessaging.instance.setAutoInitEnabled(true);
   final permission=await FirebaseMessaging.instance.requestPermission(alert:true,badge:true,sound:true);
   if(permission.authorizationStatus==AuthorizationStatus.denied)throw Exception('ফোনে Notification permission বন্ধ আছে।');
   final token=await FirebaseMessaging.instance.getToken();
   if(token==null||token.isEmpty)throw Exception('এই ফোনের Firebase token পাওয়া যায়নি।');
   await Api.call('/api/portals/${widget.pid}/device-token',method:'POST',body:{'token':token});
   final result=await Api.call('/api/portals/${widget.pid}/notification-test',method:'POST');
   final sent=(result['delivered']??0).toString(),failed=(result['failed']??0).toString();
   if(mounted)setState(()=>testResult='Firebase সার্ভার থেকে পাঠানো হয়েছে: সফল ${sent}, ব্যর্থ ${failed}। ফোনে নোটিফিকেশন এসেছে কি না দেখুন।');
  }catch(e){if(mounted)setState(()=>testResult='Firebase Test ব্যর্থ: ${e.toString().replaceFirst('Exception: ','')}');}
  finally{if(mounted)setState(()=>pushTesting=false);}
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Notification')),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
  SwitchListTile(value:enabled,title:const Text('Notification'),subtitle:const Text('নিউজ ডেস্কের নোটিফিকেশন চালু/বন্ধ'),onChanged:(v)async{setState(()=>enabled=v);await _set('notify_enabled',v);if(v){await FirebaseMessaging.instance.setAutoInitEnabled(true);await FirebaseMessaging.instance.requestPermission(alert:true,badge:true,sound:true);final token=await FirebaseMessaging.instance.getToken();if(token!=null&&token.isNotEmpty){await Api.call('/api/portals/${widget.pid}/device-token',method:'POST',body:{'token':token});}}else{await FirebaseMessaging.instance.setAutoInitEnabled(false);await FirebaseMessaging.instance.deleteToken();}}),
  const Divider(),
  SwitchListTile(value:sound,title:const Text('Sound'),subtitle:const Text('নোটিফিকেশনের শব্দ'),onChanged:(v)async{setState(()=>sound=v);await _set('notify_sound',v);}),
  SwitchListTile(value:vibration,title:const Text('Vibration'),subtitle:const Text('নোটিফিকেশনের ভাইব্রেশন'),onChanged:(v)async{setState(()=>vibration=v);await _set('notify_vibration',v);}),
  const SizedBox(height:18),
  const Text('Notification পরীক্ষা করুন',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),
  const SizedBox(height:8),
  SizedBox(height:48,child:OutlinedButton.icon(onPressed:phoneTesting||pushTesting?null:_testPhone,icon:phoneTesting?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.phone_android),label:Text(phoneTesting?'পরীক্ষা হচ্ছে…':'Phone Test'))),
  const SizedBox(height:10),
  SizedBox(height:48,child:FilledButton.icon(onPressed:phoneTesting||pushTesting?null:_testFirebase,icon:pushTesting?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.cloud_upload_outlined),label:Text(pushTesting?'পাঠানো হচ্ছে…':'Firebase Test'))),
  if(testResult!=null)Padding(padding:const EdgeInsets.only(top:14),child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFFF1F7F7),borderRadius:BorderRadius.circular(12)),child:Text(testResult!,style:const TextStyle(fontSize:13)))),
  const Padding(padding:EdgeInsets.all(12),child:Text('Phone Test শুধু ফোনের Notification ব্যবস্থা পরীক্ষা করে। Firebase Test সার্ভার থেকে এই ফোনে Push Notification পাঠায়। Android-এর শব্দ ও vibration App Notification Settings থেকেও নিয়ন্ত্রণ করা যেতে পারে।',style:TextStyle(color:muted,fontSize:12)))
 ]));
}
class UserAccessPage extends StatefulWidget{final String pid;const UserAccessPage({super.key,required this.pid});@override State<UserAccessPage>createState()=>_UserAccessPageState();}
class _UserAccessPageState extends State<UserAccessPage>{
 List<dynamic> users=[];bool loading=true;String?error;
 @override void initState(){super.initState();load();}
 Future<void>load()async{setState(()=>loading=true);try{final r=await Api.call('/api/portals/${widget.pid}/users');users=r['users']??[];error=null;}catch(e){error=e.toString();}if(mounted)setState(()=>loading=false);}
 Future<void>editUser([Map<String,dynamic>? user])async{
  final username=TextEditingController(text:(user?['username']??'').toString()),first=TextEditingController(text:(user?['first_name']??'').toString()),last=TextEditingController(text:(user?['last_name']??'').toString()),email=TextEditingController(text:(user?['email']??'').toString()),website=TextEditingController(text:(user?['website']??'').toString()),password=TextEditingController();
  String role=user!=null&&(user['roles'] is List)&&(user['roles'] as List).isNotEmpty?(user['roles'] as List).first.toString():'contributor';final key=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setD)=>AlertDialog(title:Text(user==null?'নতুন User':'User Edit'),content:SizedBox(width:440,child:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
   if(user==null)TextFormField(controller:username,decoration:const InputDecoration(labelText:'Username'),validator:(v)=>(v??'').trim().isEmpty?'Username প্রয়োজন':null),
   TextFormField(controller:first,decoration:const InputDecoration(labelText:'First Name')),TextFormField(controller:last,decoration:const InputDecoration(labelText:'Last Name')),
   TextFormField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email'),validator:(v)=>(v??'').contains('@')?null:'সঠিক Email দিন'),
   TextFormField(controller:website,decoration:const InputDecoration(labelText:'Website (ঐচ্ছিক)')),
   TextFormField(controller:password,obscureText:true,decoration:InputDecoration(labelText:user==null?'Password *':'নতুন Password (ঐচ্ছিক)',suffixIcon:IconButton(tooltip:'Password তৈরি করুন',icon:const Icon(Icons.auto_awesome),onPressed:(){const chars='ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789@#%';final rng=Random.secure();password.text=List.generate(16,(_)=>chars[rng.nextInt(chars.length)]).join();})),validator:(v)=>((user==null||(v??'').isNotEmpty)&&(v??'').length<8)?'কমপক্ষে ৮ অক্ষর দিন':null),
   const SizedBox(height:10),DropdownButtonFormField<String>(value:role,decoration:const InputDecoration(labelText:'Role'),items:const [DropdownMenuItem(value:'subscriber',child:Text('Subscriber')),DropdownMenuItem(value:'contributor',child:Text('Contributor')),DropdownMenuItem(value:'editor',child:Text('Editor')),DropdownMenuItem(value:'administrator',child:Text('Administrator'))],onChanged:(v){if(v!=null)setD(()=>role=v);})
  ])))),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('বাতিল')),FilledButton(onPressed:()=>Navigator.pop(d,key.currentState?.validate()==true),child:const Text('সংরক্ষণ'))])));
  if(ok==true){try{final body={'username':username.text.trim(),'first_name':first.text.trim(),'last_name':last.text.trim(),'email':email.text.trim(),'website':website.text.trim(),'password':password.text,'role':role};if(user==null){await Api.call('/api/portals/${widget.pid}/users',method:'POST',body:body);}else{body.remove('username');await Api.call('/api/portals/${widget.pid}/users/${user['id']}',method:'PATCH',body:body);}await load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('User তথ্য সংরক্ষণ হয়েছে।')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
  username.dispose();first.dispose();last.dispose();email.dispose();website.dispose();password.dispose();
 }
 Future<void>deleteUser(Map<String,dynamic> u)async{final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('User Delete করবেন?'),content:Text('${u['display_name']} • ${u['username']}'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('বাতিল')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Delete'))]));if(ok!=true)return;try{await Api.call('/api/portals/${widget.pid}/users/${u['id']}',method:'DELETE');await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Users'),actions:[TextButton.icon(onPressed:()=>editUser(),icon:const Icon(Icons.person_add_alt_1),label:const Text('Add User')),IconButton(onPressed:load,icon:const Icon(Icons.refresh))]),body:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(error!,textAlign:TextAlign.center))):users.isEmpty?const Center(child:Text('কোনো User পাওয়া যায়নি।')):RefreshIndicator(onRefresh:load,child:ListView.builder(padding:const EdgeInsets.all(12),itemCount:users.length,itemBuilder:(context,i){final u=Map<String,dynamic>.from(users[i] as Map);final roles=(u['roles'] as List? ?? const []).join(', ');return Card(child:ListTile(leading:CircleAvatar(backgroundImage:(u['avatar_url']??'').toString().startsWith('http')?NetworkImage(u['avatar_url'].toString()):null,child:(u['avatar_url']??'').toString().isEmpty?const Icon(Icons.person):null),title:Text([u['first_name'],u['last_name']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' ').isNotEmpty?[u['first_name'],u['last_name']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' '):(u['display_name']??u['username']??'').toString(),style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text('${u['email']??''}\nRole: $roles',maxLines:3),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')editUser(u);if(v=='delete')deleteUser(u);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))])));})));
}

class DashedUploadBorder extends CustomPainter{
 @override void paint(Canvas canvas,Size size){
  final paint=Paint()..color=const Color(0xFFC8102E)..style=PaintingStyle.stroke..strokeWidth=1.6;
  const radius=12.0,dash=7.0,gap=5.0;
  final path=Path()..addRRect(RRect.fromRectAndRadius(Offset.zero&size,const Radius.circular(radius)));
  for(final metric in path.computeMetrics()){
   double distance=0;
   while(distance<metric.length){final end=min(distance+dash,metric.length);canvas.drawPath(metric.extractPath(distance,end),paint);distance=end+gap;}
  }
 }
 @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class CropEditorDialog extends StatefulWidget{
 final File source;
 const CropEditorDialog({super.key,required this.source});
 @override State<CropEditorDialog> createState()=>_CropEditorDialogState();
}
class _CropEditorDialogState extends State<CropEditorDialog>{
 final GlobalKey _cropKey=GlobalKey();
 final TransformationController _transform=TransformationController();
 late final Future<Size> _sourceSize;
 bool _saving=false,_positioned=false;
 static const int _outW=1000,_outH=650;
 @override void initState(){super.initState();_sourceSize=_readSourceSize();}
 Future<Size> _readSourceSize()async{
  final codec=await ui.instantiateImageCodec(await widget.source.readAsBytes());
  final frame=await codec.getNextFrame();
  final size=Size(frame.image.width.toDouble(),frame.image.height.toDouble());
  frame.image.dispose();codec.dispose();
  return size;
 }
 @override void dispose(){_transform.dispose();super.dispose();}
 Future<void>_confirm()async{
  if(_saving)return;
  setState(()=>_saving=true);
  try{
   await WidgetsBinding.instance.endOfFrame;
   final boundary=_cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
   if(boundary==null)throw Exception('Crop preview প্রস্তুত হয়নি।');
   final ui.Image shot=await boundary.toImage(pixelRatio:_outW/boundary.size.width);
   final data=await shot.toByteData(format:ui.ImageByteFormat.png);
   shot.dispose();
   if(data==null)throw Exception('ছবি তৈরি করা যায়নি।');
   final decoded=img.decodeImage(data.buffer.asUint8List());
   if(decoded==null)throw Exception('Crop করা ছবি পড়া যাচ্ছে না।');
   final resized=img.copyResize(decoded,width:_outW,height:_outH,interpolation:img.Interpolation.average);
   final output=File('${Directory.systemTemp.path}/odhikar_crop_${DateTime.now().microsecondsSinceEpoch}.jpg');
   await output.writeAsBytes(img.encodeJpg(resized,quality:84),flush:true);
   if(await output.length()>5*1024*1024)throw Exception('ছবির সাইজ ৫ MB-এর বেশি। অন্য ছবি বা কম রেজল্যুশনের ছবি ব্যবহার করুন।');
   if(mounted)Navigator.of(context).pop(output);
  }catch(e){
   if(mounted){setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('ছবি তৈরি করা যায়নি: $e')));}
  }
 }
 @override Widget build(BuildContext context){
  final width=min(520.0,MediaQuery.of(context).size.width-64);
  final height=width*(_outH/_outW);
  return Dialog(
   insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:24),
   child:Padding(
    padding:const EdgeInsets.all(16),
    child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     const Text('ছবির অংশ নির্বাচন করুন',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
     const SizedBox(height:6),
     const Text('ছবি আঙুল দিয়ে সরিয়ে পছন্দের জায়গায় রাখুন। দুই আঙুল দিয়ে Zoom করুন।',style:TextStyle(color:muted,fontSize:13)),
     const SizedBox(height:14),
     Center(child:FutureBuilder<Size>(
      future:_sourceSize,
      builder:(context,snapshot){
       if(!snapshot.hasData)return SizedBox(width:width,height:height,child:const Center(child:CircularProgressIndicator()));
       final sourceSize=snapshot.data!;
       final cover=max(width/sourceSize.width,height/sourceSize.height);
       final childW=sourceSize.width*cover,childH=sourceSize.height*cover;
       if(!_positioned){
        _positioned=true;
        WidgetsBinding.instance.addPostFrameCallback((_){
         if(mounted)_transform.value=Matrix4.translationValues((width-childW)/2,(height-childH)/2,0);
        });
       }
       return RepaintBoundary(
        key:_cropKey,
        child:ClipRect(
         child:SizedBox(
          width:width,height:height,
          child:InteractiveViewer(
           transformationController:_transform,
           minScale:1,maxScale:5,
           boundaryMargin:EdgeInsets.zero,
           constrained:false,
           panEnabled:true,scaleEnabled:true,
           clipBehavior:Clip.hardEdge,
           child:SizedBox(width:childW,height:childH,child:Image.file(widget.source,width:childW,height:childH,fit:BoxFit.fill,filterQuality:FilterQuality.high)),
          ),
         ),
        ),
       );
      },
     )),
     const SizedBox(height:8),
     const Text('ফ্রেমের বাইরের অংশ বাদ যাবে • ১০০০ × ৬৫০ px',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12)),
     const SizedBox(height:14),
     Row(children:[
      Expanded(child:OutlinedButton.icon(onPressed:_saving?null:(){_transform.value=Matrix4.identity();_positioned=false;setState((){});},icon:const Icon(Icons.refresh),label:const Text('Reset'))),
      const SizedBox(width:10),
      Expanded(child:FilledButton.icon(onPressed:_saving?null:_confirm,icon:_saving?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.check),label:Text(_saving?'তৈরি হচ্ছে':'Confirm'))),
     ]),
    ]),
   ),
  );
 }
}


class AvatarCropDialog extends StatefulWidget{
 final File source;
 const AvatarCropDialog({super.key,required this.source});
 @override State<AvatarCropDialog> createState()=>_AvatarCropDialogState();
}
class _AvatarCropDialogState extends State<AvatarCropDialog>{
 final GlobalKey _cropKey=GlobalKey();
 final TransformationController _transform=TransformationController();
 late final Future<Size> _sourceSize;
 bool _saving=false,_positioned=false;
 static const double _size=300;
 @override void initState(){super.initState();_sourceSize=_readSize();}
 Future<Size> _readSize()async{
  final codec=await ui.instantiateImageCodec(await widget.source.readAsBytes());
  final frame=await codec.getNextFrame();
  final size=Size(frame.image.width.toDouble(),frame.image.height.toDouble());
  frame.image.dispose();codec.dispose();return size;
 }
 @override void dispose(){_transform.dispose();super.dispose();}
 Future<void> _save()async{
  if(_saving)return;setState(()=>_saving=true);
  try{
   await WidgetsBinding.instance.endOfFrame;
   final boundary=_cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
   if(boundary==null)throw Exception('Crop preview প্রস্তুত হয়নি।');
   final shot=await boundary.toImage(pixelRatio:512/_size);
   final data=await shot.toByteData(format:ui.ImageByteFormat.png);shot.dispose();
   if(data==null)throw Exception('ছবি তৈরি করা যায়নি।');
   final decoded=img.decodeImage(data.buffer.asUint8List());
   if(decoded==null)throw Exception('ছবি পড়া যাচ্ছে না।');
   final square=img.copyResizeCropSquare(decoded,size:512,interpolation:img.Interpolation.average);
   final bytes=img.encodeJpg(square,quality:90);
   final out=File('${Directory.systemTemp.path}/odhikar_avatar_${DateTime.now().microsecondsSinceEpoch}.jpg');
   await out.writeAsBytes(bytes,flush:true);
   if(mounted)Navigator.pop(context,out);
  }catch(e){if(mounted){setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Crop করা যায়নি: $e')));}}
 }
 @override Widget build(BuildContext context)=>Dialog(
  insetPadding:const EdgeInsets.all(18),
  child:Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[
   const Text('প্রোফাইল ছবি ঠিক করুন',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
   const SizedBox(height:14),
   FutureBuilder<Size>(future:_sourceSize,builder:(context,snapshot){
    if(!snapshot.hasData)return const SizedBox(width:_size,height:_size,child:Center(child:CircularProgressIndicator()));
    final source=snapshot.data!;
    final cover=max(_size/source.width,_size/source.height);
    final childW=source.width*cover,childH=source.height*cover;
    if(!_positioned){_positioned=true;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_transform.value=Matrix4.translationValues((_size-childW)/2,(_size-childH)/2,0);});}
    return ClipOval(child:SizedBox(width:_size,height:_size,child:RepaintBoundary(key:_cropKey,child:ClipRect(child:InteractiveViewer(
     transformationController:_transform,minScale:1,maxScale:5,boundaryMargin:EdgeInsets.zero,constrained:false,panEnabled:true,scaleEnabled:true,clipBehavior:Clip.hardEdge,
     child:SizedBox(width:childW,height:childH,child:Image.file(widget.source,width:childW,height:childH,fit:BoxFit.fill,filterQuality:FilterQuality.high)),
    )))));
   }),
   const SizedBox(height:10),
   const Text('ছবিটি টেনে অবস্থান ঠিক করুন, দুই আঙুলে Zoom করুন।',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12)),
   const SizedBox(height:16),
   Row(children:[
    Expanded(child:OutlinedButton(onPressed:_saving?null:()=>Navigator.pop(context),child:const Text('বাতিল'))),
    const SizedBox(width:10),
    Expanded(child:FilledButton(onPressed:_saving?null:_save,child:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('ছবি ব্যবহার করুন'))),
   ]),
  ])),
 );
}

class ProfilePage extends StatefulWidget{final String pid;const ProfilePage({super.key,required this.pid});@override State<ProfilePage>createState()=>_ProfilePageState();}
class _ProfilePageState extends State<ProfilePage>{
 Map<String,dynamic> data={};final first=TextEditingController(),last=TextEditingController();String?display;File?avatar;bool loading=true,saving=false;List<String>options=[];
 @override void initState(){super.initState();load();}
 Future<void>load()async{try{final r=await Api.call('/api/portals/${widget.pid}/profile');data=Map<String,dynamic>.from(r['profile']??{});first.text=(data['first_name']??'').toString();last.text=(data['last_name']??'').toString();options=(data['display_name_options'] as List? ?? const []).map((x)=>x.toString()).toSet().toList();display=(data['display_name']??(options.isNotEmpty?options.first:'')).toString();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>loading=false);}
 Future<void>pickAvatar()async{
  try{
   final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:100);
   if(x==null||!mounted)return;
   final cropped=await showDialog<File>(context:context,barrierDismissible:false,builder:(_)=>AvatarCropDialog(source:File(x.path)));
   if(cropped!=null&&await cropped.exists()&&mounted)setState(()=>avatar=cropped);
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('ছবি নির্বাচন করা যায়নি: $e')));}
 }
 Future<void>save()async{if(display==null||display!.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Display name নির্বাচন করুন।')));return;}setState(()=>saving=true);try{int avatarId=0;if(avatar!=null){final up=await Api.upload('/api/portals/${widget.pid}/profile/avatar',{},avatar!);avatarId=int.tryParse((up['avatar_id']??0).toString())??0;}await Api.call('/api/portals/${widget.pid}/profile',method:'PUT',body:{'first_name':first.text.trim(),'last_name':last.text.trim(),'display_name':display,'new_password':'','avatar_id':avatarId});if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('প্রোফাইল আপডেট হয়েছে।')));Navigator.pop(context);}}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>saving=false);}}
 @override void dispose(){first.dispose();last.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('প্রোফাইল')),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(20),children:[
 Center(child:GestureDetector(onTap:pickAvatar,child:CircleAvatar(radius:48,backgroundColor:accent,backgroundImage:avatar!=null?FileImage(avatar!):(data['avatar_url']??'').toString().startsWith('http')?NetworkImage(data['avatar_url'].toString()):null,child:avatar==null&&(data['avatar_url']??'').toString().isEmpty?const Icon(Icons.add_a_photo,size:32,color:Colors.white):null))),const SizedBox(height:8),const Center(child:Text('WordPress অ্যাকাউন্টের সঙ্গে সংযুক্ত প্রোফাইল')),if((data['email']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:5),child:Center(child:Text(data['email'].toString(),style:const TextStyle(color:muted)))),const SizedBox(height:8),const Center(child:Text('প্রোফাইল ছবি পরিবর্তন করতে ছবিতে চাপ দিন')),const SizedBox(height:22),
 TextField(controller:first,decoration:const InputDecoration(labelText:'First Name')),const SizedBox(height:12),TextField(controller:last,decoration:const InputDecoration(labelText:'Last Name')),const SizedBox(height:12),
 DropdownButtonFormField<String>(value:display,decoration:const InputDecoration(labelText:'Display name publicly as'),items:options.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>display=v)),const SizedBox(height:20),
 
 SizedBox(height:52,child:FilledButton(onPressed:saving?null:save,child:saving?const CircularProgressIndicator(color:Colors.white):const Text('পরিবর্তন সংরক্ষণ')))
 ]));
}
