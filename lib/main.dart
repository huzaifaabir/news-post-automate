import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

void main()=>runApp(const App());
const api='https://news-post-automate-api.onrender.com',bg=Color(0xFF0B0B12),panel=Color(0xFF171724),accent=Color(0xFF9B7BFF),muted=Color(0xFF9695A8);
const store=FlutterSecureStorage();

class Api{
 static String? installationId,token;
 static Future<Map<String,dynamic>> call(String path,{String method='GET',Map<String,dynamic>? body})async{
  final h=<String,String>{'Content-Type':'application/json'};
  if(installationId!=null)h['X-Installation-ID']=installationId!;
  if(token!=null)h['Authorization']='Bearer $token';
  late http.Response r;
  try{final u=Uri.parse(api+path);r=method=='POST'?await http.post(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45)):await http.get(u,headers:h).timeout(const Duration(seconds:45));}
  catch(_){throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করুন।');}
  Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}
  if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']?.toString()??('Request failed: '+r.statusCode.toString()));
  return d;
 }
}
class App extends StatelessWidget{const App({super.key});@override Widget build(BuildContext c)=>MaterialApp(title:'News Post Automate',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.dark(primary:accent,surface:panel),useMaterial3:true,inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:panel,border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFF303044))))),home:const Gate());}
class Gate extends StatefulWidget{const Gate({super.key});@override State<Gate>createState()=>_GateState();}
class _GateState extends State<Gate>{
 bool ready=false,loggedIn=false;
 @override void initState(){super.initState();init();}
 Future<void>init()async{
  var id=await store.read(key:'installation_id');
  if(id==null){final r=Random.secure();id=List.generate(32,(_)=>r.nextInt(16).toRadixString(16)).join();await store.write(key:'installation_id',value:id);}
  Api.installationId=id;Api.token=await store.read(key:'auth_token');
  if(Api.token!=null){try{await Api.call('/api/auth/me');loggedIn=true;}catch(_){Api.token=null;await store.delete(key:'auth_token');}}
  if(mounted)setState(()=>ready=true);
 }
 Future<void>signedIn(String token)async{Api.token=token;await store.write(key:'auth_token',value:token);if(mounted)setState(()=>loggedIn=true);}
 Future<void>signOut()async{Api.token=null;await store.delete(key:'auth_token');if(mounted)setState(()=>loggedIn=false);}
 @override Widget build(BuildContext c)=>!ready?const Scaffold(body:Center(child:CircularProgressIndicator())):loggedIn?Home(onLogout:signOut):AuthPage(onSignedIn:signedIn);
}
class AuthPage extends StatefulWidget{final Future<void> Function(String) onSignedIn;const AuthPage({super.key,required this.onSignedIn});@override State<AuthPage>createState()=>_AuthPageState();}
class _AuthPageState extends State<AuthPage>{
 final form=GlobalKey<FormState>(),email=TextEditingController(),password=TextEditingController();
 bool register=false,hide=true,busy=false;String?error;
 @override void dispose(){email.dispose();password.dispose();super.dispose();}
 Future<void>submit()async{if(!form.currentState!.validate())return;setState(()=>{busy=true,error=null});try{final d=await Api.call(register?'/api/auth/register':'/api/auth/login',method:'POST',body:{'email':email.text.trim(),'password':password.text});await widget.onSignedIn(d['token'].toString());}catch(e){if(mounted)setState(()=>error=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext c)=>Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Icon(Icons.hub,color:accent,size:54),const SizedBox(height:18),const Text('News Post Automate',textAlign:TextAlign.center,style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(register?'নতুন Account তৈরি করুন':'আপনার Account-এ Login করুন',textAlign:TextAlign.center,style:const TextStyle(color:muted)),const SizedBox(height:28),
  TextFormField(controller:email,keyboardType:TextInputType.emailAddress,autocorrect:false,decoration:const InputDecoration(labelText:'Email address',prefixIcon:Icon(Icons.email_outlined)),validator:(v)=>v==null||!v.contains('@')?'সঠিক Email দিন':null),
  const SizedBox(height:16),TextFormField(controller:password,obscureText:hide,decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off))),validator:(v)=>v==null||v.length<(register?8:1)?(register?'কমপক্ষে ৮ অক্ষরের Password দিন':'Password দিন'):null),
  if(register)const Padding(padding:EdgeInsets.only(top:8),child:Text('Password কমপক্ষে ৮ অক্ষরের হতে হবে।',style:TextStyle(color:muted,fontSize:12))),
  if(error!=null)Padding(padding:const EdgeInsets.only(top:14),child:Text(error!,style:const TextStyle(color:Colors.redAccent))),
  const SizedBox(height:22),FilledButton(onPressed:busy?null:submit,child:Padding(padding:const EdgeInsets.all(13),child:busy?const SizedBox(width:20,height:20,child:CircularProgressIndicator()):Text(register?'Create Account':'Login'))),
  TextButton(onPressed:busy?null:()=>setState(()=>{register=!register,error=null}),child:Text(register?'আগে Account আছে? Login করুন':'নতুন Account তৈরি করুন')),
  const SizedBox(height:12),const Text('একই Account দিয়ে একাধিক ডিভাইসে Login করতে পারবেন।',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:12))
 ]))))));
}
class Home extends StatefulWidget{final Future<void> Function() onLogout;const Home({super.key,required this.onLogout});@override State<Home>createState()=>_HomeState();}
class _HomeState extends State<Home>{
 List<dynamic>items=[];bool busy=true;String?err;
 @override void initState(){super.initState();load();}
 Future<void>load()async{setState(()=>busy=true);try{items=(await Api.call('/api/portals'))['portals']??[];err=null;}catch(e){err=e.toString();}if(mounted)setState(()=>busy=false);}
 Future<void>add()async{final ok=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>const Add()));if(ok==true)load();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('News Post Automate'),actions:[IconButton(tooltip:'Logout',onPressed:widget.onLogout,icon:const Icon(Icons.logout))]),floatingActionButton:FloatingActionButton.extended(onPressed:add,backgroundColor:accent,icon:const Icon(Icons.add),label:const Text('Create automation')),body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(18),children:[
  Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(20)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.devices,color:accent,size:30),SizedBox(height:12),Text('Your account. All your devices.',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('একই Account দিয়ে একাধিক ডিভাইসে Login করুন। একই ওয়েবসাইটে আলাদা Admin Account যুক্ত করতে পারবেন।',style:TextStyle(color:muted))])),
  const SizedBox(height:24),const Text('Your Automations',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
  if(busy)const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator())),
  if(err!=null)Text(err!,style:const TextStyle(color:Colors.redAccent)),
  if(!busy&&err==null&&items.isEmpty)const Padding(padding:EdgeInsets.all(28),child:Text('এখনো কোনো Automation তৈরি হয়নি।',textAlign:TextAlign.center)),
  ...items.map((p){final x=Map<String,dynamic>.from(p);return Card(color:panel,child:ListTile(leading:const Icon(Icons.language,color:accent),title:Text(x['siteName']??x['siteUrl']??''),subtitle:Text('${x['siteUrl']??''}\nAdmin: ${x['adminEmail']??'—'}'),isThreeLine:true,trailing:const Chip(label:Text('Verified'))));})
 ])));
 }
}
class Add extends StatefulWidget{const Add({super.key});@override State<Add>createState()=>_AddState();}
class _AddState extends State<Add>{
 final f=GlobalKey<FormState>(),url=TextEditingController(text:'https://odhikar.news'),slug=TextEditingController(text:'/wp-login.php'),email=TextEditingController(),pass=TextEditingController();
 bool hide=true,busy=false;String?err;
 @override void dispose(){url.dispose();slug.dispose();email.dispose();pass.dispose();super.dispose();}
 Widget input(String label,TextEditingController c,{String?hint,bool secret=false,String?Function(String?)?validate})=>Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label),const SizedBox(height:7),TextFormField(controller:c,obscureText:secret&&!hide,autocorrect:false,decoration:InputDecoration(hintText:hint,suffixIcon:secret?IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)):null),validator:validate)]));
 Future<void>create()async{if(!f.currentState!.validate())return;setState(()=>{busy=true,err=null});try{await Api.call('/api/portals',method:'POST',body:{'siteUrl':url.text.trim(),'adminSlug':slug.text.trim(),'platform':'wordpress','adminEmail':email.text.trim(),'password':pass.text});if(mounted)Navigator.pop(context,true);}catch(e){if(mounted)setState(()=>err=e.toString());}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Create Automation')),body:Form(key:f,child:ListView(padding:const EdgeInsets.all(20),children:[
  const Text('Website access details',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:8),const Text('একই ওয়েবসাইটে অন্য Admin Account দিয়েও আলাদা Automation তৈরি করতে পারবেন।',style:TextStyle(color:muted)),const SizedBox(height:24),
  input('Website URL',url,hint:'https://example.com',validate:(v)=>Uri.tryParse(v??'')?.scheme=='https'?null:'সঠিক HTTPS URL দিন'),
  input('Admin Slug / Login Path',slug,hint:'/wp-login.php',validate:(v)=>v==null||v.isEmpty?'Admin slug দিন':null),
  const Text('Website Type'),const SizedBox(height:8),DropdownButtonFormField(value:'wordpress',items:const[DropdownMenuItem(value:'wordpress',child:Text('WordPress'))],onChanged:(_){ }),const SizedBox(height:16),
  input('Admin Email / Username',email,hint:'admin@example.com',validate:(v)=>v==null||v.isEmpty?'Admin email দিন':null),
  input('Admin Password',pass,secret:true,validate:(v)=>v==null||v.isEmpty?'Admin password দিন':null),
  const Text('পাসওয়ার্ড এনক্রিপ্ট করে সংরক্ষণ করা হবে। একই Admin Account দ্বিতীয়বার যুক্ত করা যাবে না।',style:TextStyle(color:muted,fontSize:12)),
  if(err!=null)Padding(padding:const EdgeInsets.only(top:14),child:Text(err!,style:const TextStyle(color:Colors.redAccent))),
  const SizedBox(height:24),FilledButton.icon(onPressed:busy?null:create,icon:busy?const SizedBox(width:18,height:18,child:CircularProgressIndicator()):const Icon(Icons.verified_user),label:Text(busy?'Verifying...':'Verify & Create Automation'))
 ])));
 }
}
