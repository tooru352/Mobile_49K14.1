import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'user_management.dart';
import 'profile_screen.dart';
import 'change_password_screen.dart';
import '../../../core/services/auth_service.dart';
import '../../task/screens/task_dashboard_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _primary = Color(0xFF192580);

  // Reload lại UI khi quay về từ ProfileScreen
  void _goToProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    // Quay lại → setState để rebuild avatar/tên mới
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final role = user?['role'] as String? ?? 'staff';
    final canManage = role == 'admin' || role == 'manager';
    final name = user?['name'] as String? ?? 'Người dùng';
    final jobTitle = user?['jobTitle'] as String? ?? role;
    final avatar = user?['avatarUrl'] as String?;
    final initials = name.trim().isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Tài khoản',
          style: TextStyle(
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: Column(children: [
        // ── Profile header ───────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(children: [
            CircleAvatar(
              radius: 35,
              backgroundColor: _primary,
              backgroundImage: avatar != null ? NetworkImage(avatar) : null,
              child: avatar == null
                  ? Text(initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18))
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text(jobTitle,
                      style: TextStyle(
                          fontSize: 14,
                          color: Colors.blueGrey.shade400,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ]),
        ),

        const SizedBox(height: 8),
        Expanded(
          child: ListView(children: [
            _sectionTitle('TÀI KHOẢN'),
            _item(
              icon: Icons.person_outline,
              title: 'Thông tin cá nhân',
              onTap: _goToProfile, // dùng method riêng để setState sau khi pop
            ),
            _item(
              icon: Icons.lock_outline,
              title: 'Đổi mật khẩu',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              ),
            ),
            const SizedBox(height: 16),
            _sectionTitle('QUẢN LÝ'),
            _item(
              icon: Icons.assignment_outlined,
              title: 'Quản lý công việc',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TaskDashboardScreen()),
              ),
            ),
            if (canManage) ...[
              _item(
                icon: Icons.badge_outlined,
                title: 'Quản lý người dùng',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DirectoryScreen()),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Đăng xuất
            ListTile(
              onTap: () async {
                await AuthService.logout();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.logout, color: Colors.red, size: 24),
              title: const Text('Đăng xuất',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.red)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Text(title,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
                letterSpacing: 1.1)),
      );

  Widget _item({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) =>
      ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading: Icon(icon, color: _primary, size: 24),
        title: Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B))),
        trailing: const Icon(Icons.chevron_right, color: Colors.blueGrey, size: 20),
        shape: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      );
}
