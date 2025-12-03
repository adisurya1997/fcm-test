import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

/// ==============================
/// 🔥 Firebase Config
/// ==============================
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyCYs4MgF2o5LhBtY9QXRITo7YYP-EGMNXo',
      appId: '1:998848844440:android:92cb83d4f4208ec577b6ed',
      messagingSenderId: '998848844440',
      projectId: 'emas-b77cc',
      storageBucket: 'emas-b77cc.appspot.com',
    );
  }
}

/// ==============================
/// 🔥 Background Handler
/// ==============================
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print("📌 BG Message: ${message.data}");
}

/// ==============================
/// 🔥 Main
/// ==============================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

/// ==============================
/// 🔥 UI + FCM Logic
/// ==============================
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _token;
  String _lastMessage = "Belum ada pesan";

  @override
  void initState() {
    super.initState();
    initFCM();
  }

  Future<void> initFCM() async {
    final messaging = FirebaseMessaging.instance;

    // Permission (iOS only)
    await messaging.requestPermission();

    // Ambil token Android
    final token = await messaging.getToken();
    setState(() => _token = token);

    print("🔥 TOKEN: $token");

    if (token != null) {
      await sendTokenToLaravel(token);
    }

    // 📩 Foreground listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title = message.notification?.title ?? message.data['title'];
      final body  = message.notification?.body  ?? message.data['body'];

      if (title != null && body != null) {
        setState(() {
          _lastMessage = "[$title] $body";
        });
      }

      print("📩 Foreground: ${message.data}");
    });

    // 📌 Message tap open app
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("📌 Tap notification: ${message.data}");
    });

    // 📌 From terminated state
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      setState(() {
        _lastMessage = "Dari terminated: ${initial.data}";
      });
    }
  }

  /// ==============================
  /// 🔥 Send token ke Laravel
  /// ==============================
  Future<void> sendTokenToLaravel(String token) async {
    final url = Uri.parse("http://10.0.2.2:8000/fcm/register-token");

    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "token": token,
          "platform": "android",
          "device": "emulator",
        }),
      );

      print("📤 Laravel response: ${res.body}");
    } catch (e) {
      print("❌ Send token error: $e");
    }
  }

  /// ==============================
  /// 🔥 UI
  /// ==============================
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text("Flutter + FCM Observer CRUD")),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("FCM Token:", style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(_token ?? "Mengambil token..."),

              const SizedBox(height: 30),

              const Text("Pesan CRUD terakhir:", style: TextStyle(fontWeight: FontWeight.bold)),
              Text(_lastMessage),
            ],
          ),
        ),
      ),
    );
  }
}
