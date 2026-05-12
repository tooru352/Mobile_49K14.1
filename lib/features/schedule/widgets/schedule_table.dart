import 'package:flutter/material.dart';
import '../models/schedule_data.dart';
import '../../../core/services/schedule_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/models/schedule_model.dart';

const List<String> _dayLabels = ['THỨ 2', 'THỨ 3', 'THỨ 4', 'THỨ 5', 'THỨ 6', 'THỨ 7', 'CN'];
const double _nameColWidth = 160.0;
const double _dayColWidth  = 52.0;
const double _rowHeight    = 52.0;
const double _headerHeight = 36.0;

class ScheduleTable extends StatefulWidget {
  final DateTime weekStart;
  final void Function(bool hasSchedule)? onScheduleLoaded;
  const ScheduleTable({super.key, required this.weekStart, this.onScheduleLoaded});

  @override
  State<ScheduleTable> createState() => _ScheduleTableState();
}

class _ScheduleTableState extends State<ScheduleTable> {
  ScheduleModel? _schedule;
  bool _loading = true;
  final ScrollController _hScroll = ScrollController();

  // Danh sách employees hiển thị (từ schedule hoặc all staff)
  List<Map<String, dynamic>> _displayUsers = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void didUpdateWidget(ScheduleTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekStart != widget.weekStart) {
      _fetchData();
    }
  }

  @override
  void dispose() {
    _hScroll.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);
    try {
      // Fetch schedule trước
      final scheduleResult = await ScheduleService.getByWeek(widget.weekStart);
      
      List<Map<String, dynamic>> displayUsers;
      if (scheduleResult != null) {
        // Nếu có schedule, dùng employees từ schedule (giữ nguyên thứ tự)
        final shifts = scheduleResult.shifts.map((s) => s.days).toList();
        ScheduleStore.save(widget.weekStart, shifts);
        
        displayUsers = scheduleResult.shifts
            .map((s) => {
              'name': s.employee.name,
              '_id': s.employee.id,
              'role': s.employee.jobTitle ?? 'Staff',
              'avatarUrl': s.employee.avatarUrl,
            })
            .toList();
      } else {
        // Nếu chưa có schedule, fetch all staff và sort
        final users = await UserService.getUsers();
        displayUsers = users
            .map((u) => u as Map<String, dynamic>)
            .where((u) => u['role'] == 'staff')
            .toList();
        displayUsers.sort((a, b) =>
            (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      }
      
      if (mounted) {
        widget.onScheduleLoaded?.call(scheduleResult != null);
        setState(() {
          _displayUsers = displayUsers;
          _schedule = scheduleResult;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        widget.onScheduleLoaded?.call(ScheduleStore.has(widget.weekStart));
        setState(() { _loading = false; });
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchUsers() async {
    try {
      final users = await UserService.getUsers();
      return users.map((u) => u as Map<String, dynamic>).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Luôn dùng _displayUsers làm danh sách hiển thị
    // Nếu có schedule, shifts đã được map đúng thứ tự từ _fetchData
    final shiftsMap = <String, List<String?>>{};
    if (_schedule != null) {
      for (final s in _schedule!.shifts) {
        shiftsMap[s.employee.id] = s.days;
      }
    }

    final rowCount = _displayUsers.length;

    if (rowCount == 0) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text('Không có dữ liệu nhân viên',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final totalHeight = _headerHeight + _rowHeight * rowCount;
    return SizedBox(
      height: totalHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _nameColWidth,
            child: Column(
              children: [
                _nameHeader(),
                ...List.generate(rowCount, (i) {
                  final user = _displayUsers[i];
                  final name = user['name'] ?? '';
                  const sub = 'Staff';
                  return _nameCell(name, sub);
                }),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _dayColWidth * _dayLabels.length,
                child: Column(
                  children: [
                    _dayHeaderRow(),
                    ...List.generate(rowCount, (i) {
                      final userId = _displayUsers[i]['_id'] ?? '';
                      final days = shiftsMap[userId];
                      return SizedBox(
                        height: _rowHeight,
                        child: Row(
                          children: List.generate(_dayLabels.length, (d) {
                            String? shift;
                            if (days != null && d < days.length) {
                              final v = days[d];
                              shift = (v == null || v.isEmpty) ? null : v;
                            }
                            return Container(
                              width: _dayColWidth,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
                              ),
                              alignment: Alignment.center,
                              child: shift == null
                                  ? Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFFCDD5E0), width: 1.2),
                                      ),
                                      child: const Center(
                                        child: Text('---',
                                            style: TextStyle(
                                                color: Color(0xFF8FA3BF),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                letterSpacing: 2)),
                                      ),
                                    )
                                  : _ShiftBadge(shift: shift),
                            );
                          }),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nameHeader() => Container(
        height: _headerHeight,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        child: const Text('NHÂN VIÊN',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)),
      );

  Widget _nameCell(String name, String sub) => Container(
        height: _rowHeight,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.centerLeft,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                overflow: TextOverflow.ellipsis),
            if (sub.isNotEmpty)
              Text(sub,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                  overflow: TextOverflow.ellipsis),
          ],
        ),
      );

  Widget _dayHeaderRow() => SizedBox(
        height: _headerHeight,
        child: Row(
          children: _dayLabels.map((d) => Container(
            width: _dayColWidth,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
            ),
            alignment: Alignment.center,
            child: Text(d,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
          )).toList(),
        ),
      );
}

// ── Shift Badge ───────────────────────────────────────────────────────────────

class _ShiftBadge extends StatelessWidget {
  final String shift;
  const _ShiftBadge({required this.shift});

  static const Map<String, Color> _colors = {
    'M5':   Color(0xFFC084FC),
    'A1':   Color(0xFF93C5FD),
    'E9':   Color(0xFFFDBA74),
    'M6SS': Color(0xFFFCD34D),
    'DO':   Color(0xFFFCA5A5),
  };
  static const Map<String, Color> _textColors = {
    'M5':   Color(0xFF6B21A8),
    'A1':   Color(0xFF1D4ED8),
    'E9':   Color(0xFFC2410C),
    'M6SS': Color(0xFF92400E),
    'DO':   Color(0xFFB91C1C),
  };

  @override
  Widget build(BuildContext context) {
    final bg = _colors[shift] ?? Colors.grey;
    final fg = _textColors[shift] ?? Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(shift,
          style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
