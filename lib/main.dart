import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

const FirebaseOptions _firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyAhjKW6D6K1cQx4nKBZGkLWEa8IQKxS830',
  authDomain: 'mobile-lab-aa150.firebaseapp.com',
  databaseURL: 'https://mobile-lab-aa150-default-rtdb.firebaseio.com',
  projectId: 'mobile-lab-aa150',
  storageBucket: 'mobile-lab-aa150.firebasestorage.app',
  messagingSenderId: '799013616790',
  appId: '1:799013616790:web:081ab2d55370513e7b96b7',
  measurementId: 'G-GBVF2YSD6E',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: _firebaseOptions);
  } catch (_) {}

  try {
    await SentryFlutter.init(
      (options) {
        options.dsn =
            'https://c1fb08c8f42c4222916ee275e2d99164@app.glitchtip.com/30352';
        options.tracesSampleRate = 1.0;
        options.enableAutoSessionTracking = false;
      },
      appRunner: () => runApp(const LabApp()),
    );
  } catch (_) {
    runApp(const LabApp());
  }
}

class LabApp extends StatelessWidget {
  const LabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Riz Mobile Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) {
          return ItemsScreen(user: snapshot.data!);
        }
        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _signIn(AuthProvider provider) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
    } on FirebaseAuthException catch (e) {
      if (kIsWeb && (e.code == 'popup-blocked' || e.code == 'internal-error')) {
        await FirebaseAuth.instance.signInWithRedirect(provider);
        return;
      }
      setState(() => _error = '${e.code}: ${e.message ?? ""}');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flutter_dash, size: 56, color: Colors.indigoAccent),
                    const SizedBox(height: 16),
                    const Text('Riz Mobile Lab', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Войдите через Google или GitHub', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : () => _signIn(GoogleAuthProvider()),
                        icon: const Icon(Icons.g_mobiledata, size: 28),
                        label: const Text('Войти через Google'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _loading ? null : () => _signIn(GithubAuthProvider()),
                        icon: const Icon(Icons.code),
                        label: const Text('Войти через GitHub'),
                      ),
                    ),
                    if (_loading) ...[const SizedBox(height: 16), const CircularProgressIndicator()],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ItemsScreen extends StatefulWidget {
  final User user;
  const ItemsScreen({super.key, required this.user});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _items = [
    'Веб-страницы на GitHub Pages',
    'Supabase и Firebase',
    'FutureBuilder + Navigator',
    'GetX + Obs + HTTP-запрос',
  ];

  void _addItem() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _items.add(text);
      _controller.clear();
    });
  }

  Future<void> _sendTestError() async {
    try {
      throw Exception('Тестовая ошибка для GlitchTip');
    } catch (error, stackTrace) {
      await Sentry.captureException(error, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Тестовая ошибка отправлена в GlitchTip')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.user.displayName ?? widget.user.email ?? 'Пользователь';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riz Mobile Lab'),
        actions: [
          IconButton(icon: const Icon(Icons.bug_report), onPressed: _sendTestError),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut()),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(userName),
                subtitle: Text(widget.user.email ?? widget.user.uid),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.hourglass_bottom),
                    label: const Text('FutureBuilder'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FutureBuilderScreen())),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    icon: const Icon(Icons.cloud_download),
                    label: const Text('GetX + HTTP'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GetXHttpScreen())),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(hintText: 'Новая запись...', border: OutlineInputBorder()),
                    onSubmitted: (_) => _addItem(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _addItem, child: const Text('Добавить')),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, index) => Card(
                  child: ListTile(
                    title: Text(_items[index]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => setState(() => _items.removeAt(index)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FutureBuilderScreen extends StatefulWidget {
  const FutureBuilderScreen({super.key});

  @override
  State<FutureBuilderScreen> createState() => _FutureBuilderScreenState();
}

class _FutureBuilderScreenState extends State<FutureBuilderScreen> {
  Future<dynamic>? _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _fetchUsers();
  }

  Future<dynamic> _fetchUsers() async {
    final response = await http
        .get(Uri.parse('https://jsonplaceholder.typicode.com/users'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Ошибка: ${response.statusCode}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FutureBuilder + Navigator')),
      body: FutureBuilder<dynamic>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Ошибка: ${snapshot.error}'));
          }
          final users = (snapshot.data as List?) ?? [];
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index] as Map;
              return Card(
                child: ListTile(
                  title: Text('${user['name'] ?? ''}'),
                  subtitle: Text('${user['email'] ?? ''}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => UserDetailScreen(userData: user)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class UserDetailScreen extends StatelessWidget {
  final Map userData;
  const UserDetailScreen({super.key, required this.userData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${userData['name'] ?? 'Детали'}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Email: ${userData['email'] ?? ''}'),
                Text('Телефон: ${userData['phone'] ?? ''}'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Назад'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PostsController extends GetxController {
  final posts = [].obs;
  final isLoading = false.obs;
  final requestCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchPosts();
  }

  Future<void> fetchPosts() async {
    isLoading.value = true;
    try {
      final response = await http
          .get(Uri.parse('https://jsonplaceholder.typicode.com/posts?_limit=10'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        posts.assignAll(jsonDecode(response.body) as List);
        requestCount.value++;
      }
    } finally {
      isLoading.value = false;
    }
  }
}

class GetXHttpScreen extends StatelessWidget {
  const GetXHttpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(PostsController());
    return Scaffold(
      appBar: AppBar(
        title: const Text('GetX + Obs + HTTP'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: c.fetchPosts)],
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text('Постов: ${c.posts.length} | Запросов: ${c.requestCount.value}'),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: c.posts.length,
                itemBuilder: (context, i) {
                  final p = c.posts[i] as Map;
                  return Card(
                    child: ListTile(
                      title: Text('${p['title'] ?? ''}'),
                      subtitle: Text('${p['body'] ?? ''}'),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}
