import 'package:flutter/material.dart';
import '../../../core/widgets/main_screen.dart';
import '../../../core/services/auth_service.dart';

/// Màn hình đăng ký tài khoản mới.
/// Người dùng nhập họ tên, email, số điện thoại, mật khẩu.
/// Sau khi đăng ký thành công, chuyển thẳng vào [MainScreen].
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // ── Form key để validate toàn bộ các field ────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  // ── Controllers cho từng field ────────────────────────────────────────────
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // ── FocusNodes để chuyển focus giữa các field bằng bàn phím ──────────────
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  // ── Màu sắc ───────────────────────────────────────────────────────────────
  static const _primary = Color(0xFF192580);
  static const _bg = Color(0xFFF6F6F8);

  // ── Trạng thái UI ─────────────────────────────────────────────────────────
  bool _obscurePassword = true; // ẩn/hiện field mật khẩu
  bool _obscureConfirm = true;  // ẩn/hiện field xác nhận mật khẩu (toggle riêng)
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    // Giải phóng tất cả controllers và focus nodes
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  /// Xử lý đăng ký:
  /// 1. Validate form (bao gồm kiểm tra mật khẩu khớp)
  /// 2. Gọi [AuthService.register]
  /// 3. Chuyển sang MainScreen hoặc hiển thị lỗi
  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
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
        if (msg.contains('already') || msg.contains('duplicate')) {
          _errorMessage = 'Email này đã được đăng ký. Vui lòng dùng email khác.';
        } else if (msg.contains('SocketException') ||
            msg.contains('Connection refused')) {
          _errorMessage = 'Không thể kết nối server. Hãy chắc chắn backend đang chạy.';
        } else {
          _errorMessage = 'Đăng ký thất bại. Vui lòng thử lại.';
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
          // Responsive: màn rộng > 850px hiển thị 2 cột
          final isWide = constraints.maxWidth > 850;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: BoxConstraints(maxWidth: isWide ? 960 : 450),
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
                    : _buildForm(),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Logo + mô tả thương hiệu ──────────────────────────────────────────────
  Widget _buildBrand() {
    return Container(
      padding: const EdgeInsets.all(56),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const Text('FP',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18)),
              ),
              const SizedBox(width: 12),
              const Text('FourPoint Hotel',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _primary)),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Gia nhập cộng đồng quản lý\nkhách sạn chuyên nghiệp.\nĐăng ký để bắt đầu ngay.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14, color: Colors.blueGrey.shade400, height: 1.7),
          ),
        ],
      ),
    );
  }

  // ── Form đăng ký ──────────────────────────────────────────────────────────
  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nút quay lại màn hình đăng nhập
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back_ios,
                    size: 14, color: _primary.withOpacity(0.7)),
                Text('Quay lại',
                    style: TextStyle(
                        color: _primary.withOpacity(0.7),
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Đăng ký',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A))),
          const SizedBox(height: 8),
          Text('Tạo tài khoản mới',
              style:
                  TextStyle(color: Colors.blueGrey.shade400, fontSize: 14)),
          const SizedBox(height: 28),

          // Form 5 field: tên, email, phone, mật khẩu, xác nhận
          Form(
            key: _formKey,
            child: Column(
              children: [
                _buildField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  nextFocus: _emailFocus,
                  label: 'Họ và tên',
                  hint: 'Nguyễn Văn A',
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Vui lòng nhập họ và tên';
                    if (v.trim().length < 2) return 'Tên quá ngắn';
                    return null;
                  },
                ),
                _buildField(
                  controller: _emailController,
                  focusNode: _emailFocus,
                  nextFocus: _phoneFocus,
                  label: 'Email',
                  hint: 'ten@fourpoint.com',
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
                  controller: _phoneController,
                  focusNode: _phoneFocus,
                  nextFocus: _passwordFocus,
                  label: 'Số điện thoại',
                  hint: '0912 345 678',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Vui lòng nhập số điện thoại';
                    if (v.trim().length < 9) return 'Số điện thoại không hợp lệ';
                    return null;
                  },
                ),
                // Field mật khẩu — có toggle ẩn/hiện riêng
                _buildPasswordField(
                  controller: _passwordController,
                  focusNode: _passwordFocus,
                  nextFocus: _confirmFocus,
                  label: 'Mật khẩu',
                  hint: 'Ít nhất 6 ký tự',
                  obscure: _obscurePassword,
                  onToggle: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Vui lòng nhập mật khẩu';
                    if (v.length < 6) return 'Mật khẩu phải có ít nhất 6 ký tự';
                    return null;
                  },
                ),
                // Field xác nhận mật khẩu — toggle riêng biệt với field trên
                _buildPasswordField(
                  controller: _confirmController,
                  focusNode: _confirmFocus,
                  label: 'Xác nhận mật khẩu',
                  hint: 'Nhập lại mật khẩu',
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _handleRegister(),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Vui lòng xác nhận mật khẩu';
                    if (v != _passwordController.text) return 'Mật khẩu không khớp';
                    return null;
                  },
                ),
              ],
            ),
          ),

          // Hiển thị lỗi từ server nếu có
          if (_errorMessage != null) ...[
            _buildError(_errorMessage!),
            const SizedBox(height: 16),
          ],

          // Nút đăng ký — disable khi đang loading
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleRegister,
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
                  : const Text('ĐĂNG KÝ NGAY',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            ),
          ),

          const SizedBox(height: 28),

          // Link quay lại đăng nhập
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text.rich(
                TextSpan(
                  text: 'Đã có tài khoản? ',
                  style: TextStyle(
                      color: Colors.blueGrey.shade500, fontSize: 14),
                  children: const [
                    TextSpan(
                      text: 'Đăng nhập',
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

  // ── Text field thông thường ───────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? nextFocus,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    String? Function(String?)? validator,
    void Function(String)? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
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
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            validator: validator,
            onFieldSubmitted: onSubmitted ??
                (_) {
                  if (nextFocus != null) {
                    FocusScope.of(context).requestFocus(nextFocus);
                  }
                },
            decoration: _inputDecoration(hint),
          ),
        ],
      ),
    );
  }

  // ── Password field với toggle ẩn/hiện riêng biệt ─────────────────────────
  /// Mỗi field password có state [obscure] và [onToggle] riêng
  /// để tránh tình trạng toggle 1 field ảnh hưởng field kia.
  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? nextFocus,
    required String label,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    TextInputAction textInputAction = TextInputAction.next,
    String? Function(String?)? validator,
    void Function(String)? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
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
            obscureText: obscure,
            textInputAction: textInputAction,
            validator: validator,
            onFieldSubmitted: onSubmitted ??
                (_) {
                  if (nextFocus != null) {
                    FocusScope.of(context).requestFocus(nextFocus);
                  }
                },
            decoration: _inputDecoration(hint).copyWith(
              suffixIcon: IconButton(
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: Colors.blueGrey.shade300,
                ),
                onPressed: onToggle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Decoration dùng chung cho tất cả input ────────────────────────────────
  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.blueGrey.shade200, fontSize: 14),
      filled: true,
      fillColor: Colors.blueGrey.shade50.withOpacity(0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade300, width: 1)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1.5)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primary, width: 1.5)),
      errorStyle: const TextStyle(fontSize: 12),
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
