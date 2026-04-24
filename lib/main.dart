import 'package:flutter/material.dart';
import 'package:group2_mobile/features/auth/screens/login_screen.dart';
import 'package:group2_mobile/core/widgets/main_screen.dart';
import 'package:group2_mobile/core/services/api_client.dart';
import 'package:group2_mobile/core/services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Kiểm tra token còn lưu không → tự động đăng nhập lại
  Widget home = const LoginScreen();
  final hasToken = await ApiClient.hasToken;
  if (hasToken) {
    try {
      // Gọi /auth/me để xác minh token còn hợp lệ và lấy thông tin user
      await AuthService.getMe();
      home = const MainScreen();
    } catch (_) {
      // Token hết hạn hoặc lỗi → xóa token, về màn hình đăng nhập
      await ApiClient.clearToken();
    }
  }

  runApp(MyApp(home: home));
}

class MyApp extends StatelessWidget {
  final Widget home;
  const MyApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FourPoint Hotel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF192580)),
        useMaterial3: false,
      ),
      home: home,
    );
  }
}
