import 'package:flutter/material.dart';
import 'user_detail.dart';
import '../../../core/services/user_service.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});
  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final Color primaryColor = const Color(0xFF192580);
  final Color backgroundColor = const Color(0xFFF6F6F8);

  String _selectedFilter = 'Tất cả';
  String _searchQuery = '';
  List<dynamic> _employees = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final data = await UserService.getUsers(
        department: (_selectedFilter != 'Tất cả' && _selectedFilter != 'Offline') ? _selectedFilter : null,
        isOnline: _selectedFilter == 'Offline' ? false : null,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
      setState(() { _employees = data; _isLoading = false; });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: Icon(Icons.arrow_back, color: primaryColor), onPressed: () => Navigator.pop(context)),
        title: Row(children: [
          Container(width: 32, height: 32,
              decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(8)),
              alignment: Alignment.center,
              child: const Text('FP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
          const SizedBox(width: 8),
          Text('FourPoint Hotel', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      ),
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(children: [
            TextField(
              onChanged: (v) { setState(() => _searchQuery = v); _load(); },
              decoration: InputDecoration(
                hintText: 'Tìm nhân viên, vai trò...',
                prefixIcon: Icon(Icons.search, color: primaryColor.withOpacity(0.4)),
                filled: true, fillColor: Colors.blueGrey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: ['Tất cả', 'Kỹ thuật', 'Lễ tân', 'Buồng phòng', 'Offline']
                  .map((f) => _filterChip(f)).toList()),
            ),
          ]),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _employees.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.people_outline, size: 56, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text('Không tìm thấy nhân viên', style: TextStyle(color: Colors.grey[500])),
                    ]))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _employees.length,
                        itemBuilder: (_, i) => _buildEmployeeCard(_employees[i] as Map<String, dynamic>),
                      ),
                    ),
        ),
      ]),
    );
  }

  Widget _filterChip(String label) {
    final isActive = _selectedFilter == label;
    return GestureDetector(
      onTap: () { setState(() => _selectedFilter = label); _load(); },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? primaryColor : Colors.blueGrey[50],
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label, style: TextStyle(
          color: isActive ? Colors.white : Colors.blueGrey[600],
          fontSize: 13, fontWeight: FontWeight.w600,
        )),
      ),
    );
  }

  Widget _buildEmployeeCard(Map<String, dynamic> emp) {
    final name = emp['name'] as String? ?? '';
    final jobTitle = emp['jobTitle'] as String? ?? '';
    final department = emp['department'] as String? ?? '';
    final role = emp['role'] as String? ?? 'staff';
    final isOnline = emp['isOnline'] as bool? ?? false;
    final isActive = emp['isActive'] as bool? ?? true;
    final avatar = emp['avatarUrl'] as String?;

    Color roleColor;
    String roleLabel;
    switch (role) {
      case 'admin':
        roleColor = const Color(0xFFD4AF37);
        roleLabel = 'Admin';
        break;
      case 'manager':
        roleColor = primaryColor;
        roleLabel = 'Quản lý';
        break;
      default:
        roleColor = const Color(0xFF2E7D32);
        roleLabel = 'Nhân viên';
    }

    return GestureDetector(
      onTap: () async {
        final updated = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(builder: (_) => UserDetailScreen(user: emp)),
        );
        if (updated != null) _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // Card mờ hơn nếu bị khóa
          color: isActive ? Colors.white : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? Colors.blueGrey.shade50 : Colors.red.shade100,
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: Row(children: [
          Stack(children: [
            // Avatar mờ nếu bị khóa
            Opacity(
              opacity: isActive ? 1.0 : 0.45,
              child: CircleAvatar(
                radius: 26,
                backgroundColor: primaryColor.withOpacity(0.15),
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Text(name.isNotEmpty ? name[0] : '?',
                        style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18))
                    : null,
              ),
            ),
            // Icon khóa thay cho dot online
            if (!isActive)
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  width: 16, height: 16,
                  decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.lock, color: Colors.white, size: 8),
                ),
              )
            else if (isOnline)
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  width: 13, height: 13,
                  decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)),
                ),
              ),
          ]),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isActive
                            ? const Color(0xFF0F172A)
                            : Colors.blueGrey.shade400),
                  ),
                ),
                const SizedBox(width: 6),
                // Badge role
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isActive
                        ? roleColor.withOpacity(0.1)
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isActive ? roleColor : Colors.grey),
                  ),
                ),
                // Badge bị khóa
                if (!isActive) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.lock_outline, size: 9, color: Colors.red.shade600),
                      const SizedBox(width: 3),
                      Text('Bị khóa',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade600)),
                    ]),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(
                jobTitle.isNotEmpty ? jobTitle : department,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.blueGrey[400]),
              ),
              if (department.isNotEmpty && jobTitle.isNotEmpty)
                Text(department,
                    style: TextStyle(fontSize: 11, color: Colors.blueGrey[300])),
            ]),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, color: primaryColor.withOpacity(0.3), size: 20),
        ]),
      ),
    );
  }
}
