import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

void main()=>runApp(const App());
const api='https://news-post-automate-api.onrender.com';
const bg=Color(0xFF0B0B12),panel=Color(0xFF171724),accent=Color(0xFF9B7BFF),muted=Color(0xFF9695A8);
const store=FlutterSecureStorage();

class Api{
 static String? installationId;
 static Future<Map<String,dynamic>> call(String path,{String method='GET',Map<String,dynamic>? body})async{
  final h=<String,String>{'Content-Type':'application/json'};
  if(installationId!=null)h['X-Installation-ID']=installationId!;
  late http.Response r;
  try{final u=Uri.parse(api+path);r=method=='POST'?await http.post(u,headers:h,body:jsonEncode(body??{})).timeout(const Duration(seconds:45)):await http.get(u,headers:h).timeout(const Duration(seconds:45));}
  catch(_){throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করুন।');}
  Map<String,dynamic>d={};try{d=jsonDecode(r.body) as Map<String,dynamic>;}catch(_){}
  if(r.statusCode<200||r.statusCode>=300)throw Exception(d['error']?.toString()??('Request failed: '+r.statusCode.toString()));
  return d;
 }
}
class App extends StatelessWidget{
 const App({super.key});
 @override Widget build(BuildContext c)=>MaterialApp(title:'News Post Automate',debugShowCheckedModeBanner:false,theme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:bg,colorScheme:const ColorScheme.dark(primary:accent,surface:panel),useMaterial3:true,inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:panel,border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:Color(0xFF303044))))),home:const Gate());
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
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('News Post Automate'),actions:[IconButton(tooltip:'Refresh',onPressed:load,icon:const Icon(Icons.refresh))]),floatingActionButton:FloatingActionButton.extended(onPressed:add,backgroundColor:accent,icon:const Icon(Icons.add),label:const Text('Create Automation')),body:RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(18),children:[
  Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(20)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.devices,color:accent,size:30),SizedBox(height:12),Text('Device Automations',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),SizedBox(height:8),Text('এই ডিভাইসে যুক্ত ওয়েবসাইটগুলো এখানে দেখাবে। একই Admin Email এই ডিভাইসে একবারই ব্যবহার করা যাবে; অন্য ডিভাইসে ব্যবহার করা যাবে।',style:TextStyle(color:muted))])),
  const SizedBox(height:24),const Text('Your Automations',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
  if(busy)const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator())),
  if(err!=null)Padding(padding:const EdgeInsets.all(12),child:Text(err!,style:const TextStyle(color:Colors.redAccent))),
  if(!busy&&err==null&&items.isEmpty)const Padding(padding:EdgeInsets.all(28),child:Text('এই ডিভাইসে এখনো কোনো Automation তৈরি হয়নি। Create Automation চাপুন।',textAlign:TextAlign.center)),
  ...items.map((p){final x=Map<String,dynamic>.from(p);return Card(color:panel,child:ListTile(leading:const Icon(Icons.language,color:accent),title:Text(x['siteName']??x['siteUrl']??''),subtitle:Text('${x['siteUrl']??''}\nType: ${x['platform']??'wordpress'}  •  Admin: ${x['adminEmail']??'—'}'),isThreeLine:true,trailing:Chip(label:Text(x['connectionStatus']=='connected'?'Verified':'Pending'))));})
 ])));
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
