import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/auth_service.dart';

class UserDetailScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const UserDetailScreen({super.key, required this.user});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  static const _primary = Color(0xFF192580);
  static const _bg = Color(0xFFF0F2F8);

  static const _departments = [
    'Lễ tân', 'Buồng phòng', 'Kỹ thuật', 'Dịch vụ phòng',
    'Bảo vệ', 'Nhà hàng', 'Kế toán', 'Marketing', 'Quản lý', 'Khác',
  ];

  late Map<String, dynamic> _user;
  bool _isSaving = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _jobTitleCtrl;
  late String _selectedDept;
  String? _selectedManagerId;

  // Role toggles
  late bool _toggleAdmin;
  late bool _toggleManager;
  late bool _toggleStaff; // false = tài khoản bị khóa

  List<dynamic> _allUsers = [];
  bool _loadingUsers = true;

  String get _myRole => AuthService.currentUser?['role'] as String? ?? 'staff';
  bool get _isAdmin => _myRole == 'admin';
  bool get _isManager => _myRole == 'manager';
  // Manager không được sửa tài khoản admin
  bool get _targetIsAdmin => (_user['role'] as String? ?? '') == 'admin';
  bool get _canEditBasic => _isAdmin || (_isManager && !_targetIsAdmin);
  bool get _canEditRole => _isAdmin;
  bool get _canLock => _isAdmin || (_isManager && !_targetIsAdmin);

  @override
  void initState() {
    super.initState();
    _user = Map<String, dynamic>.from(widget.user);
    _initFields();
    _loadAllUsers();
  }

  void _initFields() {
    _nameCtrl = TextEditingController(text: _user['name'] as String? ?? '');
    _emailCtrl = TextEditingController(text: _user['email'] as String? ?? '');
    _phoneCtrl = TextEditingController(text: _user['phone'] as String? ?? '');
    _jobTitleCtrl = TextEditingController(text: _user['jobTitle'] as String? ?? '');
    _selectedDept = _departments.contains(_user['department'])
        ? _user['department'] as String
        : 'Khác';
    final mgr = _user['managerId'];
    _selectedManagerId = mgr is Map ? mgr['_id'] as String? : mgr as String?;

    final role = _user['role'] as String? ?? 'staff';
    final active = _user['isActive'] as bool? ?? true;
    _toggleAdmin = role == 'admin';
    _toggleManager = role == 'manager' || role == 'admin';
    _toggleStaff = active;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _jobTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAllUsers() async {
    try {
      final data = await UserService.getUsers();
      setState(() {
        _allUsers = data.where((u) => (u as Map)['_id'] != _user['_id']).toList();
        _loadingUsers = false;
      });
    } catch (_) {
      setState(() => _loadingUsers = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'department': _selectedDept,
        'jobTitle': _jobTitleCtrl.text.trim(),
        'managerId': _selectedManagerId,
        'isActive': _toggleStaff,
      };
      // Chỉ admin mới gửi role
      if (_canEditRole) {
        String newRole = 'staff';
        if (_toggleAdmin) newRole = 'admin';
        else if (_toggleManager) newRole = 'manager';
        payload['role'] = newRole;
      }

      final updated = await UserService.updateUser(_user['_id'] as String, payload);
      setState(() {
        _user = updated;
        _isSaving = false;
        _initFields();
      });
      _showSnack('Lưu thay đổi thành công');
    } catch (e) {
      setState(() => _isSaving = false);
      _showSnack(
        e.toString().contains('403')
            ? 'Bạn không có quyền thực hiện thao tác này'
            : 'Lỗi: ${e.toString()}',
        isError: true,
      );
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

  void _confirmLock() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Khóa tài khoản?'),
        content: Text(
          'Tắt Staff sẽ khóa tài khoản của ${_user['name']}. '
          'Họ sẽ không thể đăng nhập cho đến khi được mở lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _toggleStaff = false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('Khóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _user['name'] as String? ?? '';
    final jobTitle = _user['jobTitle'] as String? ?? '';
    final avatar = _user['avatarUrl'] as String?;
    final initials = name.trim().isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _primary),
          onPressed: () => Navigator.pop(context, _user),
        ),
        title: const Text(
          'User Details',
          style: TextStyle(color: _primary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),

      // ── Nút Save ở dưới — chỉ hiện khi có quyền ──────────────────────────
      bottomNavigationBar: _canEditBasic || _canLock
          ? Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              color: _bg,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline,
                        color: Colors.white, size: 20),
                label: Text(
                  _isSaving ? 'Đang lưu...' : 'Save Changes',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  disabledBackgroundColor: _primary.withOpacity(0.5),
                  minimumSize: const Size(double.infinity, 54),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
              ),
            )
          : null,

      body: SingleChildScrollView(
        child: Column(children: [
          // ── Avatar header ─────────────────────────────────────────────────
          Builder(builder: (context) {
            final isActive = _user['isActive'] as bool? ?? true;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(children: [
                Stack(children: [
                  Opacity(
                    opacity: isActive ? 1.0 : 0.5,
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: _primary.withOpacity(0.12),
                      backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                      child: avatar == null
                          ? Text(initials,
                              style: const TextStyle(
                                  color: _primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 26))
                          : null,
                    ),
                  ),
                  if (!isActive)
                    Positioned(
                      bottom: 2, right: 2,
                      child: Container(
                        width: 22, height: 22,
                        decoration: BoxDecoration(
                            color: Colors.red.shade500,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2)),
                        child: const Icon(Icons.lock, color: Colors.white, size: 11),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                Text(name,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isActive
                            ? const Color(0xFF0F172A)
                            : Colors.blueGrey.shade400)),
                const SizedBox(height: 4),
                Text(jobTitle,
                    style: TextStyle(
                        fontSize: 13, color: Colors.blueGrey.shade500)),
                // Badge bị khóa
                if (!isActive) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.lock_outline, size: 12, color: Colors.red.shade600),
                      const SizedBox(width: 4),
                      Text('Tài khoản bị khóa',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade600)),
                    ]),
                  ),
                ],
                // Thông báo manager không có quyền sửa admin
                if (_isManager && _targetIsAdmin) ...[
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.info_outline, size: 14, color: Colors.orange.shade700),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Bạn không có quyền chỉnh sửa tài khoản Admin',
                          style: TextStyle(fontSize: 12, color: Colors.orange.shade700),
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
            );
          }),

          // ── PERSONAL INFO ─────────────────────────────────────────────────
          _sectionLabel('PERSONAL INFO'),
          _infoCard([
            _infoRow(
              label: 'FULL NAME',
              ctrl: _nameCtrl,
              editable: _isAdmin, // chỉ admin sửa tên
            ),
            _divider(),
            _infoRow(
              label: 'EMAIL ADDRESS',
              ctrl: _emailCtrl,
              editable: false, // email không ai sửa được
            ),
            _divider(),
            _infoRow(
              label: 'PHONE NUMBER',
              ctrl: _phoneCtrl,
              editable: _isAdmin,
            ),
          ]),

          const SizedBox(height: 20),

          // ── ORGANIZATION ──────────────────────────────────────────────────
          _sectionLabel('ORGANIZATION'),
          _infoCard([
            _deptRow(),
            _divider(),
            _jobTitleRow(),
            _divider(),
            _managerRow(),
          ]),

          const SizedBox(height: 20),

          // ── USER ROLES ────────────────────────────────────────────────────
          // Admin: thấy cả 3 toggle (Admin, Manager, Staff)
          // Manager: chỉ thấy Staff toggle (để khóa tài khoản)
          if (_canEditRole || _canLock) ...[
            _sectionLabel('USER ROLES'),
            _infoCard([
              if (_canEditRole) ...[
                _roleToggle(
                  icon: Icons.shield_outlined,
                  iconBg: const Color(0xFFFFF3CD),
                  iconColor: const Color(0xFFD4AF37),
                  title: 'Admin',
                  subtitle: 'System-wide configuration access',
                  value: _toggleAdmin,
                  activeColor: const Color(0xFFD4AF37),
                  onChanged: (v) => setState(() {
                    _toggleAdmin = v;
                    if (v) _toggleManager = true;
                  }),
                ),
                _divider(),
                _roleToggle(
                  icon: Icons.people_outline,
                  iconBg: const Color(0xFFE8EAF6),
                  iconColor: _primary,
                  title: 'Manager',
                  subtitle: 'Team oversight and approval rights',
                  value: _toggleManager,
                  activeColor: _primary,
                  onChanged: (v) => setState(() {
                    _toggleManager = v;
                    if (!v) _toggleAdmin = false;
                  }),
                ),
                _divider(),
              ],
              _roleToggle(
                icon: Icons.badge_outlined,
                iconBg: const Color(0xFFE8F5E9),
                iconColor: const Color(0xFF2E7D32),
                title: 'Staff',
                subtitle: _toggleStaff
                    ? 'Tài khoản đang hoạt động'
                    : 'Tài khoản đang bị khóa',
                value: _toggleStaff,
                activeColor: const Color(0xFF4CAF50),
                onChanged: (v) {
                  if (!v) {
                    _confirmLock();
                  } else {
                    setState(() => _toggleStaff = true);
                  }
                },
              ),
            ]),
            const SizedBox(height: 20),
          ],
        ]),
      ),
    );
  }

  // ── Section label ──────────────────────────────────────────────────────────
  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(left: 20, bottom: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey.shade400,
                  letterSpacing: 1.2)),
        ),
      );

  // ── White card ─────────────────────────────────────────────────────────────
  Widget _infoCard(List<Widget> children) => Container(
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
        child: Column(children: children),
      );

  // ── Info row — label trên, value dưới, căn đều ────────────────────────────
  Widget _infoRow({
    required String label,
    required TextEditingController ctrl,
    bool editable = false,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label cố định chiều rộng để căn đều
            SizedBox(
              width: 130,
              child: Text(
                label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey.shade400,
                    letterSpacing: 0.5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: editable
                  ? TextField(
                      controller: ctrl,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        hintText: 'Nhập $label',
                        hintStyle: TextStyle(
                            color: Colors.blueGrey.shade300, fontSize: 14),
                      ),
                    )
                  : Text(
                      ctrl.text.isNotEmpty ? ctrl.text : '—',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                    ),
            ),
          ],
        ),
      );

  // ── JobTitle row ───────────────────────────────────────────────────────────
  Widget _jobTitleRow() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 130,
              child: Text(
                'CHỨC VỤ',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey.shade400,
                    letterSpacing: 0.5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _canEditBasic
                  ? TextField(
                      controller: _jobTitleCtrl,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        hintText: 'VD: Lễ tân, Kỹ thuật viên...',
                        hintStyle: TextStyle(
                            color: Colors.blueGrey.shade300, fontSize: 14),
                      ),
                    )
                  : Text(
                      _jobTitleCtrl.text.isNotEmpty ? _jobTitleCtrl.text : '—',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                    ),
            ),
          ],
        ),
      );

  // ── Department row ─────────────────────────────────────────────────────────
  Widget _deptRow() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 130,
              child: Text(
                'DEPARTMENT',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey.shade400,
                    letterSpacing: 0.5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _canEditBasic
                  ? DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDept,
                        isExpanded: true,
                        isDense: true,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0F172A)),
                        icon: Icon(Icons.keyboard_arrow_down,
                            color: Colors.blueGrey.shade400, size: 18),
                        onChanged: (v) => setState(() => _selectedDept = v!),
                        items: _departments
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                      ),
                    )
                  : Text(
                      _selectedDept,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                    ),
            ),
          ],
        ),
      );

  // ── Manager row ────────────────────────────────────────────────────────────
  Widget _managerRow() {
    final mgr = _user['managerId'];
    final mgrName = mgr is Map ? mgr['name'] as String? ?? '—' : '—';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              'MANAGER',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey.shade400,
                  letterSpacing: 0.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _canEditBasic && !_loadingUsers
                ? DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedManagerId,
                      isExpanded: true,
                      isDense: true,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A)),
                      icon: Icon(Icons.keyboard_arrow_down,
                          color: Colors.blueGrey.shade400, size: 18),
                      onChanged: (v) => setState(() => _selectedManagerId = v),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('— Không có —',
                              style: TextStyle(color: Colors.blueGrey)),
                        ),
                        ..._allUsers.map((u) {
                          final m = u as Map<String, dynamic>;
                          final uName = m['name'] as String? ?? '';
                          final uTitle = m['jobTitle'] as String? ?? '';
                          return DropdownMenuItem<String>(
                            value: m['_id'] as String,
                            child: Text(
                              uTitle.isNotEmpty ? '$uName — $uTitle' : uName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                          );
                        }),
                      ],
                    ),
                  )
                : Text(
                    mgrName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0F172A)),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Role toggle ────────────────────────────────────────────────────────────
  Widget _roleToggle({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required Color activeColor,
    required void Function(bool) onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A))),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 12, color: Colors.blueGrey.shade400)),
            ]),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: activeColor,
            onChanged: onChanged,
          ),
        ]),
      );

  Widget _divider() =>
      Divider(height: 1, indent: 20, endIndent: 20, color: Colors.grey.shade100);
}
