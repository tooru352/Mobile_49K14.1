import 'package:flutter/material.dart';
import 'package:group2_mobile/features/auth/screens/login_screen.dart';
import 'package:group2_mobile/core/services/api_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Xóa token mỗi lần khởi động app → bắt buộc đăng nhập lại
  await ApiClient.clearToken();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FourPoint Hotel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF192580)),
        useMaterial3: false,
      ),
      home: const LoginScreen(),
    );
  }
}
