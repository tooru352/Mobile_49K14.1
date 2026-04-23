import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/upload_service.dart';
import '../../../core/services/api_client.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _primary = Color(0xFF192580);
  static const _bg = Color(0xFFF6F6F8);

  late TextEditingController _phoneCtrl;
  late TextEditingController _jobTitleCtrl;
  bool _isSaving = false;
  bool _isLoadingProfile = true;

  // Web: dùng bytes. Mobile: dùng File
  File? _pickedFile;
  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    // Khởi tạo từ cache trước để hiển thị ngay
    _initFromCache();
    // Sau đó fetch mới nhất từ server
    _loadProfile();
  }

  void _initFromCache() {
    final user = AuthService.currentUser;
    _phoneCtrl = TextEditingController(text: user?['phone'] as String? ?? '');
    _jobTitleCtrl = TextEditingController(text: user?['jobTitle'] as String? ?? '');
    final raw = user?['avatarUrl'] as String?;
    _avatarUrl = raw != null ? ApiClient.resolveUrl(raw) : null;
  }

  Future<void> _loadProfile() async {
    try {
      await AuthService.getMe();
      if (!mounted) return;
      final user = AuthService.currentUser;
      final raw = user?['avatarUrl'] as String?;
      setState(() {
        _phoneCtrl.text = user?['phone'] as String? ?? '';
        _jobTitleCtrl.text = user?['jobTitle'] as String? ?? '';
        _avatarUrl = raw != null ? ApiClient.resolveUrl(raw) : null;
        _isLoadingProfile = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _jobTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb, // trên web cần bytes
      );
      if (result == null || result.files.isEmpty) return;
      final f = result.files.single;

      if (kIsWeb) {
        if (f.bytes == null) {
          _showSnack('Không thể đọc ảnh', isError: true);
          return;
        }
        setState(() {
          _pickedBytes = Uint8List.fromList(f.bytes!);
          _pickedFileName = f.name;
          _pickedFile = null;
        });
      } else {
        if (f.path == null) {
          _showSnack('Không thể đọc ảnh', isError: true);
          return;
        }
        setState(() {
          _pickedFile = File(f.path!);
          _pickedBytes = null;
          _pickedFileName = null;
        });
      }
    } catch (e) {
      _showSnack('Lỗi chọn ảnh: $e', isError: true);
    }
  }

  bool get _hasNewAvatar =>
      (kIsWeb && _pickedBytes != null) || (!kIsWeb && _pickedFile != null);

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final userId = AuthService.currentUser?['_id'] as String?;
      if (userId == null) throw Exception('Không tìm thấy tài khoản');

      String? uploadedUrl;
      if (_hasNewAvatar) {
        if (kIsWeb) {
          uploadedUrl = await UploadService.uploadImageBytes(
              _pickedBytes!, _pickedFileName ?? 'avatar.jpg');
        } else {
          uploadedUrl = await UploadService.uploadImage(_pickedFile!);
        }
        if (uploadedUrl == null) throw Exception('Không thể tải ảnh lên server');
      }

      final payload = <String, dynamic>{
        'phone': _phoneCtrl.text.trim(),
        'jobTitle': _jobTitleCtrl.text.trim(),
        if (uploadedUrl != null) 'avatarUrl': uploadedUrl,
      };

      final updated = await UserService.updateUser(userId, payload);

      // Cập nhật currentUser trong memory
      AuthService.currentUser?['phone'] = updated['phone'];
      AuthService.currentUser?['jobTitle'] = updated['jobTitle'];
      if (uploadedUrl != null) {
        AuthService.currentUser?['avatarUrl'] = uploadedUrl;
      }

      setState(() {
        if (uploadedUrl != null) {
          // Lưu full URL để hiển thị ngay
          _avatarUrl = ApiClient.resolveUrl(uploadedUrl);
        }
        _pickedFile = null;
        _pickedBytes = null;
        _pickedFileName = null;
        _isSaving = false;
      });
      _showSnack('Cập nhật thành công');
    } catch (e) {
      setState(() => _isSaving = false);
      _showSnack('Lỗi: ${e.toString()}', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  ImageProvider? get _avatarImage {
    if (kIsWeb && _pickedBytes != null) {
      return MemoryImage(_pickedBytes!);
    }
    if (!kIsWeb && _pickedFile != null) return FileImage(_pickedFile!);
    if (_avatarUrl != null) return NetworkImage(_avatarUrl!);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final name = user?['name'] as String? ?? '';
    final email = user?['email'] as String? ?? '';
    final jobTitle = user?['jobTitle'] as String? ?? '';
    final department = user?['department'] as String? ?? '';
    final initials = name.trim().isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Thông tin cá nhân',
            style: TextStyle(
                color: _primary, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          if (_isLoadingProfile)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _primary),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(children: [
          // ── Avatar ────────────────────────────────────────────────────────
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(children: [
              Stack(children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: _primary.withOpacity(0.12),
                  backgroundImage: _avatarImage,
                  child: _avatarImage == null
                      ? Text(initials,
                          style: const TextStyle(
                              color: _primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 26))
                      : null,
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: GestureDetector(
                    onTap: _pickAvatar,
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                          color: _primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2)),
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Text(name,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A))),
              const SizedBox(height: 4),
              Text(jobTitle.isNotEmpty ? jobTitle : department,
                  style: TextStyle(
                      fontSize: 13, color: Colors.blueGrey.shade400)),
              if (_hasNewAvatar) ...[
                const SizedBox(height: 8),
                Text('Ảnh mới chưa được lưu',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade600,
                        fontStyle: FontStyle.italic)),
              ],
            ]),
          ),

          const SizedBox(height: 16),

          // ── Card thông tin — tất cả trong 1 card ─────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(children: [
              _readOnlyRow(Icons.person_outline, 'Họ và tên', name),
              _divider(),
              _readOnlyRow(Icons.email_outlined, 'Email', email),
              _divider(),
              _readOnlyRow(Icons.work_outline, 'Chức vụ',
                  jobTitle.isNotEmpty ? jobTitle : '—'),
              _divider(),
              _readOnlyRow(Icons.business_outlined, 'Bộ phận',
                  department.isNotEmpty ? department : '—'),
              _divider(),
              _editableRow(Icons.phone_outlined, 'Số điện thoại',
                  _phoneCtrl, TextInputType.phone),
              _divider(),
              _editableRow(Icons.badge_outlined, 'Chức vụ',
                  _jobTitleCtrl, TextInputType.text,
                  hint: 'VD: Lễ tân, Kỹ thuật viên...'),
            ]),
          ),

          const SizedBox(height: 24),

          // ── Nút lưu ───────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_outlined,
                      color: Colors.white, size: 20),
              label: Text(
                _isSaving ? 'Đang lưu...' : 'Lưu thay đổi',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                disabledBackgroundColor: _primary.withOpacity(0.5),
                minimumSize: const Size(double.infinity, 52),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _readOnlyRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          Icon(icon, color: Colors.blueGrey, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey.shade400,
                      letterSpacing: 0.8)),
              const SizedBox(height: 3),
              Text(value,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF0F172A))),
            ]),
          ),
          Icon(Icons.lock_outline, size: 14, color: Colors.blueGrey.shade300),
        ]),
      );

  Widget _editableRow(
    IconData icon,
    String label,
    TextEditingController ctrl,
    TextInputType keyboardType, {
    String? hint,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          Icon(icon, color: Colors.blueGrey, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey.shade400,
                      letterSpacing: 0.8)),
              const SizedBox(height: 3),
              TextField(
                controller: ctrl,
                keyboardType: keyboardType,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  hintText: hint ?? 'Nhập $label',
                  hintStyle:
                      TextStyle(color: Colors.blueGrey.shade300, fontSize: 14),
                ),
              ),
            ]),
          ),
          Icon(Icons.edit_outlined, size: 14, color: _primary.withOpacity(0.4)),
        ]),
      );

  Widget _divider() =>
      Divider(height: 1, indent: 20, endIndent: 20, color: Colors.grey.shade100);
}
