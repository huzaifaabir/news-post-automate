import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const NewsPostAutomateApp());

const apiBase = 'https://news-post-automate-api.onrender.com';
const bg = Color(0xFF0B0B12);
const surface = Color(0xFF151521);
const surface2 = Color(0xFF1D1D2B);
const accent = Color(0xFF9B7BFF);
const muted = Color(0xFF9695A8);
const secureStore = FlutterSecureStorage();

class Api {
  static Future<Map<String, dynamic>> request(String path,
      {String method = 'GET', String? token, Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$apiBase$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    late http.Response response;
    try {
      if (method == 'POST') {
        response = await http.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 35));
      } else {
        response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 35));
      }
    } catch (_) {
      throw Exception('সার্ভারের সঙ্গে সংযোগ করা যাচ্ছে না। ইন্টারনেট পরীক্ষা করে আবার চেষ্টা করুন।');
    }
    Map<String, dynamic> data = {};
    try { data = jsonDecode(response.body) as Map<String, dynamic>; } catch (_) {}
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error']?.toString() ?? 'Request failed (${response.statusCode})');
    }
    return data;
  }
}

class NewsPostAutomateApp extends StatelessWidget {
  const NewsPostAutomateApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'News Post Automate',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: accent, surface: surface),
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: surface2, hintStyle: const TextStyle(color: muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF29293A))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: accent)),
      ),
    ),
    home: const SessionGate(),
  );
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override State<SessionGate> createState() => _SessionGateState();
}
class _SessionGateState extends State<SessionGate> {
  bool loading = true;
  String? token;
  @override void initState() { super.initState(); _restore(); }
  Future<void> _restore() async {
    final saved = await secureStore.read(key: 'session_token');
    if (saved != null) {
      try { await Api.request('/api/auth/me', token: saved); token = saved; }
      catch (_) { await secureStore.delete(key: 'session_token'); }
    }
    if (mounted) setState(() => loading = false);
  }
  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: accent)));
    return token == null
      ? LoginPage(onLogin: (value) => setState(() => token = value))
      : PortalHomePage(token: token!, onLogout: () async {
          await secureStore.delete(key: 'session_token');
          if (mounted) setState(() => token = null);
        });
  }
}

class LoginPage extends StatefulWidget {
  final ValueChanged<String> onLogin;
  const LoginPage({super.key, required this.onLogin});
  @override State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, hide = true;
  String? error;
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'ইমেইল ও পাসওয়ার্ড দিন।'); return; }
    setState(() { busy = true; error = null; });
    try {
      final data = await Api.request('/api/auth/login', method: 'POST', body: {'email': email.text.trim(), 'password': password.text});
      final token = data['token'].toString();
      await secureStore.write(key: 'session_token', value: token);
      widget.onLogin(token);
    } catch (e) { setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(height: 76, width: 76, alignment: Alignment.center, decoration: BoxDecoration(color: surface2, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.newspaper_rounded, size: 38, color: accent)),
          const SizedBox(height: 24),
          const Text('News Post Automate', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('আপনার নিউজ পাবলিশিং ওয়ার্কস্পেসে প্রবেশ করুন।', style: TextStyle(color: muted)),
          const SizedBox(height: 30),
          const Text('ইমেইল', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(hintText: 'name@example.com')),
          const SizedBox(height: 18),
          const Text('পাসওয়ার্ড', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(controller: password, obscureText: hide, onSubmitted: (_) => login(), decoration: InputDecoration(hintText: 'আপনার পাসওয়ার্ড', suffixIcon: IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
          if (error != null) ...[const SizedBox(height: 14), Text(error!, style: const TextStyle(color: Colors.redAccent))],
          const SizedBox(height: 22),
          SizedBox(height: 52, child: FilledButton(onPressed: busy ? null : login, style: FilledButton.styleFrom(backgroundColor: accent), child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('লগইন করুন'))),
          const SizedBox(height: 18),
          const Text('শুধুমাত্র অনুমোদিত ব্যবহারকারীরা প্রবেশ করতে পারবেন।', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
        ],
      ))))),
  );
}

class PortalHomePage extends StatefulWidget {
  final String token;
  final VoidCallback onLogout;
  const PortalHomePage({super.key, required this.token, required this.onLogout});
  @override State<PortalHomePage> createState() => _PortalHomePageState();
}
class _PortalHomePageState extends State<PortalHomePage> {
  List<dynamic> portals = [];
  bool loading = true;
  String? error;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try { final data = await Api.request('/api/portals', token: widget.token); portals = (data['portals'] as List?) ?? []; }
    catch (e) { error = e.toString().replaceFirst('Exception: ', ''); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<void> addPortal() async {
    final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => AddPortalPage(token: widget.token)));
    if (created == true) load();
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('News Post Automate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      Text('Publishing workspace', style: TextStyle(fontSize: 11, color: muted)),
    ]), actions: [IconButton(onPressed: widget.onLogout, tooltip: 'Logout', icon: const Icon(Icons.logout_rounded)), const SizedBox(width: 8)]),
    floatingActionButton: FloatingActionButton.extended(onPressed: addPortal, backgroundColor: accent, icon: const Icon(Icons.add), label: const Text('Add portal')),
    body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 100), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF30234D), Color(0xFF171522)]), border: Border.all(color: const Color(0xFF493866))), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.hub_outlined, color: accent, size: 28), SizedBox(height: 14),
        Text('One app. Multiple portals.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        SizedBox(height: 7), Text('আপনার সংযুক্ত ওয়েবসাইটগুলো এখান থেকে পরিচালনা করুন।', style: TextStyle(color: muted, height: 1.5)),
      ])),
      const SizedBox(height: 26),
      Row(children: [const Expanded(child: Text('আপনার পোর্টাল', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))), IconButton(onPressed: load, icon: const Icon(Icons.refresh))]),
      if (loading) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: accent))),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      if (!loading && error == null && portals.isEmpty) Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(18)), child: const Column(children: [
        Icon(Icons.language_outlined, size: 42, color: accent), SizedBox(height: 12),
        Text('এখনো কোনো ওয়েবসাইট যুক্ত করা হয়নি', style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 6), Text('Add portal চাপ দিয়ে প্রথম ওয়েবসাইট যুক্ত করুন।', textAlign: TextAlign.center, style: TextStyle(color: muted)),
      ])),
      ...portals.map((p) => PortalCard(portal: Map<String, dynamic>.from(p))),
      const SizedBox(height: 12),
      const Text('নোট: এই সংস্করণে পোর্টাল সংরক্ষণ ও তালিকা দেখা যায়। WordPress যাচাই, সংবাদ প্রকাশ ও ইতিহাসের ফিচার পরবর্তী API আপডেটে যুক্ত হবে।', style: TextStyle(color: muted, fontSize: 12, height: 1.5)),
    ])),
  );
}

class PortalCard extends StatelessWidget {
  final Map<String, dynamic> portal;
  const PortalCard({super.key, required this.portal});
  @override Widget build(BuildContext context) {
    final url = portal['siteUrl']?.toString() ?? '';
    final status = portal['connectionStatus']?.toString() ?? 'unverified';
    return Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF29293A))), child: Row(children: [
      Container(height: 46, width: 46, decoration: BoxDecoration(color: surface2, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.language, color: accent)),
      const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(portal['siteName']?.toString().isNotEmpty == true ? portal['siteName'].toString() : Uri.tryParse(url)?.host ?? url, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4), Text(url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
      ])),
      const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), decoration: BoxDecoration(color: status == 'connected' ? Colors.green.withOpacity(.15) : Colors.orange.withOpacity(.15), borderRadius: BorderRadius.circular(20)), child: Text(status == 'connected' ? 'Connected' : 'Unverified', style: TextStyle(color: status == 'connected' ? Colors.greenAccent : Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.w700))),
    ]));
  }
}

class AddPortalPage extends StatefulWidget {
  final String token;
  const AddPortalPage({super.key, required this.token});
  @override State<AddPortalPage> createState() => _AddPortalPageState();
}
class _AddPortalPageState extends State<AddPortalPage> {
  final form = GlobalKey<FormState>();
  final url = TextEditingController(text: 'https://odhikar.news');
  final username = TextEditingController();
  final password = TextEditingController();
  bool hide = true, busy = false;
  String? error;
  @override void dispose() { url.dispose(); username.dispose(); password.dispose(); super.dispose(); }
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      await Api.request('/api/portals', method: 'POST', token: widget.token, body: {'siteUrl': url.text.trim(), 'username': username.text.trim(), 'password': password.text, 'platform': 'wordpress'});
      if (mounted) Navigator.pop(context, true);
    } catch (e) { setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ওয়েবসাইট যুক্ত করুন')),
    body: Form(key: form, child: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('WordPress Portal', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8), const Text('ওয়েবসাইটের ঠিকানা ও WordPress লগইন তথ্য দিন। পাসওয়ার্ড সার্ভারে এনক্রিপ্ট করে সংরক্ষণ করা হবে।', style: TextStyle(color: muted, height: 1.5)),
      const SizedBox(height: 24), const Text('Website URL'),
      const SizedBox(height: 8), TextFormField(controller: url, keyboardType: TextInputType.url, decoration: const InputDecoration(hintText: 'https://example.com'), validator: (v) => Uri.tryParse(v ?? '')?.scheme == 'https' ? null : 'সঠিক HTTPS URL দিন।'),
      const SizedBox(height: 18), const Text('WordPress Username / Email'),
      const SizedBox(height: 8), TextFormField(controller: username, decoration: const InputDecoration(hintText: 'আপনার WordPress username'), validator: (v) => v == null || v.trim().isEmpty ? 'Username প্রয়োজন' : null),
      const SizedBox(height: 18), const Text('WordPress Password'),
      const SizedBox(height: 8), TextFormField(controller: password, obscureText: hide, decoration: InputDecoration(hintText: 'WordPress password', suffixIcon: IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Icons.visibility : Icons.visibility_off))), validator: (v) => v == null || v.isEmpty ? 'Password প্রয়োজন' : null),
      const SizedBox(height: 14), Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: const Color(0xFF211D30), borderRadius: BorderRadius.circular(13)), child: const Text('সতর্কতা: এই ধাপে তথ্য নিরাপদভাবে সংরক্ষিত হয়, কিন্তু WordPress লগইন যাচাই এখনো চালু হয়নি। সম্ভব হলে আলাদা সীমিত-ক্ষমতার credential ব্যবহার করুন।', style: TextStyle(color: Color(0xFFC7C1D8), fontSize: 12, height: 1.5))),
      if (error != null) ...[const SizedBox(height: 14), Text(error!, style: const TextStyle(color: Colors.redAccent))],
      const SizedBox(height: 24), SizedBox(height: 52, child: FilledButton.icon(onPressed: busy ? null : save, style: FilledButton.styleFrom(backgroundColor: accent), icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.link), label: const Text('ওয়েবসাইট সংরক্ষণ করুন'))),
    ])),
  );
}
