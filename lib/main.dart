import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Fingerprint Main Screen',
      home: MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const _channel = MethodChannel('biometric_channel');

  bool keyExists = false;
  String status = "Loading...";

  @override
  void initState() {
    super.initState();
    checkKeyStatus();
  }

  Future<void> checkKeyStatus() async {
    try {
      final Map<dynamic, dynamic> result = await _channel.invokeMethod(
        'validateKey',
      );

      setState(() {
        if (result['success'] == true) {
          keyExists = true;
          status = "Fingerprint Login Aktif ✅";
        } else {
          keyExists = false;
          switch (result['error']) {
            case "NoBiometricEnrolled":
              status =
                  "Tidak ada sidik jari terdaftar ❌\nFingerprint Login dinonaktifkan";
              break;
            case "KeyInvalidated":
              status =
                  "Sidik jari berubah ❌\nHarap aktifkan ulang fingerprint login";
              break;
            case "KeyNotFound":
              status = "Key belum dibuat ❌";
              break;
            default:
              status = "Fingerprint Login Nonaktif ❌\n${result['error'] ?? ''}";
          }
        }
      });
    } catch (e) {
      setState(() {
        keyExists = false;
        status = "Error checking key: $e";
      });
    }
  }

  Future<void> generateKey() async {
    try {
      final Map<dynamic, dynamic> result = await _channel.invokeMethod(
        'generateKey',
      );

      setState(() {
        if (result['success'] == true) {
          keyExists = true;
          status = "Fingerprint Login Aktif ✅";
        } else {
          status = "Gagal generate key: ${result['error'] ?? 'Unknown'}";
        }
      });
    } catch (e) {
      setState(() {
        status = "Error generate key: $e";
      });
    }
  }

  Future<void> validateKey() async {
    try {
      final Map<dynamic, dynamic> result = await _channel.invokeMethod(
        'validateKey',
      );

      setState(() {
        if (result['success'] == true) {
          status = "Login Fingerprint Sukses ✅";
        } else {
          keyExists = false;
          switch (result['error']) {
            case "NoBiometricEnrolled":
              status =
                  "Tidak ada sidik jari terdaftar ❌\nFingerprint Login dinonaktifkan";
              break;
            case "KeyInvalidated":
              status =
                  "Sidik jari berubah ❌\nHarap aktifkan ulang fingerprint login";
              break;
            case "KeyNotFound":
              status = "Key belum dibuat ❌";
              break;
            default:
              status =
                  "Sidik jari tidak valid ❌\n${result['error'] ?? 'Unknown'}";
          }
        }
      });
    } catch (e) {
      setState(() {
        status = "Error validate key: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Fingerprint Main Screen")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Status: $status",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: keyExists ? null : generateKey,
                child: const Text("Aktifkan Fingerprint Login"),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: keyExists ? validateKey : null,
                child: const Text("Login dengan Fingerprint"),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: checkKeyStatus,
                child: const Text("Cek Status Key"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
