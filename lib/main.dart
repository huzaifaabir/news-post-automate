import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); await Firebase.initializeApp(); runApp(const App()); }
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
  try{final u=Uri.parse(api+path);if(method=='POST'){r=await http.post(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else if(method=='DELETE'){r=await http.delete(u,headers:h).timeout(const Duration(seconds:45));}else if(method=='PUT'){r=await http.put(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else{r=await http.get(u,headers:h).timeout(const Duration(seconds:45));}}
  catch(_){throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করুন।');}
  Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}
  if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']?.toString()??('Request failed: '+r.statusCode.toString()));
  return d;
 }
}

String richBodyToHtml(String source) {
  String escapeHtml(String value) => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;').replaceAll("'", '&#039;');
  String inline(String value) {
    var text = escapeHtml(value);
    text = text.replaceAllMapped(RegExp(r'\[\[NPA_IMAGE:(https?://[^\]]+)\]\]'), (m) => '<img src="\${m[1]}" alt="" style="max-width:100%;height:auto;" />');
    text = text.replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => '<strong>\${m[1]}</strong>');
    text = text.replaceAllMapped(RegExp(r'(?<!\*)\*([^*\n]+)\*(?!\*)'), (m) => '<em>\${m[1]}</em>');
    return text;
  }
  final output = <String>[];
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  var quote = <String>[];
  void flushQuote() { if (quote.isNotEmpty) { output.add('<blockquote>\${quote.map((line) => '<p>\${inline(line)}</p>').join()}</blockquote>'); quote = []; } }
  for (final raw in lines) {
    final line = raw.trimRight();
    if (line.trim().startsWith('>')) { quote.add(line.trim().replaceFirst(RegExp(r'^>\s?'), '')); }
    else { flushQuote(); if (line.trim().isEmpty) { output.add(''); } else if (RegExp(r'^\[\[NPA_IMAGE:https?://[^\]]+\]\]
 const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'Odhikar Admin',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.light,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.light(primary:accent,secondary:bright,surface:panel),useMaterial3:true,textTheme:const TextTheme(titleLarge:TextStyle(fontWeight:FontWeight.w800,letterSpacing:-.3),titleMedium:TextStyle(fontWeight:FontWeight.w700),bodyMedium:TextStyle(height:1.4)),visualDensity:VisualDensity.standard,pageTransitionsTheme:PageTransitionsTheme(builders:{TargetPlatform.android:FadeUpwardsPageTransitionsBuilder(),TargetPlatform.iOS:FadeUpwardsPageTransitionsBuilder()}),appBarTheme:const AppBarTheme(backgroundColor:Colors.white,foregroundColor:Color(0xFF202027),surfaceTintColor:Colors.white,elevation:0),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(16)),side:BorderSide(color:Color(0xFFECECEF)))),floatingActionButtonTheme:const FloatingActionButtonThemeData(backgroundColor:accent,foregroundColor:Colors.white),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Color(0xFFF5F5F6),labelStyle:const TextStyle(color:Color(0xFF62626B)),hintStyle:const TextStyle(color:Color(0xFF9999A1)),border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFFE4E4E8))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:accent,width:1.5)))),home:const Gate());
}
class Gate extends StatefulWidget{const Gate({super.key});@override State<Gate>createState()=>_GateState();}
class _GateState extends State<Gate>{
 bool ready=false;Map<String,dynamic>? savedPortal;Map<String,dynamic>? initialData;
 @override void initState(){super.initState();init();}
 Future<void>init()async{
  final started=DateTime.now();
  try{
   final values=await Future.wait([store.read(key:'installation_id'),store.read(key:'active_portal')]);
   var id=values[0];
   if(id==null){final r=Random.secure();id=List.generate(32,(_)=>r.nextInt(16).toRadixString(16)).join();await store.write(key:'installation_id',value:id);}
   Api.installationId=id;
   final saved=values[1];
   if(saved!=null){try{savedPortal=Map<String,dynamic>.from(jsonDecode(saved) as Map);}catch(e){debugPrint('Saved portal cache invalid: $e');await store.delete(key:'active_portal');}}
   if(savedPortal!=null){
    final pid=(savedPortal!['id']??savedPortal!['_id']).toString();
    try{
     final results=await Future.wait([Api.call('/api/portals/$pid/categories'),Api.call('/api/portals/$pid/posts')]).timeout(const Duration(seconds:24));
     initialData={'categories':results[0]['categories']??[],'posts':results[1]['posts']??[],'counts':results[1]['counts']??{},'canPublish':results[1]['canPublish']==true,'canUpload':results[1]['canUpload']==true,'canDelete':results[1]['canDelete']==true};
    }catch(e){debugPrint('Splash news preload failed: $e');}
   }
  }catch(e){debugPrint('Local session restore failed: $e');}
  final elapsed=DateTime.now().difference(started);
  if(elapsed< const Duration(milliseconds:2200)){await Future.delayed(const Duration(milliseconds:2200)-elapsed);}
  if(mounted)setState(()=>ready=true);
 }
 @override Widget build(BuildContext c)=>!ready?const SplashScreen():savedPortal!=null?Workspace(key:const ValueKey('workspace'),portal:savedPortal!,initialData:initialData):const Home();
}
class SplashScreen extends StatefulWidget{const SplashScreen({super.key});@override State<SplashScreen>createState()=>_SplashScreenState();}
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin{
 late final AnimationController controller;
 @override void initState(){super.initState();controller=AnimationController(vsync:this,duration:const Duration(milliseconds:1500))..repeat(reverse:true);}
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(body:Container(width:double.infinity,height:double.infinity,decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright])),child:Center(child:AnimatedBuilder(animation:controller,builder:(context,child){final t=Curves.easeInOut.transform(controller.value);return Opacity(opacity:.78+.22*t,child:Transform.scale(scale:.94+.06*t,child:child));},child:Container(width:118,height:118,padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(30),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.13),blurRadius:28,offset:const Offset(0,12))]),child:Image.asset('assets/logo white.png',fit:BoxFit.contain))))));
}
class Home extends StatefulWidget{const Home({super.key});@override State<Home>createState()=>_HomeState();}
class _HomeState extends State<Home>{
 final email=TextEditingController(),password=TextEditingController();
 bool hide=true,busy=false,remember=false;String?error;
 @override void initState(){super.initState();restoreLogin();}
 Future<void>restoreLogin()async{try{final values=await Future.wait([store.read(key:'saved_login_email'),store.read(key:'saved_login_password')]);if(values[0]!=null&&values[1]!=null&&mounted){email.text=values[0]!;password.text=values[1]!;setState(()=>remember=true);}}catch(e){debugPrint('Saved login restore failed: $e');}}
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
   await Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>Workspace(portal:portal)));
  }catch(e){if(mounted)setState(()=>error=e.toString().replaceFirst('Exception: ','').replaceAll('WordPress Connector login failed (HTTP 401):','ইমেইল অথবা পাসওয়ার্ড সঠিক নয়:'));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:750),curve:Curves.easeOutCubic,builder:(context,value,child)=>Opacity(opacity:value,child:Transform.translate(offset:Offset(0,22*(1-value)),child:child)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const SizedBox(height:20),
  Center(child:Container(width:112,height:112,padding:const EdgeInsets.all(14),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright]),borderRadius:BorderRadius.circular(28),boxShadow:[BoxShadow(color:bright.withOpacity(.22),blurRadius:24,offset:const Offset(0,10))]),child:Image.asset('assets/logo white.png',fit:BoxFit.contain))),
  const SizedBox(height:22),
  const Text('অধিকার অ্যাডমিন',textAlign:TextAlign.center,style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,color:Color(0xFF202027))),
  const SizedBox(height:7),
  const Text('নিউজ পাঠাতে আপনার ওয়েবসাইট অ্যাকাউন্ট দিয়ে লগইন করুন',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:14)),
  const SizedBox(height:34),
  const Text('ইমেইল',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  TextField(controller:email,keyboardType:TextInputType.emailAddress,autocorrect:false,decoration:const InputDecoration(hintText:'আপনার ওয়েবসাইটের ইমেইল')),
  const SizedBox(height:18),
  const Text('পাসওয়ার্ড',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  TextField(controller:password,obscureText:hide,decoration:InputDecoration(hintText:'ওয়েবসাইটের পাসওয়ার্ড',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),
  CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,controlAffinity:ListTileControlAffinity.leading,value:remember,onChanged:busy?null:(v)=>setState(()=>remember=v??false),title:const Text('এই ডিভাইসে ইমেইল ও পাসওয়ার্ড সংরক্ষণ করুন',style:TextStyle(fontSize:13,color:muted))),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:13))),
  const SizedBox(height:24),
  SizedBox(height:52,child:FilledButton(onPressed:busy?null:login,child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2)):const Text('লগইন করুন',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)))),
  const SizedBox(height:20),
  const Text('ODHIKAR.NEWS  •  SECURE ADMIN ACCESS',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12))
 ])))))));
}
class Workspace extends StatefulWidget{final Map<String,dynamic> portal;final Map<String,dynamic>? initialData;const Workspace({super.key,required this.portal,this.initialData});@override State<Workspace>createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace>{
 final form=GlobalKey<FormState>(),headline=TextEditingController(),subtitle=TextEditingController(),body=TextEditingController(),imageCaption=TextEditingController();
 List<dynamic>categories=[],posts=[];Map<String,dynamic> profile={},counts={};String?categoryId;File?image;String?imagePath;bool loading=true,sending=false,canPublish=false,canUpload=true,canDelete=false;String?error;VoidCallback? _composerRefresh;
 String get pid=>(widget.portal['id']??widget.portal['_id']).toString();
 String get imageStoreKey=>'selected_news_image_$pid';
 @override void initState(){super.initState();restoreSelectedImage();if(widget.initialData!=null){final d=widget.initialData!;categories=d['categories']??[];posts=d['posts']??[];counts=Map<String,dynamic>.from(d['counts']??{});canPublish=d['canPublish']==true;canUpload=d['canUpload']==true;canDelete=d['canDelete']==true;loading=false;}else{refresh();}loadProfile();setupPushNotifications();}
 Future<void> loadProfile()async{try{final r=await Api.call('/api/portals/$pid/profile');if(mounted)setState(()=>profile=Map<String,dynamic>.from(r['profile']??{}));}catch(e){debugPrint('Profile load failed: $e');}}
 Future<void> openProfile()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>ProfilePage(pid:pid)));await loadProfile();}
 Future<void> openComposer()async{
  categoryId=null;
  try{
   await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setDialogState){
    _composerRefresh=()=>setDialogState((){});
    return Dialog(insetPadding:const EdgeInsets.all(14),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520,maxHeight:850),child:SingleChildScrollView(padding:const EdgeInsets.all(18),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
     Row(children:[const Expanded(child:Text('নতুন নিউজ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(onPressed:()=>Navigator.pop(d),icon:const Icon(Icons.close))]),
     const SizedBox(height:8),Text(canPublish?'এই অ্যাকাউন্টের পোস্ট Publish হবে।':'এই অ্যাকাউন্টের পোস্ট Pending Review হবে।',style:const TextStyle(color:muted)),const SizedBox(height:14),
     TextFormField(controller:headline,decoration:const InputDecoration(labelText:'Headline *'),validator:(v)=>v==null||v.trim().isEmpty?'Headline লিখুন':null),const SizedBox(height:12),
     TextFormField(controller:subtitle,decoration:const InputDecoration(labelText:'Sub-headline (Optional)')),const SizedBox(height:12),

     Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF1F3F4), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE1E5E6))), child: Row(children: [
       IconButton(tooltip: 'Bold', visualDensity: VisualDensity.compact, onPressed: () => formatBody('bold'), icon: const Icon(Icons.format_bold, size: 22)),
       IconButton(tooltip: 'Italic', visualDensity: VisualDensity.compact, onPressed: () => formatBody('italic'), icon: const Icon(Icons.format_italic, size: 22)),
       IconButton(tooltip: 'Quotation', visualDensity: VisualDensity.compact, onPressed: () => formatBody('quote'), icon: const Icon(Icons.format_quote, size: 22)),
       const SizedBox(width: 4), Container(width: 1, height: 25, color: const Color(0xFFD4DADD)),
       IconButton(tooltip: 'লেখার মধ্যে ছবি যোগ করুন', visualDensity: VisualDensity.compact, onPressed: sending || !canUpload ? null : insertInlineImage, icon: const Icon(Icons.image_outlined, size: 21)),
       const Spacer(), const Text('লেখা সাজান', style: TextStyle(color: muted, fontSize: 11)),
      ]),
     ),
     TextFormField(controller:body,minLines:6,maxLines:12,decoration:const InputDecoration(labelText:'বিস্তারিত সংবাদ *',alignLabelWithHint:true),validator:(v)=>v==null||v.trim().isEmpty?'বিস্তারিত সংবাদ লিখুন':null),const SizedBox(height:12),
     DropdownButtonFormField<String>(value:categoryId,decoration:const InputDecoration(labelText:'Category *'),items:categories.map((x)=>DropdownMenuItem<String>(value:x['id'].toString(),child:Text(x['name'].toString()))).toList(),validator:(v)=>v==null?'Category নির্বাচন করুন':null,onChanged:(v)=>setDialogState(()=>categoryId=v)),const SizedBox(height:14),
     const Text('থাম্বনেইল ছবি',style:TextStyle(fontWeight:FontWeight.w700,fontSize:14)),const SizedBox(height:8),
     GestureDetector(onTap:canUpload?pick:null,child:CustomPaint(painter:DashedUploadBorder(),child:Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFFFFBFB),borderRadius:BorderRadius.circular(12)),child:image!=null?Column(children:[ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.file(image!,width:double.infinity,height:155,fit:BoxFit.cover)),const SizedBox(height:10),Row(children:[const Expanded(child:Text('ছবি নির্বাচন করা হয়েছে',style:TextStyle(fontWeight:FontWeight.w600,color:accent))),TextButton.icon(onPressed:canUpload?pick:null,icon:const Icon(Icons.refresh,size:17),label:const Text('পরিবর্তন')),TextButton.icon(onPressed:()async{await store.delete(key:imageStoreKey);if(mounted){setState((){image=null;imagePath=null;});setDialogState((){});}},icon:const Icon(Icons.delete_outline,size:17),label:const Text('মুছুন'))])]):Column(children:[Container(width:48,height:48,decoration:BoxDecoration(color:const Color(0xFFFFE9EC),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.cloud_upload_rounded,color:Color(0xFFC8102E),size:29)),const SizedBox(height:10),const Text('ছবি নির্বাচন করতে এখানে ট্যাপ করুন',textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:4),const Text('JPG, PNG, WEBP, GIF • সর্বোচ্চ ৫ MB',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:4),const Text('ছবি নির্বাচন করে পছন্দমতো Crop করতে পারবেন',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:11))])))),
     const SizedBox(height:12),
     TextFormField(controller:imageCaption,decoration:const InputDecoration(labelText:'Image Caption (ঐচ্ছিক)')),
     const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:sending?null:submit,icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator()):const Icon(Icons.send),label:Text(sending?'পাঠানো হচ্ছে...':(canPublish?'Publish করুন':'Review-এর জন্য পাঠান'))))
    ])))));
   }));
  }finally{_composerRefresh=null;}
 }
Future<void> setupPushNotifications() async {
  try {
   final messaging=FirebaseMessaging.instance;
   await messaging.requestPermission(alert:true,badge:true,sound:true);
   final token=await messaging.getToken();
   if(token!=null&&token.isNotEmpty){await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':token});}
   messaging.onTokenRefresh.listen((fresh) async {try{await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':fresh});}catch(_){}});
   FirebaseMessaging.onMessage.listen((message){if(mounted){final title=message.notification?.title??'নতুন নোটিফিকেশন';final body=message.notification?.body??'';ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(body.isEmpty?title:'$title: $body')));}});
   FirebaseMessaging.onMessageOpenedApp.listen((message){final url=message.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){launchUrl(uri,mode:LaunchMode.externalApplication);}});
   final initial=await messaging.getInitialMessage();if(initial!=null){final url=initial.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){await launchUrl(uri,mode:LaunchMode.externalApplication);}}
  } catch(e) { debugPrint('Push notification setup failed: $e'); }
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
@override void dispose(){headline.dispose();subtitle.dispose();body.dispose();imageCaption.dispose();super.dispose();}
 Future<void>logout()async{
  try{await Api.call('/api/portals/$pid/device-token',method:'DELETE');}catch(_){}
  await store.delete(key:'active_portal');
  if(!mounted)return;
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder:(_)=>const Home()),(route)=>false);
 }
 Future<void>refresh()async{
  if(!mounted)return;
  setState(()=>loading=true);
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
  if(mounted)setState(()=>loading=false);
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
 if(!form.currentState!.validate())return;
 final selected=image??(imagePath==null?null:File(imagePath!));
 if(selected!=null&&!await selected.exists()){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।')));return;}
 if(selected!=null&&!canUpload){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('এই অ্যাকাউন্টে ছবি আপলোডের অনুমতি নেই। ছবি ছাড়া Post করতে পারবেন।')));return;}
 setState(()=>sending=true);_composerRefresh?.call();
 try{
  final title=headline.text.trim();
  final fields={'title':title,'subtitle':subtitle.text.trim(),'content':richBodyToHtml(body.text.trim()),'categoryId':(categoryId??0).toString(),'imageCaption':imageCaption.text.trim()};
  final r=selected!=null?await Api.upload('/api/portals/$pid/posts',fields,selected):await Api.call('/api/portals/$pid/posts',method:'POST',body:fields);
  headline.clear();subtitle.clear();body.clear();imageCaption.clear();await store.delete(key:imageStoreKey);setState((){image=null;imagePath=null;});
  if(mounted&&Navigator.of(context).canPop())Navigator.of(context).pop();
  await refresh();
  if(mounted){final p=Map<String,dynamic>.from(r['post']??{});await showResultDialog(title:title,published:p['status']=='publish',url:p['url']?.toString());}
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
 finally{if(mounted){setState(()=>sending=false);_composerRefresh?.call();}}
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
 Widget statCard(String filter,String label,int value,IconData icon,{bool pending=false})=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(15),onTap:()=>setState(()=>selectedFilter=filter),child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:13),decoration:BoxDecoration(color:selectedFilter==filter?const Color(0xFFEAF1F1):Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:selectedFilter==filter?accent:const Color(0xFFECECEF),width:selectedFilter==filter?1.5:1)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,size:19,color:pending?const Color(0xFFE58A20):accent),const SizedBox(height:8),Text(value.toString(),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800,color:Color(0xFF202027))),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:muted,fontWeight:FontWeight.w600))]))));

 String status(dynamic s)=>s=='publish'?'প্রকাশিত':s=='pending'?'অনুমোদনের অপেক্ষায়':s=='draft'?'Draft':s=='future'?'Scheduled':s.toString();
 String get roleLabel{final roles=(widget.portal['roles'] as List? ?? const []).map((e)=>e.toString().toLowerCase()).toList();if(roles.contains('administrator'))return 'Administrator';if(roles.contains('editor'))return 'Editor';if(roles.contains('contributor'))return 'Contributor';return roles.isEmpty?'WordPress User':roles.first.replaceAll('_',' ');}
 void copyNewsLink(Map<String,dynamic> p){final url=(p['url']??'').toString();if(url.isEmpty)return;Clipboard.setData(ClipboardData(text:url));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নিউজ লিংক কপি হয়েছে।')));}
 Future<void>removePost(Map<String,dynamic>p)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('নিউজ Delete করবেন?'),content:Text(p['title']??''),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(ok!=true)return;try{await Api.call('/api/portals/$pid/posts/${p['id']}',method:'DELETE');await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 void showDetails(Map<String,dynamic>p)=>showDialog(context:context,builder:(c)=>AlertDialog(title:Row(children:[const Expanded(child:Text('News Details')),IconButton(onPressed:()=>Navigator.pop(c),icon:const Icon(Icons.close))]),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(p['title']??'',style:const TextStyle(fontWeight:FontWeight.bold)),if((p['imageUrl']??'').toString().startsWith('http'))Padding(padding:const EdgeInsets.only(top:10,bottom:10),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(p['imageUrl'].toString(),width:double.infinity,height:190,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(height:110,width:double.infinity,color:const Color(0xFFEAF1F1),alignment:Alignment.center,child:const Icon(Icons.broken_image_outlined,color:muted))))),Padding(padding:const EdgeInsets.only(top:2,bottom:8),child:Text('প্রেরক: ${[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' ').isNotEmpty?[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' '):(p['authorDisplayName']??'নাম পাওয়া যায়নি')}',style:const TextStyle(color:muted,fontWeight:FontWeight.w600))),const SizedBox(height:10),Text('Status: ${status(p['status'])}'),Text('Category: ${p['categoryName']??'—'}'),Text('Date: ${p['date']??'—'}'),const SizedBox(height:12),const Text('সংবাদের বিস্তারিত',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:6),SelectableText((p['content']??'').toString().replaceAll(RegExp(r'<[^>]*>'),' ').replaceAll('&nbsp;',' ').trim()),if((p['imageCaption']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text('ছবির ক্যাপশন: ${p['imageCaption']}')),if(p['status']=='publish'&&p['url']!=null)SelectableText(p['url']),])),actions:[if(p['canEdit']==true)TextButton(onPressed:(){Navigator.pop(c);editPost(p);},child:const Text('Edit')),if(p['status']=='pending'&&canPublish)FilledButton(onPressed:(){Navigator.pop(c);publishPost(p);},child:const Text('Publish')),if(p['status']=='publish'&&p['url']!=null)TextButton(onPressed:()=>Clipboard.setData(ClipboardData(text:p['url'].toString())),child:const Text('Copy Link')),if(p['status']=='publish'&&p['url']!=null)FilledButton(onPressed:()async{final u=Uri.tryParse(p['url'].toString());if(u!=null)await launchUrl(u,mode:LaunchMode.externalApplication);},child:const Text('Open News')),if(p['canDelete']==true)TextButton(onPressed:(){Navigator.pop(c);removePost(p);},child:const Text('Delete'))]));
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text((profile['first_name']??'').toString().trim().isNotEmpty?profile['first_name'].toString().trim():((profile['display_name']??'অধিকার অ্যাডমিন').toString().trim().split(RegExp(r'\\s+')).first),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),Text(roleLabel,style:const TextStyle(fontSize:11,color:accent,fontWeight:FontWeight.w700))]),actions:[IconButton(tooltip:'প্রোফাইল',onPressed:openProfile,icon:CircleAvatar(radius:15,backgroundColor:accent,backgroundImage:(profile['avatar_url']??'').toString().startsWith('http')?NetworkImage(profile['avatar_url'].toString()):null,child:(profile['avatar_url']??'').toString().isEmpty?const Icon(Icons.person,color:Colors.white,size:18):null)),IconButton(onPressed:refresh,icon:const Icon(Icons.refresh)),IconButton(tooltip:'লগআউট',onPressed:logout,icon:const Icon(Icons.logout_rounded))]),body:RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.fromLTRB(16,12,16,28),children:[
 const SizedBox(height:13),Row(children:[statCard('publish','প্রকাশিত',publishedCount,Icons.check_circle_outline),const SizedBox(width:8),statCard('pending','পেন্ডিং',pendingCount,Icons.hourglass_empty,pending:true),const SizedBox(width:8),statCard('draft','Draft',draftCount,Icons.drafts_outlined)]),
 const SizedBox(height:22),Row(children:[Expanded(child:Text(selectedFilter=='all'?'সকল নিউজ':selectedFilter=='publish'?'প্রকাশিত নিউজ':selectedFilter=='pending'?'Pending নিউজ':'Draft নিউজ',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),if(selectedFilter!='all')TextButton(onPressed:()=>setState(()=>selectedFilter='all'),child:const Text('সব দেখুন')),TextButton.icon(onPressed:refresh,icon:const Icon(Icons.refresh),label:const Text('রিফ্রেশ'))]),
 if(loading)const Center(child:Padding(padding:EdgeInsets.all(20),child:CircularProgressIndicator())),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(!loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('এখনো কোনো নিউজ পাওয়া যায়নি।',textAlign:TextAlign.center)),
  ...posts.where((raw)=>selectedFilter=='all'||(raw is Map&&raw['status']==selectedFilter)).map((raw) {
   final p=Map<String,dynamic>.from(raw);
   final live=p['status']=='publish';
   return Card(
    child:ListTile(
     onTap:()=>showDetails(p),
     leading:((p['imageUrl']??p['image_url']??p['thumbnail']??'').toString().startsWith('http'))?ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network((p['imageUrl']??p['image_url']??p['thumbnail']).toString(),width:64,height:64,fit:BoxFit.cover,cacheWidth:192,cacheHeight:192,loadingBuilder:(context,child,progress)=>progress==null?child:Container(width:64,height:64,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))),errorBuilder:(_,__,___)=>Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.broken_image_outlined,color:muted)))):Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:Icon(live?Icons.check_circle:Icons.hourglass_top,color:live?Colors.green:Colors.orange)),
     title:Text(p['title']??''),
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

class ProfilePage extends StatefulWidget{final String pid;const ProfilePage({super.key,required this.pid});@override State<ProfilePage>createState()=>_ProfilePageState();}
class _ProfilePageState extends State<ProfilePage>{
 Map<String,dynamic> data={};final first=TextEditingController(),last=TextEditingController(),password=TextEditingController();String?display;File?avatar;bool loading=true,saving=false,hide=true;List<String>options=[];
 @override void initState(){super.initState();load();}
 Future<void>load()async{try{final r=await Api.call('/api/portals/${widget.pid}/profile');data=Map<String,dynamic>.from(r['profile']??{});first.text=(data['first_name']??'').toString();last.text=(data['last_name']??'').toString();options=(data['display_name_options'] as List? ?? const []).map((x)=>x.toString()).toSet().toList();display=(data['display_name']??(options.isNotEmpty?options.first:'')).toString();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>loading=false);}
 Future<void>pickAvatar()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85);if(x!=null&&mounted)setState(()=>avatar=File(x.path));}
 Future<void>save()async{if(display==null||display!.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Display name নির্বাচন করুন।')));return;}if(password.text.isNotEmpty&&password.text.length<8){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে।')));return;}setState(()=>saving=true);try{int avatarId=0;if(avatar!=null){final up=await Api.upload('/api/portals/${widget.pid}/profile/avatar',{},avatar!);avatarId=int.tryParse((up['avatar_id']??0).toString())??0;}await Api.call('/api/portals/${widget.pid}/profile',method:'PUT',body:{'first_name':first.text.trim(),'last_name':last.text.trim(),'display_name':display,'new_password':password.text,'avatar_id':avatarId});if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('প্রোফাইল আপডেট হয়েছে।')));Navigator.pop(context);}}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>saving=false);}}
 @override void dispose(){first.dispose();last.dispose();password.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('প্রোফাইল')),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(20),children:[
 Center(child:GestureDetector(onTap:pickAvatar,child:CircleAvatar(radius:48,backgroundColor:accent,backgroundImage:avatar!=null?FileImage(avatar!):(data['avatar_url']??'').toString().startsWith('http')?NetworkImage(data['avatar_url'].toString()):null,child:avatar==null&&(data['avatar_url']??'').toString().isEmpty?const Icon(Icons.add_a_photo,size:32,color:Colors.white):null))),const SizedBox(height:8),const Center(child:Text('WordPress অ্যাকাউন্টের সঙ্গে সংযুক্ত প্রোফাইল')),if((data['email']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:5),child:Center(child:Text(data['email'].toString(),style:const TextStyle(color:muted)))),const SizedBox(height:8),const Center(child:Text('প্রোফাইল ছবি পরিবর্তন করতে ছবিতে চাপ দিন')),const SizedBox(height:22),
 TextField(controller:first,decoration:const InputDecoration(labelText:'First Name')),const SizedBox(height:12),TextField(controller:last,decoration:const InputDecoration(labelText:'Last Name')),const SizedBox(height:12),
 DropdownButtonFormField<String>(value:display,decoration:const InputDecoration(labelText:'Display name publicly as'),items:options.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>display=v)),const SizedBox(height:20),
 const Text('New Password',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),TextField(controller:password,obscureText:hide,decoration:InputDecoration(hintText:'নতুন পাসওয়ার্ড (ঐচ্ছিক)',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),const SizedBox(height:22),
 SizedBox(height:52,child:FilledButton(onPressed:saving?null:save,child:saving?const CircularProgressIndicator(color:Colors.white):const Text('পরিবর্তন সংরক্ষণ')))
 ]));
}
).hasMatch(line.trim())) { output.add(inline(line.trim())); } else { output.add('<p>\${inline(line)}</p>'); } }
  }
  flushQuote();
  return output.join('\n');
}

class App extends StatelessWidget{
 const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'Odhikar Admin',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.light,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.light(primary:accent,secondary:bright,surface:panel),useMaterial3:true,textTheme:const TextTheme(titleLarge:TextStyle(fontWeight:FontWeight.w800,letterSpacing:-.3),titleMedium:TextStyle(fontWeight:FontWeight.w700),bodyMedium:TextStyle(height:1.4)),visualDensity:VisualDensity.standard,pageTransitionsTheme:PageTransitionsTheme(builders:{TargetPlatform.android:FadeUpwardsPageTransitionsBuilder(),TargetPlatform.iOS:FadeUpwardsPageTransitionsBuilder()}),appBarTheme:const AppBarTheme(backgroundColor:Colors.white,foregroundColor:Color(0xFF202027),surfaceTintColor:Colors.white,elevation:0),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(16)),side:BorderSide(color:Color(0xFFECECEF)))),floatingActionButtonTheme:const FloatingActionButtonThemeData(backgroundColor:accent,foregroundColor:Colors.white),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Color(0xFFF5F5F6),labelStyle:const TextStyle(color:Color(0xFF62626B)),hintStyle:const TextStyle(color:Color(0xFF9999A1)),border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFFE4E4E8))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:accent,width:1.5)))),home:const Gate());
}
class Gate extends StatefulWidget{const Gate({super.key});@override State<Gate>createState()=>_GateState();}
class _GateState extends State<Gate>{
 bool ready=false;Map<String,dynamic>? savedPortal;Map<String,dynamic>? initialData;
 @override void initState(){super.initState();init();}
 Future<void>init()async{
  final started=DateTime.now();
  try{
   final values=await Future.wait([store.read(key:'installation_id'),store.read(key:'active_portal')]);
   var id=values[0];
   if(id==null){final r=Random.secure();id=List.generate(32,(_)=>r.nextInt(16).toRadixString(16)).join();await store.write(key:'installation_id',value:id);}
   Api.installationId=id;
   final saved=values[1];
   if(saved!=null){try{savedPortal=Map<String,dynamic>.from(jsonDecode(saved) as Map);}catch(e){debugPrint('Saved portal cache invalid: $e');await store.delete(key:'active_portal');}}
   if(savedPortal!=null){
    final pid=(savedPortal!['id']??savedPortal!['_id']).toString();
    try{
     final results=await Future.wait([Api.call('/api/portals/$pid/categories'),Api.call('/api/portals/$pid/posts')]).timeout(const Duration(seconds:24));
     initialData={'categories':results[0]['categories']??[],'posts':results[1]['posts']??[],'counts':results[1]['counts']??{},'canPublish':results[1]['canPublish']==true,'canUpload':results[1]['canUpload']==true,'canDelete':results[1]['canDelete']==true};
    }catch(e){debugPrint('Splash news preload failed: $e');}
   }
  }catch(e){debugPrint('Local session restore failed: $e');}
  final elapsed=DateTime.now().difference(started);
  if(elapsed< const Duration(milliseconds:2200)){await Future.delayed(const Duration(milliseconds:2200)-elapsed);}
  if(mounted)setState(()=>ready=true);
 }
 @override Widget build(BuildContext c)=>!ready?const SplashScreen():savedPortal!=null?Workspace(key:const ValueKey('workspace'),portal:savedPortal!,initialData:initialData):const Home();
}
class SplashScreen extends StatefulWidget{const SplashScreen({super.key});@override State<SplashScreen>createState()=>_SplashScreenState();}
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin{
 late final AnimationController controller;
 @override void initState(){super.initState();controller=AnimationController(vsync:this,duration:const Duration(milliseconds:1500))..repeat(reverse:true);}
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(body:Container(width:double.infinity,height:double.infinity,decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright])),child:Center(child:AnimatedBuilder(animation:controller,builder:(context,child){final t=Curves.easeInOut.transform(controller.value);return Opacity(opacity:.78+.22*t,child:Transform.scale(scale:.94+.06*t,child:child));},child:Container(width:118,height:118,padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(30),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.13),blurRadius:28,offset:const Offset(0,12))]),child:Image.asset('assets/logo white.png',fit:BoxFit.contain))))));
}
class Home extends StatefulWidget{const Home({super.key});@override State<Home>createState()=>_HomeState();}
class _HomeState extends State<Home>{
 final email=TextEditingController(),password=TextEditingController();
 bool hide=true,busy=false,remember=false;String?error;
 @override void initState(){super.initState();restoreLogin();}
 Future<void>restoreLogin()async{try{final values=await Future.wait([store.read(key:'saved_login_email'),store.read(key:'saved_login_password')]);if(values[0]!=null&&values[1]!=null&&mounted){email.text=values[0]!;password.text=values[1]!;setState(()=>remember=true);}}catch(e){debugPrint('Saved login restore failed: $e');}}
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
   await Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>Workspace(portal:portal)));
  }catch(e){if(mounted)setState(()=>error=e.toString().replaceFirst('Exception: ','').replaceAll('WordPress Connector login failed (HTTP 401):','ইমেইল অথবা পাসওয়ার্ড সঠিক নয়:'));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:TweenAnimationBuilder<double>(tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:750),curve:Curves.easeOutCubic,builder:(context,value,child)=>Opacity(opacity:value,child:Transform.translate(offset:Offset(0,22*(1-value)),child:child)),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const SizedBox(height:20),
  Center(child:Container(width:112,height:112,padding:const EdgeInsets.all(14),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[accent,bright]),borderRadius:BorderRadius.circular(28),boxShadow:[BoxShadow(color:bright.withOpacity(.22),blurRadius:24,offset:const Offset(0,10))]),child:Image.asset('assets/logo white.png',fit:BoxFit.contain))),
  const SizedBox(height:22),
  const Text('অধিকার অ্যাডমিন',textAlign:TextAlign.center,style:TextStyle(fontSize:29,fontWeight:FontWeight.w800,color:Color(0xFF202027))),
  const SizedBox(height:7),
  const Text('নিউজ পাঠাতে আপনার ওয়েবসাইট অ্যাকাউন্ট দিয়ে লগইন করুন',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:14)),
  const SizedBox(height:34),
  const Text('ইমেইল',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  TextField(controller:email,keyboardType:TextInputType.emailAddress,autocorrect:false,decoration:const InputDecoration(hintText:'আপনার ওয়েবসাইটের ইমেইল')),
  const SizedBox(height:18),
  const Text('পাসওয়ার্ড',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
  TextField(controller:password,obscureText:hide,decoration:InputDecoration(hintText:'ওয়েবসাইটের পাসওয়ার্ড',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),
  CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,controlAffinity:ListTileControlAffinity.leading,value:remember,onChanged:busy?null:(v)=>setState(()=>remember=v??false),title:const Text('এই ডিভাইসে ইমেইল ও পাসওয়ার্ড সংরক্ষণ করুন',style:TextStyle(fontSize:13,color:muted))),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:8),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:13))),
  const SizedBox(height:24),
  SizedBox(height:52,child:FilledButton(onPressed:busy?null:login,child:busy?const SizedBox(width:22,height:22,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2)):const Text('লগইন করুন',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold)))),
  const SizedBox(height:20),
  const Text('ODHIKAR.NEWS  •  SECURE ADMIN ACCESS',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12))
 ])))))));
}
class Workspace extends StatefulWidget{final Map<String,dynamic> portal;final Map<String,dynamic>? initialData;const Workspace({super.key,required this.portal,this.initialData});@override State<Workspace>createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace>{
 final form=GlobalKey<FormState>(),headline=TextEditingController(),subtitle=TextEditingController(),body=TextEditingController(),imageCaption=TextEditingController();
 List<dynamic>categories=[],posts=[];Map<String,dynamic> profile={},counts={};String?categoryId;File?image;String?imagePath;bool loading=true,sending=false,canPublish=false,canUpload=true,canDelete=false;String?error;VoidCallback? _composerRefresh;
 String get pid=>(widget.portal['id']??widget.portal['_id']).toString();
 String get imageStoreKey=>'selected_news_image_$pid';
 @override void initState(){super.initState();restoreSelectedImage();if(widget.initialData!=null){final d=widget.initialData!;categories=d['categories']??[];posts=d['posts']??[];counts=Map<String,dynamic>.from(d['counts']??{});canPublish=d['canPublish']==true;canUpload=d['canUpload']==true;canDelete=d['canDelete']==true;loading=false;}else{refresh();}loadProfile();setupPushNotifications();}
 Future<void> loadProfile()async{try{final r=await Api.call('/api/portals/$pid/profile');if(mounted)setState(()=>profile=Map<String,dynamic>.from(r['profile']??{}));}catch(e){debugPrint('Profile load failed: $e');}}
 Future<void> openProfile()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>ProfilePage(pid:pid)));await loadProfile();}
 Future<void> openComposer()async{
  categoryId=null;
  try{
   await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setDialogState){
    _composerRefresh=()=>setDialogState((){});
    return Dialog(insetPadding:const EdgeInsets.all(14),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520,maxHeight:850),child:SingleChildScrollView(padding:const EdgeInsets.all(18),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
     Row(children:[const Expanded(child:Text('নতুন নিউজ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),IconButton(onPressed:()=>Navigator.pop(d),icon:const Icon(Icons.close))]),
     const SizedBox(height:8),Text(canPublish?'এই অ্যাকাউন্টের পোস্ট Publish হবে।':'এই অ্যাকাউন্টের পোস্ট Pending Review হবে।',style:const TextStyle(color:muted)),const SizedBox(height:14),
     TextFormField(controller:headline,decoration:const InputDecoration(labelText:'Headline *'),validator:(v)=>v==null||v.trim().isEmpty?'Headline লিখুন':null),const SizedBox(height:12),
     TextFormField(controller:subtitle,decoration:const InputDecoration(labelText:'Sub-headline (Optional)')),const SizedBox(height:12),
     TextFormField(controller:body,minLines:6,maxLines:12,decoration:const InputDecoration(labelText:'বিস্তারিত সংবাদ *',alignLabelWithHint:true),validator:(v)=>v==null||v.trim().isEmpty?'বিস্তারিত সংবাদ লিখুন':null),const SizedBox(height:12),
     DropdownButtonFormField<String>(value:categoryId,decoration:const InputDecoration(labelText:'Category *'),items:categories.map((x)=>DropdownMenuItem<String>(value:x['id'].toString(),child:Text(x['name'].toString()))).toList(),validator:(v)=>v==null?'Category নির্বাচন করুন':null,onChanged:(v)=>setDialogState(()=>categoryId=v)),const SizedBox(height:14),
     const Text('থাম্বনেইল ছবি',style:TextStyle(fontWeight:FontWeight.w700,fontSize:14)),const SizedBox(height:8),
     GestureDetector(onTap:canUpload?pick:null,child:CustomPaint(painter:DashedUploadBorder(),child:Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFFFFBFB),borderRadius:BorderRadius.circular(12)),child:image!=null?Column(children:[ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.file(image!,width:double.infinity,height:155,fit:BoxFit.cover)),const SizedBox(height:10),Row(children:[const Expanded(child:Text('ছবি নির্বাচন করা হয়েছে',style:TextStyle(fontWeight:FontWeight.w600,color:accent))),TextButton.icon(onPressed:canUpload?pick:null,icon:const Icon(Icons.refresh,size:17),label:const Text('পরিবর্তন')),TextButton.icon(onPressed:()async{await store.delete(key:imageStoreKey);if(mounted){setState((){image=null;imagePath=null;});setDialogState((){});}},icon:const Icon(Icons.delete_outline,size:17),label:const Text('মুছুন'))])]):Column(children:[Container(width:48,height:48,decoration:BoxDecoration(color:const Color(0xFFFFE9EC),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.cloud_upload_rounded,color:Color(0xFFC8102E),size:29)),const SizedBox(height:10),const Text('ছবি নির্বাচন করতে এখানে ট্যাপ করুন',textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:4),const Text('JPG, PNG, WEBP, GIF • সর্বোচ্চ ৫ MB',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:4),const Text('ছবি নির্বাচন করে পছন্দমতো Crop করতে পারবেন',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:11))])))),
     const SizedBox(height:12),
     TextFormField(controller:imageCaption,decoration:const InputDecoration(labelText:'Image Caption (ঐচ্ছিক)')),
     const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:sending?null:submit,icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator()):const Icon(Icons.send),label:Text(sending?'পাঠানো হচ্ছে...':(canPublish?'Publish করুন':'Review-এর জন্য পাঠান'))))
    ])))));
   }));
  }finally{_composerRefresh=null;}
 }
Future<void> setupPushNotifications() async {
  try {
   final messaging=FirebaseMessaging.instance;
   await messaging.requestPermission(alert:true,badge:true,sound:true);
   final token=await messaging.getToken();
   if(token!=null&&token.isNotEmpty){await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':token});}
   messaging.onTokenRefresh.listen((fresh) async {try{await Api.call('/api/portals/$pid/device-token',method:'POST',body:{'token':fresh});}catch(_){}});
   FirebaseMessaging.onMessage.listen((message){if(mounted){final title=message.notification?.title??'নতুন নোটিফিকেশন';final body=message.notification?.body??'';ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(body.isEmpty?title:'$title: $body')));}});
   FirebaseMessaging.onMessageOpenedApp.listen((message){final url=message.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){launchUrl(uri,mode:LaunchMode.externalApplication);}});
   final initial=await messaging.getInitialMessage();if(initial!=null){final url=initial.data['url']?.toString()??'';final uri=Uri.tryParse(url);if(uri!=null&&uri.hasScheme){await launchUrl(uri,mode:LaunchMode.externalApplication);}}
  } catch(e) { debugPrint('Push notification setup failed: $e'); }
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
@override void dispose(){headline.dispose();subtitle.dispose();body.dispose();imageCaption.dispose();super.dispose();}
 Future<void>logout()async{
  try{await Api.call('/api/portals/$pid/device-token',method:'DELETE');}catch(_){}
  await store.delete(key:'active_portal');
  if(!mounted)return;
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder:(_)=>const Home()),(route)=>false);
 }
 Future<void>refresh()async{
  if(!mounted)return;
  setState(()=>loading=true);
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
  if(mounted)setState(()=>loading=false);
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
 if(!form.currentState!.validate())return;
 final selected=image??(imagePath==null?null:File(imagePath!));
 if(selected!=null&&!await selected.exists()){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।')));return;}
 if(selected!=null&&!canUpload){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('এই অ্যাকাউন্টে ছবি আপলোডের অনুমতি নেই। ছবি ছাড়া Post করতে পারবেন।')));return;}
 setState(()=>sending=true);_composerRefresh?.call();
 try{
  final title=headline.text.trim();
  final fields={'title':title,'subtitle':subtitle.text.trim(),'content':body.text.trim(),'categoryId':(categoryId??0).toString(),'imageCaption':imageCaption.text.trim()};
  final r=selected!=null?await Api.upload('/api/portals/$pid/posts',fields,selected):await Api.call('/api/portals/$pid/posts',method:'POST',body:fields);
  headline.clear();subtitle.clear();body.clear();imageCaption.clear();await store.delete(key:imageStoreKey);setState((){image=null;imagePath=null;});
  if(mounted&&Navigator.of(context).canPop())Navigator.of(context).pop();
  await refresh();
  if(mounted){final p=Map<String,dynamic>.from(r['post']??{});await showResultDialog(title:title,published:p['status']=='publish',url:p['url']?.toString());}
 }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
 finally{if(mounted){setState(()=>sending=false);_composerRefresh?.call();}}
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
 Widget statCard(String filter,String label,int value,IconData icon,{bool pending=false})=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(15),onTap:()=>setState(()=>selectedFilter=filter),child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:13),decoration:BoxDecoration(color:selectedFilter==filter?const Color(0xFFEAF1F1):Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:selectedFilter==filter?accent:const Color(0xFFECECEF),width:selectedFilter==filter?1.5:1)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,size:19,color:pending?const Color(0xFFE58A20):accent),const SizedBox(height:8),Text(value.toString(),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800,color:Color(0xFF202027))),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:muted,fontWeight:FontWeight.w600))]))));

 String status(dynamic s)=>s=='publish'?'প্রকাশিত':s=='pending'?'অনুমোদনের অপেক্ষায়':s=='draft'?'Draft':s=='future'?'Scheduled':s.toString();
 String get roleLabel{final roles=(widget.portal['roles'] as List? ?? const []).map((e)=>e.toString().toLowerCase()).toList();if(roles.contains('administrator'))return 'Administrator';if(roles.contains('editor'))return 'Editor';if(roles.contains('contributor'))return 'Contributor';return roles.isEmpty?'WordPress User':roles.first.replaceAll('_',' ');}
 void copyNewsLink(Map<String,dynamic> p){final url=(p['url']??'').toString();if(url.isEmpty)return;Clipboard.setData(ClipboardData(text:url));ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নিউজ লিংক কপি হয়েছে।')));}
 Future<void>removePost(Map<String,dynamic>p)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('নিউজ Delete করবেন?'),content:Text(p['title']??''),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(ok!=true)return;try{await Api.call('/api/portals/$pid/posts/${p['id']}',method:'DELETE');await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 void showDetails(Map<String,dynamic>p)=>showDialog(context:context,builder:(c)=>AlertDialog(title:Row(children:[const Expanded(child:Text('News Details')),IconButton(onPressed:()=>Navigator.pop(c),icon:const Icon(Icons.close))]),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(p['title']??'',style:const TextStyle(fontWeight:FontWeight.bold)),if((p['imageUrl']??'').toString().startsWith('http'))Padding(padding:const EdgeInsets.only(top:10,bottom:10),child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(p['imageUrl'].toString(),width:double.infinity,height:190,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(height:110,width:double.infinity,color:const Color(0xFFEAF1F1),alignment:Alignment.center,child:const Icon(Icons.broken_image_outlined,color:muted))))),Padding(padding:const EdgeInsets.only(top:2,bottom:8),child:Text('প্রেরক: ${[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' ').isNotEmpty?[p['authorFirstName'],p['authorLastName']].where((x)=>x!=null&&x.toString().trim().isNotEmpty).join(' '):(p['authorDisplayName']??'নাম পাওয়া যায়নি')}',style:const TextStyle(color:muted,fontWeight:FontWeight.w600))),const SizedBox(height:10),Text('Status: ${status(p['status'])}'),Text('Category: ${p['categoryName']??'—'}'),Text('Date: ${p['date']??'—'}'),const SizedBox(height:12),const Text('সংবাদের বিস্তারিত',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:6),SelectableText((p['content']??'').toString().replaceAll(RegExp(r'<[^>]*>'),' ').replaceAll('&nbsp;',' ').trim()),if((p['imageCaption']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text('ছবির ক্যাপশন: ${p['imageCaption']}')),if(p['status']=='publish'&&p['url']!=null)SelectableText(p['url']),])),actions:[if(p['canEdit']==true)TextButton(onPressed:(){Navigator.pop(c);editPost(p);},child:const Text('Edit')),if(p['status']=='pending'&&canPublish)FilledButton(onPressed:(){Navigator.pop(c);publishPost(p);},child:const Text('Publish')),if(p['status']=='publish'&&p['url']!=null)TextButton(onPressed:()=>Clipboard.setData(ClipboardData(text:p['url'].toString())),child:const Text('Copy Link')),if(p['status']=='publish'&&p['url']!=null)FilledButton(onPressed:()async{final u=Uri.tryParse(p['url'].toString());if(u!=null)await launchUrl(u,mode:LaunchMode.externalApplication);},child:const Text('Open News')),if(p['canDelete']==true)TextButton(onPressed:(){Navigator.pop(c);removePost(p);},child:const Text('Delete'))]));
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text((profile['first_name']??'').toString().trim().isNotEmpty?profile['first_name'].toString().trim():((profile['display_name']??'অধিকার অ্যাডমিন').toString().trim().split(RegExp(r'\\s+')).first),style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800)),Text(roleLabel,style:const TextStyle(fontSize:11,color:accent,fontWeight:FontWeight.w700))]),actions:[IconButton(tooltip:'প্রোফাইল',onPressed:openProfile,icon:CircleAvatar(radius:15,backgroundColor:accent,backgroundImage:(profile['avatar_url']??'').toString().startsWith('http')?NetworkImage(profile['avatar_url'].toString()):null,child:(profile['avatar_url']??'').toString().isEmpty?const Icon(Icons.person,color:Colors.white,size:18):null)),IconButton(onPressed:refresh,icon:const Icon(Icons.refresh)),IconButton(tooltip:'লগআউট',onPressed:logout,icon:const Icon(Icons.logout_rounded))]),body:RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.fromLTRB(16,12,16,28),children:[
 const SizedBox(height:13),Row(children:[statCard('publish','প্রকাশিত',publishedCount,Icons.check_circle_outline),const SizedBox(width:8),statCard('pending','পেন্ডিং',pendingCount,Icons.hourglass_empty,pending:true),const SizedBox(width:8),statCard('draft','Draft',draftCount,Icons.drafts_outlined)]),
 const SizedBox(height:22),Row(children:[Expanded(child:Text(selectedFilter=='all'?'সকল নিউজ':selectedFilter=='publish'?'প্রকাশিত নিউজ':selectedFilter=='pending'?'Pending নিউজ':'Draft নিউজ',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),if(selectedFilter!='all')TextButton(onPressed:()=>setState(()=>selectedFilter='all'),child:const Text('সব দেখুন')),TextButton.icon(onPressed:refresh,icon:const Icon(Icons.refresh),label:const Text('রিফ্রেশ'))]),
 if(loading)const Center(child:Padding(padding:EdgeInsets.all(20),child:CircularProgressIndicator())),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(!loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('এখনো কোনো নিউজ পাওয়া যায়নি।',textAlign:TextAlign.center)),
  ...posts.where((raw)=>selectedFilter=='all'||(raw is Map&&raw['status']==selectedFilter)).map((raw) {
   final p=Map<String,dynamic>.from(raw);
   final live=p['status']=='publish';
   return Card(
    child:ListTile(
     onTap:()=>showDetails(p),
     leading:((p['imageUrl']??p['image_url']??p['thumbnail']??'').toString().startsWith('http'))?ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network((p['imageUrl']??p['image_url']??p['thumbnail']).toString(),width:64,height:64,fit:BoxFit.cover,cacheWidth:192,cacheHeight:192,loadingBuilder:(context,child,progress)=>progress==null?child:Container(width:64,height:64,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))),errorBuilder:(_,__,___)=>Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.broken_image_outlined,color:muted)))):Container(width:64,height:64,decoration:BoxDecoration(color:const Color(0xFFEAF1F1),borderRadius:BorderRadius.circular(8)),child:Icon(live?Icons.check_circle:Icons.hourglass_top,color:live?Colors.green:Colors.orange)),
     title:Text(p['title']??''),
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

class ProfilePage extends StatefulWidget{final String pid;const ProfilePage({super.key,required this.pid});@override State<ProfilePage>createState()=>_ProfilePageState();}
class _ProfilePageState extends State<ProfilePage>{
 Map<String,dynamic> data={};final first=TextEditingController(),last=TextEditingController(),password=TextEditingController();String?display;File?avatar;bool loading=true,saving=false,hide=true;List<String>options=[];
 @override void initState(){super.initState();load();}
 Future<void>load()async{try{final r=await Api.call('/api/portals/${widget.pid}/profile');data=Map<String,dynamic>.from(r['profile']??{});first.text=(data['first_name']??'').toString();last.text=(data['last_name']??'').toString();options=(data['display_name_options'] as List? ?? const []).map((x)=>x.toString()).toSet().toList();display=(data['display_name']??(options.isNotEmpty?options.first:'')).toString();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>loading=false);}
 Future<void>pickAvatar()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85);if(x!=null&&mounted)setState(()=>avatar=File(x.path));}
 Future<void>save()async{if(display==null||display!.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Display name নির্বাচন করুন।')));return;}if(password.text.isNotEmpty&&password.text.length<8){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে।')));return;}setState(()=>saving=true);try{int avatarId=0;if(avatar!=null){final up=await Api.upload('/api/portals/${widget.pid}/profile/avatar',{},avatar!);avatarId=int.tryParse((up['avatar_id']??0).toString())??0;}await Api.call('/api/portals/${widget.pid}/profile',method:'PUT',body:{'first_name':first.text.trim(),'last_name':last.text.trim(),'display_name':display,'new_password':password.text,'avatar_id':avatarId});if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('প্রোফাইল আপডেট হয়েছে।')));Navigator.pop(context);}}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>saving=false);}}
 @override void dispose(){first.dispose();last.dispose();password.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('প্রোফাইল')),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(20),children:[
 Center(child:GestureDetector(onTap:pickAvatar,child:CircleAvatar(radius:48,backgroundColor:accent,backgroundImage:avatar!=null?FileImage(avatar!):(data['avatar_url']??'').toString().startsWith('http')?NetworkImage(data['avatar_url'].toString()):null,child:avatar==null&&(data['avatar_url']??'').toString().isEmpty?const Icon(Icons.add_a_photo,size:32,color:Colors.white):null))),const SizedBox(height:8),const Center(child:Text('WordPress অ্যাকাউন্টের সঙ্গে সংযুক্ত প্রোফাইল')),if((data['email']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:5),child:Center(child:Text(data['email'].toString(),style:const TextStyle(color:muted)))),const SizedBox(height:8),const Center(child:Text('প্রোফাইল ছবি পরিবর্তন করতে ছবিতে চাপ দিন')),const SizedBox(height:22),
 TextField(controller:first,decoration:const InputDecoration(labelText:'First Name')),const SizedBox(height:12),TextField(controller:last,decoration:const InputDecoration(labelText:'Last Name')),const SizedBox(height:12),
 DropdownButtonFormField<String>(value:display,decoration:const InputDecoration(labelText:'Display name publicly as'),items:options.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>setState(()=>display=v)),const SizedBox(height:20),
 const Text('New Password',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),TextField(controller:password,obscureText:hide,decoration:InputDecoration(hintText:'নতুন পাসওয়ার্ড (ঐচ্ছিক)',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),const SizedBox(height:22),
 SizedBox(height:52,child:FilledButton(onPressed:saving?null:save,child:saving?const CircularProgressIndicator(color:Colors.white):const Text('পরিবর্তন সংরক্ষণ')))
 ]));
}
