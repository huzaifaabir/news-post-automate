import 'package:flutter/material.dart';

void main() {
  runApp(const NewsPostAutomateApp());
}

const _bg = Color(0xFF0B0B12);
const _surface = Color(0xFF151521);
const _surface2 = Color(0xFF1D1D2B);
const _accent = Color(0xFF9B7BFF);
const _muted = Color(0xFF9695A8);

class NewsPostAutomateApp extends StatelessWidget {
  const NewsPostAutomateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'News Post Automate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(
          primary: _accent,
          surface: _surface,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface2,
          hintStyle: const TextStyle(color: _muted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF29293A)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _accent, width: 1.3),
          ),
        ),
      ),
      home: const PortalHomePage(),
    );
  }
}

class PortalHomePage extends StatelessWidget {
  const PortalHomePage({super.key});

  void _openCreatePortal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreatePortalPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _bg,
        titleSpacing: 20,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('News Post Automate',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            SizedBox(height: 2),
            Text('Your publishing workspace',
                style: TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: _muted),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF211A37), Color(0xFF151522)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFF39304F)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.hub_outlined, color: _accent, size: 28),
                    SizedBox(height: 16),
                    Text('One app. Multiple portals.',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    SizedBox(height: 7),
                    Text(
                      'Connect a website to publish and manage news from one place.',
                      style: TextStyle(color: _muted, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  const Expanded(
                    child: Text('Your portals',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  TextButton.icon(
                    onPressed: () => _openCreatePortal(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add portal'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: _surface2,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Icon(Icons.web_asset_outlined,
                              color: _accent, size: 36),
                        ),
                        const SizedBox(height: 18),
                        const Text('No automation created yet',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text(
                          'Your connected websites will appear here. Create your first portal automation to get started.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, height: 1.5),
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: () => _openCreatePortal(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Create new automation'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CreatePortalPage extends StatefulWidget {
  const CreatePortalPage({super.key});

  @override
  State<CreatePortalPage> createState() => _CreatePortalPageState();
}

class _CreatePortalPageState extends State<CreatePortalPage> {
  final _formKey = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _slug = TextEditingController(text: '/admin');
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _platform = 'WordPress';
  bool _hidePassword = true;

  @override
  void dispose() {
    _url.dispose();
    _slug.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create automation')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              const Text('Connect a website',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              const Text(
                'Add the website details. We will verify its platform and account permissions before connecting.',
                style: TextStyle(color: _muted, height: 1.45),
              ),
              const SizedBox(height: 24),
              _fieldLabel('Website URL'),
              TextFormField(
                controller: _url,
                keyboardType: TextInputType.url,
                decoration:
                    const InputDecoration(hintText: 'https://example.com'),
                validator: (v) => (v == null || !v.startsWith('https://'))
                    ? 'Enter a valid HTTPS website URL'
                    : null,
              ),
              const SizedBox(height: 17),
              _fieldLabel('Website admin slug'),
              TextFormField(
                controller: _slug,
                decoration: const InputDecoration(hintText: '/admin'),
              ),
              const SizedBox(height: 17),
              _fieldLabel('Website platform'),
              DropdownButtonFormField<String>(
                value: _platform,
                dropdownColor: _surface2,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(value: 'WordPress', child: Text('WordPress')),
                  DropdownMenuItem(
                      value: 'React / Node.js', child: Text('React / Node.js')),
                  DropdownMenuItem(
                      value: 'Laravel / PHP', child: Text('Laravel / PHP')),
                  DropdownMenuItem(
                      value: 'Java / Spring Boot',
                      child: Text('Java / Spring Boot')),
                  DropdownMenuItem(
                      value: 'Django / Python', child: Text('Django / Python')),
                  DropdownMenuItem(value: 'Other API', child: Text('Other API')),
                ],
                onChanged: (v) => setState(() => _platform = v ?? 'WordPress'),
              ),
              const SizedBox(height: 17),
              _fieldLabel('Admin email / username'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration:
                    const InputDecoration(hintText: 'admin@example.com'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 17),
              _fieldLabel('Admin password / credential'),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  hintText: 'Enter website credential',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                    icon: Icon(_hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF211D30),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFF403456)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline, color: _accent, size: 19),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Credentials must be sent securely to the backend and encrypted at rest. Do not reuse your main admin password when an application password or API credential is available.',
                        style: TextStyle(
                            color: Color(0xFFC7C1D8), fontSize: 12, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Connection service will be enabled after backend setup.'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.link),
                  label: const Text('Connect website'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}
