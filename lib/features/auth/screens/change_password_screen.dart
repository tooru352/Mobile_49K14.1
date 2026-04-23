import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  static const _primary = Color(0xFF192580);

  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final _currentFocus = FocusNode();
  final _newFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _hideCurrentPw = true;
  bool _hideNewPw = true;
  bool _hideConfirmPw = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    _currentFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.changePassword(
        _currentCtrl.text,
        _newCtrl.text,
      );

      if (!mounted) return;

      setState(() => _isLoading = false);
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đổi mật khẩu thành công'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        _isLoading = false;
        if (msg.contains('incorrect') || msg.contains('400')) {
          _errorMessage = 'Mật khẩu hiện tại không đúng.';
        } else if (msg.contains('SocketException') ||
            msg.contains('Connection')) {
          _errorMessage = 'Không thể kết nối server.';
        } else {
          _errorMessage = 'Đổi mật khẩu thất bại. Vui lòng thử lại.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Đổi mật khẩu',
            style: TextStyle(
                color: _primary, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(children: [
            // ── Header icon ────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    color: _primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_outline, color: _primary, size: 36),
                ),
                const SizedBox(height: 12),
                const Text('Bảo mật tài khoản',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _primary)),
                const SizedBox(height: 4),
                Text('Mật khẩu mới phải có ít nhất 6 ký tự',
                    style: TextStyle(
                        fontSize: 13, color: Colors.blueGrey.shade400)),
              ]),
            ),

            const SizedBox(height: 16),

            // ── Form ───────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPasswordField(
                    controller: _currentCtrl,
                    focusNode: _currentFocus,
                    nextFocus: _newFocus,
                    label: 'MẬT KHẨU HIỆN TẠI',
                    hint: 'Nhập mật khẩu hiện tại',
                    isHidden: _hideCurrentPw,
                    onToggle: () =>
                        setState(() => _hideCurrentPw = !_hideCurrentPw),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Vui lòng nhập mật khẩu hiện tại'
                        : null,
                  ),
                  _buildPasswordField(
                    controller: _newCtrl,
                    focusNode: _newFocus,
                    nextFocus: _confirmFocus,
                    label: 'MẬT KHẨU MỚI',
                    hint: 'Nhập mật khẩu mới',
                    isHidden: _hideNewPw,
                    onToggle: () =>
                        setState(() => _hideNewPw = !_hideNewPw),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Vui lòng nhập mật khẩu mới';
                      }
                      if (v.length < 6) {
                        return 'Mật khẩu phải có ít nhất 6 ký tự';
                      }
                      if (v == _currentCtrl.text) {
                        return 'Mật khẩu mới phải khác mật khẩu cũ';
                      }
                      return null;
                    },
                  ),
                  _buildPasswordField(
                    controller: _confirmCtrl,
                    focusNode: _confirmFocus,
                    label: 'XÁC NHẬN MẬT KHẨU MỚI',
                    hint: 'Nhập lại mật khẩu mới',
                    isHidden: _hideConfirmPw,
                    onToggle: () =>
                        setState(() => _hideConfirmPw = !_hideConfirmPw),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleSubmit(),
                    validator: (v) => v != _newCtrl.text
                        ? 'Mật khẩu không khớp'
                        : null,
                  ),

                  // Lỗi từ server
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(children: [
                        Icon(Icons.error_outline,
                            color: Colors.red.shade600, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_errorMessage!,
                              style: TextStyle(
                                  color: Colors.red.shade700, fontSize: 13)),
                        ),
                      ]),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Nút xác nhận ───────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  disabledBackgroundColor: _primary.withOpacity(0.5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('XÁC NHẬN ĐỔI MẬT KHẨU',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, letterSpacing: 0.8)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? nextFocus,
    required String label,
    required String hint,
    required bool isHidden,
    required VoidCallback onToggle,
    required TextInputAction textInputAction,
    required String? Function(String?) validator,
    void Function(String)? onSubmitted,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                  letterSpacing: 1.1)),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            obscureText: isHidden,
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
              hintStyle: TextStyle(color: Colors.blueGrey.shade300, fontSize: 14),
              suffixIcon: IconButton(
                icon: Icon(
                  isHidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: Colors.blueGrey,
                ),
                onPressed: onToggle,
              ),
              filled: true,
              fillColor: Colors.blueGrey.shade50,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _primary, width: 1.5)),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.red.shade300, width: 1)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ]),
      );
}
