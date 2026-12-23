import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

void main()=>runApp(const App());
const api='https://news-post-automate-api.onrender.com';
const bg=Color(0xFFF7F7F8),panel=Colors.white,accent=Color(0xFFE32636),muted=Color(0xFF77777F);
const store=FlutterSecureStorage();

class Api{
 static String? installationId;
 static Map<String,String> get headers=>{'X-Installation-ID':installationId??''};
 static Future<Map<String,dynamic>> upload(String path,Map<String,String> fields,File file)async{final q=http.MultipartRequest('POST',Uri.parse(api+path));q.headers.addAll(headers);q.fields.addAll(fields);q.files.add(await http.MultipartFile.fromPath('image',file.path));final r=await http.Response.fromStream(await q.send().timeout(const Duration(seconds:90)));Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']??'Upload failed');return d;}
 static Future<Map<String,dynamic>> call(String path,{String method='GET',Map<String,dynamic>? body})async{
  final h=<String,String>{'Content-Type':'application/json'};
  if(installationId!=null)h['X-Installation-ID']=installationId!;
  late http.Response r;
  try{final u=Uri.parse(api+path);if(method=='POST'){r=await http.post(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45));}else if(method=='DELETE'){r=await http.delete(u,headers:h).timeout(const Duration(seconds:45));}else{r=await http.get(u,headers:h).timeout(const Duration(seconds:45));}}
  catch(_){throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করুন।');}
  Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}
  if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']?.toString()??('Request failed: '+r.statusCode.toString()));
  return d;
 }
}
class App extends StatelessWidget{
 const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'News Post Automate',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.light,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.light(primary:accent,surface:panel),useMaterial3:true,appBarTheme:const AppBarTheme(backgroundColor:Colors.white,foregroundColor:Color(0xFF202027),surfaceTintColor:Colors.white,elevation:0),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(16)),side:BorderSide(color:Color(0xFFECECEF)))),floatingActionButtonTheme:const FloatingActionButtonThemeData(backgroundColor:accent,foregroundColor:Colors.white),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Color(0xFFF5F5F6),labelStyle:const TextStyle(color:Color(0xFF62626B)),hintStyle:const TextStyle(color:Color(0xFF9999A1)),border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFFE4E4E8))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:accent,width:1.5)))),home:const Gate());
}
class Gate extends StatefulWidget{const Gate({super.key});@override State<Gate>createState()=>_GateState();}
class _GateState extends State<Gate>{
 bool ready=false;
 @override void initState(){super.initState();init();}
 Future<void>init()async{
  var id=await store.read(key:'installation_id');
  if(id==null){final r=Random.secure();id=List.generate(32,(_)=>r.nextInt(16).toRadixString(16)).join();await store.write(key:'installation_id',value:id);}
  Api.installationId=id;
  if(mounted)setState(()=>ready=true);
 }
 @override Widget build(BuildContext c)=>ready?const Home():const Scaffold(body:Center(child:CircularProgressIndicator()));
}
class Home extends StatefulWidget{const Home({super.key});@override State<Home>createState()=>_HomeState();}
class _HomeState extends State<Home>{
 List<dynamic>items=[];bool busy=true;String?err;
 @override void initState(){super.initState();load();}
 Future<void>load()async{if(mounted)setState(()=>busy=true);try{items=(await Api.call('/api/portals'))['portals']??[];err=null;}catch(e){err=e.toString();}if(mounted)setState(()=>busy=false);}
 Future<void>add()async{final ok=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>const Add()));if(ok==true)load();}
 Future<void>deleteAutomation(Map<String,dynamic>x)async{
  final name=(x['siteName']??x['siteUrl']??'এই Automation').toString();
  final ok=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(
   title:const Text('Automation Delete করবেন?'),
   content:Text('$name\\n\\nএই ডিভাইস থেকে Automation ও অ্যাপের সংরক্ষিত নিউজের History মুছে যাবে। ওয়েবসাইটে আগে প্রকাশিত বা Pending নিউজ মুছে যাবে না।'),
   actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Delete'))]));
  if(ok!=true)return;
  try{await Api.call('/api/portals/${x['id']??x['_id']}',method:'DELETE');if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Automation মুছে ফেলা হয়েছে।')));await load();}
  catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('News Post Automate'),actions:[IconButton(tooltip:'Refresh',onPressed:load,icon:const Icon(Icons.refresh))]),floatingActionButton:FloatingActionButton.extended(onPressed:add,backgroundColor:accent,icon:const Icon(Icons.add),label:const Text('Create Automation')),body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(18),children:[
  Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:const Color(0xFFFFECEE),borderRadius:BorderRadius.circular(20)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.auto_awesome,color:accent,size:30),SizedBox(height:12),Text('Device Automations',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Color(0xFF25252B))),SizedBox(height:8),Text('এই ডিভাইসে যুক্ত ওয়েবসাইটগুলো এখানে দেখাবে। Automation Delete করতে সেটির ওপর কিছুক্ষণ চেপে ধরুন।',style:TextStyle(color:Color(0xFF77777F))])),
  const SizedBox(height:24),const Text('Your Automations',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
  if(busy)const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator())),
  if(err!=null)Padding(padding:const EdgeInsets.all(12),child:Text(err!,style:const TextStyle(color:Colors.redAccent))),
  if(!busy&&err==null&&items.isEmpty)const Padding(padding:EdgeInsets.all(28),child:Text('এই ডিভাইসে এখনো কোনো Automation তৈরি হয়নি। Create Automation চাপুন।',textAlign:TextAlign.center)),
  ...items.map((p){final x=Map<String,dynamic>.from(p);return Card(child:ListTile(leading:WebsiteIcon(siteUrl:(x['siteUrl']??'').toString()),title:Text(x['siteName']??x['siteUrl']??'',style:const TextStyle(fontWeight:FontWeight.w600)),subtitle:Text('${x['siteUrl']??''}\\nType: ${x['platform']??'wordpress'}  •  Admin: ${x['adminEmail']??'—'}'),isThreeLine:true,trailing:const Icon(Icons.chevron_right,color:muted),onLongPress:()=>deleteAutomation(x),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>Workspace(portal:x)))));})
 ])));
}
class WebsiteIcon extends StatelessWidget{
 final String siteUrl;
 const WebsiteIcon({super.key,required this.siteUrl});
 @override Widget build(BuildContext context){
  final uri=Uri.tryParse(siteUrl);
  final favicon=uri==null?'':uri.resolve('/favicon.ico').toString();
  return CircleAvatar(backgroundColor:const Color(0xFFFFECEE),radius:23,child:ClipOval(child:favicon.isEmpty?const Icon(Icons.language,color:accent):Image.network(favicon,width:28,height:28,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.language,color:accent))));
 }
}
class Add extends StatefulWidget{const Add({super.key});@override State<Add>createState()=>_AddState();}
class _AddState extends State<Add>{
 final f=GlobalKey<FormState>(),url=TextEditingController(text:'https://odhikar.news'),slug=TextEditingController(text:'/wp-login.php'),email=TextEditingController(),pass=TextEditingController();
 bool hide=true,busy=false;String?err;String platform='wordpress';
 @override void dispose(){url.dispose();slug.dispose();email.dispose();pass.dispose();super.dispose();}
 Widget input(String label,TextEditingController c,{String?hint,bool secret=false,String?Function(String?)?validate})=>Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label),const SizedBox(height:7),TextFormField(controller:c,obscureText:secret&&!hide,autocorrect:false,decoration:InputDecoration(hintText:hint,suffixIcon:secret?IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)):null),validator:validate)]));
 Future<void>create()async{if(!f.currentState!.validate())return;setState((){busy=true;err=null;});try{await Api.call('/api/portals',method:'POST',body:{'siteUrl':url.text.trim(),'adminSlug':slug.text.trim(),'platform':platform,'adminEmail':email.text.trim(),'password':pass.text});if(mounted)Navigator.pop(context,true);}catch(e){if(mounted)setState(()=>err=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Create Automation')),body:Form(key:f,child:ListView(padding:const EdgeInsets.all(20),children:[
  const Text('Website access details',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:8),const Text('একই ডিভাইসে একই Admin Email দ্বিতীয়বার ব্যবহার করা যাবে না। অন্য ডিভাইসে একই Email ব্যবহার করা যাবে।',style:TextStyle(color:muted)),const SizedBox(height:24),
  input('Website URL',url,hint:'https://example.com',validate:(v)=>Uri.tryParse(v??'')?.scheme=='https'?null:'সঠিক HTTPS URL দিন'),
  const Text('Website Type'),const SizedBox(height:8),DropdownButtonFormField<String>(value:platform,decoration:const InputDecoration(),items:const[DropdownMenuItem(value:'wordpress',child:Text('WordPress')),DropdownMenuItem(value:'nodejs',child:Text('Node.js')),DropdownMenuItem(value:'reactjs',child:Text('React.js'))],onChanged:(v){if(v!=null)setState(()=>platform=v);}),const SizedBox(height:16),
  input('Admin Slug / Login Path',slug,hint:'/wp-login.php',validate:(v)=>v==null||v.isEmpty?'Admin slug দিন':null),
  input('Admin Email / Username',email,hint:'admin@example.com',validate:(v)=>v==null||v.trim().isEmpty?'Admin email দিন':null),
  input('Admin Password',pass,secret:true,validate:(v)=>v==null||v.isEmpty?'Admin password দিন':null),
  const Text('পাসওয়ার্ড এনক্রিপ্ট করে সংরক্ষণ করা হবে।',style:TextStyle(color:muted,fontSize:12)),
  if(err!=null)Padding(padding:const EdgeInsets.only(top:14),child:Text(err!,style:const TextStyle(color:Colors.redAccent))),
  const SizedBox(height:24),FilledButton.icon(onPressed:busy?null:create,icon:busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator()):const Icon(Icons.verified_user),label:Text(busy?'Verifying...':'Verify & Create Automation'))
 ])));
}

class Workspace extends StatefulWidget{final Map<String,dynamic> portal;const Workspace({super.key,required this.portal});@override State<Workspace>createState()=>_WorkspaceState();}
class _WorkspaceState extends State<Workspace>{
 final form=GlobalKey<FormState>(),headline=TextEditingController(),subtitle=TextEditingController(),body=TextEditingController();
 List<dynamic>categories=[],posts=[];String?categoryId;File?image;String?imagePath;bool loading=true,sending=false,canPublish=false,canUpload=true,canDelete=false;String?error;
 String get pid=>(widget.portal['id']??widget.portal['_id']).toString();
 String get imageStoreKey=>'selected_news_image_$pid';
 @override void initState(){super.initState();restoreSelectedImage();refresh();}
 Future<void>restoreSelectedImage()async{
  try{
   final saved=await store.read(key:imageStoreKey);
   if(saved!=null&&await File(saved).exists()){imagePath=saved;image=File(saved);if(mounted)setState((){});}
   final lost=await ImagePicker().retrieveLostData();
   if(!lost.isEmpty&&lost.files!=null&&lost.files!.isNotEmpty){final recovered=File(lost.files!.first.path);if(await recovered.exists()){imagePath=recovered.path;image=recovered;await store.write(key:imageStoreKey,value:recovered.path);if(mounted)setState((){});}}
  }catch(_){}
 }
 @override void dispose(){headline.dispose();subtitle.dispose();body.dispose();super.dispose();}
 Future<void>refresh()async{setState(()=>loading=true);try{final a=await Api.call('/api/portals/$pid/categories');final b=await Api.call('/api/portals/$pid/posts');categories=a['categories']??[];posts=b['posts']??[];canPublish=b['canPublish']==true;canUpload=widget.portal['platform']=='wordpress'?b['canUpload']==true:true;canDelete=b['canDelete']==true;error=null;}catch(e){error=e.toString();}if(mounted)setState(()=>loading=false);}
 Future<void>pick()async{try{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:88);if(x==null)return;final selected=File(x.path);if(!await selected.exists()){throw Exception('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।');}if(await selected.length()>8*1024*1024){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('ছবির সাইজ ৮ MB-এর বেশি হতে পারবে না।')));return;}await store.write(key:imageStoreKey,value:selected.path);if(!mounted)return;setState((){image=selected;imagePath=selected.path;});}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('ছবি নির্বাচন করা যায়নি: $e')));}}
 Future<void>submit()async{if(!form.currentState!.validate())return;final selected=image??(imagePath==null?null:File(imagePath!));if(selected!=null&&!await selected.exists()){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('নির্বাচিত ছবিটি পাওয়া যাচ্ছে না। আবার নির্বাচন করুন।')));return;}if(selected!=null&&!canUpload){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('এই অ্যাকাউন্টে ছবি আপলোডের অনুমতি নেই। ছবি ছাড়া Post করতে পারবেন।')));return;}setState(()=>sending=true);try{final fields={'title':headline.text.trim(),'subtitle':subtitle.text.trim(),'content':body.text.trim(),'categoryId':(categoryId??0).toString()};final r=selected!=null?await Api.upload('/api/portals/$pid/posts',fields,selected):await Api.call('/api/portals/$pid/posts',method:'POST',body:fields);headline.clear();subtitle.clear();body.clear();await store.delete(key:imageStoreKey);setState((){image=null;imagePath=null;});await refresh();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(r['post']?['status']=='publish'?'নিউজ Published হয়েছে।':'নিউজ Pending Review-তে পাঠানো হয়েছে।')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>sending=false);}}
 String status(dynamic s)=>s=='publish'?'Published':s=='pending'?'Pending Review':s.toString();
 Future<void>removePost(Map<String,dynamic>p)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('নিউজ Delete করবেন?'),content:Text(p['title']??''),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(ok!=true)return;try{await Api.call('/api/portals/$pid/posts/${p['id']}',method:'DELETE');await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 void showDetails(Map<String,dynamic>p)=>showDialog(context:context,builder:(c)=>AlertDialog(title:Row(children:[const Expanded(child:Text('News Details')),IconButton(onPressed:()=>Navigator.pop(c),icon:const Icon(Icons.close))]),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(p['title']??'',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:10),Text('Status: ${status(p['status'])}'),Text('Category: ${p['categoryName']??'—'}'),Text('Date: ${p['date']??'—'}'),if(p['status']=='publish'&&p['url']!=null)SelectableText(p['url']),if(p['status']!='publish')const Text('Administrator-এর approval-এর অপেক্ষায় আছে।')])),actions:[if(p['status']=='publish'&&p['url']!=null)TextButton(onPressed:()=>Clipboard.setData(ClipboardData(text:p['url'].toString())),child:const Text('Copy Link')),if(p['status']=='publish'&&p['url']!=null)FilledButton(onPressed:()async{final u=Uri.tryParse(p['url'].toString());if(u!=null)await launchUrl(u,mode:LaunchMode.externalApplication);},child:const Text('Open News')),if(canDelete)TextButton(onPressed:(){Navigator.pop(c);removePost(p);},child:const Text('Delete'))]));
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Row(children:[WebsiteIcon(siteUrl:(widget.portal['siteUrl']??'').toString()),const SizedBox(width:10),Expanded(child:Text(widget.portal['siteName']??'Automation',maxLines:1,overflow:TextOverflow.ellipsis))]),actions:[IconButton(onPressed:refresh,icon:const Icon(Icons.refresh))]),body:RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.all(16),children:[
 Card(child:Padding(padding:const EdgeInsets.all(16),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 const Text('নতুন নিউজ',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(canPublish?'এই অ্যাকাউন্টের পোস্ট Publish হবে।':'এই অ্যাকাউন্টের পোস্ট Pending Review হবে।',style:const TextStyle(color:muted)),const SizedBox(height:14),
 TextFormField(controller:headline,decoration:const InputDecoration(labelText:'Headline *'),validator:(v)=>v==null||v.trim().isEmpty?'Headline লিখুন':null),const SizedBox(height:12),
 TextFormField(controller:subtitle,decoration:const InputDecoration(labelText:'Sub-headline (Optional)')),const SizedBox(height:12),
 TextFormField(controller:body,minLines:7,maxLines:15,decoration:const InputDecoration(labelText:'বিস্তারিত সংবাদ *',alignLabelWithHint:true),validator:(v)=>v==null||v.trim().isEmpty?'বিস্তারিত সংবাদ লিখুন':null),const SizedBox(height:12),
 DropdownButtonFormField<String>(value:categoryId,decoration:const InputDecoration(labelText:'Category *'),items:categories.map((x)=>DropdownMenuItem<String>(value:x['id'].toString(),child:Text(x['name'].toString()))).toList(),validator:(v)=>v==null?'Category নির্বাচন করুন':null,onChanged:(v)=>setState(()=>categoryId=v)),const SizedBox(height:14),
 const Text('Featured Image (Optional)'),const SizedBox(height:8),if(image!=null)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(image!,height:180,width:double.infinity,fit:BoxFit.cover)),if(image==null)const Text('কোনো ছবি নির্বাচন করা হয়নি',style:TextStyle(color:muted)),
 Row(children:[OutlinedButton.icon(onPressed:pick,icon:const Icon(Icons.photo_library),label:const Text('ছবি নির্বাচন')),if(image!=null)TextButton(onPressed:()async{await store.delete(key:imageStoreKey);if(mounted)setState((){image=null;imagePath=null;});},child:const Text('Remove'))]),
 if(!canUpload)const Text('এই WordPress অ্যাকাউন্টে upload_files permission নেই। ছবি আপলোডের অনুমতি ছাড়া নিউজ পাঠানো যাবে না।',style:TextStyle(color:Colors.orangeAccent)),
 const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:sending?null:submit,icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator()):const Icon(Icons.send),label:Text(sending?(image!=null?'Uploading image & submitting...':'Submitting news...'):'Post News')))
 ])))),
 const SizedBox(height:20),Row(children:[const Expanded(child:Text('এই Automation-এর নিউজ',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),TextButton.icon(onPressed:refresh,icon:const Icon(Icons.refresh),label:const Text('Refresh'))]),
 if(loading)const Center(child:Padding(padding:EdgeInsets.all(20),child:CircularProgressIndicator())),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(!loading&&posts.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('এই Automation থেকে এখনো কোনো নিউজ পাঠানো হয়নি।',textAlign:TextAlign.center)),
 ...posts.map((raw){final p=Map<String,dynamic>.from(raw);return Card(child:ListTile(onTap:()=>showDetails(p),leading:Icon(p['status']=='publish'?Icons.check_circle:Icons.hourglass_top,color:p['status']=='publish'?Colors.green:Colors.orange),title:Text(p['title']??''),subtitle:Text('${status(p['status'])} • ${p['categoryName']??'No category'}\n${p['date']??''}'),isThreeLine:true,trailing:const Icon(Icons.chevron_right)));})
 ])));
 }
