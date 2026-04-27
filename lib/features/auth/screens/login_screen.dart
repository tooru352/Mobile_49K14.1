import 'package:flutter/material.dart';
import 'register_screen.dart';
import '../../../core/widgets/main_screen.dart';
import '../../../core/services/auth_service.dart';

/// Màn hình đăng nhập.
/// Người dùng nhập email + mật khẩu để xác thực với backend.
/// Sau khi đăng nhập thành công, chuyển sang [MainScreen].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ── Form key để validate ──────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  // ── Controllers & FocusNodes ──────────────────────────────────────────────
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  // ── Màu sắc ───────────────────────────────────────────────────────────────
  static const _primary = Color(0xFF192580);
  static const _bg = Color(0xFFF6F6F8);

  // ── Trạng thái UI ─────────────────────────────────────────────────────────
  bool _obscure = true;       // ẩn/hiện mật khẩu
  bool _isLoading = false;    // đang gọi API
  String? _errorMessage;      // thông báo lỗi từ server

  @override
  void dispose() {
    // Giải phóng tài nguyên khi widget bị hủy
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Xử lý đăng nhập:
  /// 1. Validate form
  /// 2. Gọi [AuthService.login]
  /// 3. Chuyển sang MainScreen hoặc hiển thị lỗi
  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        _isLoading = false;
        // Phân loại lỗi để hiển thị thông báo phù hợp
        if (msg.contains('SocketException') ||
            msg.contains('Connection refused') ||
            msg.contains('Network')) {
          _errorMessage = 'Không thể kết nối server. Hãy chắc chắn backend đang chạy.';
        } else if (msg.contains('401') || msg.contains('Invalid')) {
          _errorMessage = 'Email hoặc mật khẩu không đúng.';
        } else if (msg.contains('403') || msg.contains('deactivated')) {
          _errorMessage = 'Tài khoản đã bị vô hiệu hóa.';
        } else {
          _errorMessage = 'Đăng nhập thất bại. Vui lòng thử lại.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Responsive: màn rộng > 850px hiển thị 2 cột (brand + form)
          final isWide = constraints.maxWidth > 850;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                constraints: BoxConstraints(maxWidth: isWide ? 900 : 450),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: isWide
                    ? IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _buildBrand()),
                            VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: Colors.blueGrey.shade50),
                            Expanded(child: _buildForm()),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildBrand(),
                          _buildForm(),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Logo + tên thương hiệu ────────────────────────────────────────────────
  Widget _buildBrand() {
    return Container(
      padding: const EdgeInsets.all(48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: _primary,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const Text('FP',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24)),
          ),
          const SizedBox(height: 16),
          const Text('FourPoint Hotel',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _primary)),
        ],
      ),
    );
  }

  // ── Form đăng nhập ────────────────────────────────────────────────────────
  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: Text('Đăng nhập',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A))),
          ),
          const SizedBox(height: 32),

          // Form với 2 field: email và mật khẩu
          Form(
            key: _formKey,
            child: Column(
              children: [
                _buildField(
                  controller: _emailController,
                  focusNode: _emailFocus,
                  nextFocus: _passwordFocus,
                  label: 'Email',
                  hint: 'Email của bạn',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Vui lòng nhập email';
                    if (!RegExp(r'^[\w\.\-]+@[\w\-]+\.\w+$').hasMatch(v.trim())) {
                      return 'Email không hợp lệ';
                    }
                    return null;
                  },
                ),
                _buildField(
                  controller: _passwordController,
                  focusNode: _passwordFocus,
                  label: 'Mật khẩu',
                  hint: 'Mật khẩu',
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _handleLogin(),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Vui lòng nhập mật khẩu';
                    return null;
                  },
                ),
              ],
            ),
          ),

          // Quên mật khẩu
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Tính năng đang được phát triển'),
                    backgroundColor: Colors.orange,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Text(
                'Quên mật khẩu?',
                style: TextStyle(
                  color: Colors.blueGrey.shade500,
                  fontSize: 13,
                ),
              ),
            ),
          ),

          // Hiển thị lỗi nếu có
          if (_errorMessage != null) ...[
            _buildError(_errorMessage!),
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 8),

          // Nút đăng nhập — disable khi đang loading
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _primary.withOpacity(0.6),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : const Text('Đăng nhập',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),

          const SizedBox(height: 28),

          // Link chuyển sang màn hình đăng ký
          Center(
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: Text.rich(
                TextSpan(
                  text: 'Chưa có tài khoản? ',
                  style: TextStyle(
                      color: Colors.blueGrey.shade500, fontSize: 14),
                  children: const [
                    TextSpan(
                      text: 'Đăng ký ngay',
                      style: TextStyle(
                          color: _primary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Input field dùng chung ────────────────────────────────────────────────
  /// [isPassword] = true sẽ thêm nút toggle ẩn/hiện mật khẩu.
  /// [nextFocus] là FocusNode của field tiếp theo khi nhấn Next trên bàn phím.
  Widget _buildField({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? nextFocus,
    required String label,
    required String hint,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    String? Function(String?)? validator,
    void Function(String)? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: Colors.blueGrey,
                  letterSpacing: 1.2)),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            obscureText: isPassword && _obscure,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            validator: validator,
            onFieldSubmitted: onSubmitted ??
                (_) {
                  if (nextFocus != null) {
                    FocusScope.of(context).requestFocus(nextFocus);
                  }
                },
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
                  TextStyle(color: Colors.blueGrey.shade200, fontSize: 14),
              // Nút toggle ẩn/hiện mật khẩu
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: Colors.blueGrey.shade300,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )
                  : null,
              filled: true,
              fillColor: Colors.blueGrey.shade50.withOpacity(0.6),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.red.shade300, width: 1)),
              focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.red.shade400, width: 1.5)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _primary, width: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Hộp thông báo lỗi ────────────────────────────────────────────────────
  Widget _buildError(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade600, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
