import 'package:flutter/material.dart';
import '../widgets/shift_legend.dart';
import '../widgets/week_picker.dart';
import '../models/schedule_data.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/success_toast.dart';
import '../../../core/services/schedule_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/models/schedule_model.dart';

// ── Data ──────────────────────────────────────────────────────────────────────

const List<String> _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const List<String> _shiftOptions = ['M5', 'A1', 'E9', 'M6SS', 'DO'];
const Map<String, Color> _shiftColors = {
  'M5':   Color(0xFFC084FC),
  'A1':   Color(0xFF93C5FD),
  'E9':   Color(0xFFFDBA74),
  'M6SS': Color(0xFFFCD34D),
  'DO':   Color(0xFFFCA5A5),
};

const Map<String, Color> _shiftTextColors = {
  'M5':   Color(0xFF6B21A8),
  'A1':   Color(0xFF1D4ED8),
  'E9':   Color(0xFFC2410C),
  'M6SS': Color(0xFF92400E),
  'DO':   Color(0xFFB91C1C),
};

const List<Color> _avatarColors = [
  Color(0xFF5C6BC0), Color(0xFF26A69A), Color(0xFFEF5350),
  Color(0xFFFF7043), Color(0xFFAB47BC), Color(0xFF26C6DA),
  Color(0xFF66BB6A), Color(0xFF42A5F5), Color(0xFFEC407A),
  Color(0xFFFFA726), Color(0xFF78909C), Color(0xFF8D6E63),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class CreateScheduleScreen extends StatefulWidget {
  final DateTime weekStart;
  const CreateScheduleScreen({super.key, required this.weekStart});

  @override
  State<CreateScheduleScreen> createState() => _CreateScheduleScreenState();
}

class _CreateScheduleScreenState extends State<CreateScheduleScreen> {
  late List<List<String?>> _schedules;
  late DateTime _weekStart;
  bool _showCalendar = false;
  final _weekSelectorKey = GlobalKey();
  final _scrollController = ScrollController();

  // Employees từ API
  List<ScheduleEmployee> _employees = [];
  bool _loadingEmployees = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _weekStart = weekMonday(widget.weekStart);
    _schedules = [];
    _scrollController.addListener(_closeOverlay);
    _fetchEmployees();
  }

  Future<void> _fetchEmployees() async {
    try {
      final users = await UserService.getUsers();
      final employees = users
          .where((u) => (u['role'] ?? 'staff') == 'staff')
          .map((u) => ScheduleEmployee(
                id: u['_id'] ?? '',
                name: u['name'] ?? '',
                jobTitle: u['jobTitle'],
                department: u['department'],
                avatarUrl: u['avatarUrl'],
              ))
          .toList();
      // Sort theo tên để đồng nhất với ScheduleTable và EditScheduleScreen
      employees.sort((a, b) => a.name.compareTo(b.name));
      
      if (mounted) {
        setState(() {
          _employees = employees;
          _schedules = List.generate(employees.length, (_) => List.filled(7, null));
          _loadingEmployees = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _loadingEmployees = false;
        });
      }
    }
  }

  Map<String, int> get _shiftCounts {
    final counts = {for (var s in _shiftOptions) s: 0};
    for (final row in _schedules) {
      for (final shift in row) {
        if (shift != null) counts[shift] = (counts[shift] ?? 0) + 1;
      }
    }
    return counts;
  }

  OverlayEntry? _overlayEntry;

  void _pickShift(int empIdx, int dayIdx, GlobalKey cellKey) {
    _closeOverlay();

    final box = cellKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;
    final screenWidth = MediaQuery.of(context).size.width;

    final dropdownWidth = size.width;
    // Căn giữa dropdown theo ô, nhưng không vượt ra ngoài màn hình
    double left = offset.dx + (size.width - dropdownWidth) / 2;
    if (left < 8) left = 8;
    if (left + dropdownWidth > screenWidth - 8) left = screenWidth - dropdownWidth - 8;

    _overlayEntry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeOverlay,
              behavior: HitTestBehavior.translucent,
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left: left,
            top: offset.dy + size.height + 4,
            child: _ShiftDropdown(
              dropdownWidth: dropdownWidth,
              current: _schedules[empIdx][dayIdx],
              onSelected: (shift) {
                setState(() => _schedules[empIdx][dayIdx] = shift);
                _closeOverlay();
              },
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _closeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  OverlayEntry? _toastEntry;

  void _showErrorToast(BuildContext context) {
    _toastEntry?.remove();
    _toastEntry = null;

    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        top: MediaQuery.of(context).padding.top + kToolbarHeight + 8,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE4E6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.red, size: 16),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Vui lòng điền đầy đủ thông tin',
                      style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                          fontSize: 14)),
                ),
                GestureDetector(
                  onTap: () {
                    _toastEntry?.remove();
                    _toastEntry = null;
                  },
                  child: const Icon(Icons.close, color: Colors.grey, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_toastEntry!);

    Future.delayed(const Duration(seconds: 3), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  @override
  void dispose() {
    _closeOverlay();
    _toastEntry?.remove();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final counts = _shiftCounts;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          Column(
            children: [
              _buildWeekSelector(),
              const Divider(height: 1),
              Expanded(
                child: _loadingEmployees
                    ? const Center(child: CircularProgressIndicator())
                    : _loadError != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
                                const SizedBox(height: 12),
                                Text(_loadError!, style: const TextStyle(color: Colors.grey)),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() { _loadingEmployees = true; _loadError = null; });
                                    _fetchEmployees();
                                  },
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          )
                        : NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification is ScrollUpdateNotification) {
                                _closeOverlay();
                              }
                              return false;
                            },
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              child: Column(
                                children: [
                                  _buildStickyTable(),
                                  _buildBottom(counts),
                                ],
                              ),
                            ),
                          ),
              ),
            ],
          ),
          // Calendar overlay đè lên danh sách
          if (_showCalendar)
            Positioned(
              right: 16,
              top: 90,
              width: MediaQuery.of(context).size.width * 0.65, // ngay bên dưới ô chọn tuần
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(4),
                child: WeekPickerInline(
                  initialWeek: _weekStart,
                  onWeekSelected: (picked) {
                    setState(() {
                      _weekStart = picked;
                      _showCalendar = false;
                    });
                  },
                ),
              ),
            ),
          // Tap outside để đóng calendar
          if (_showCalendar)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showCalendar = false),
                behavior: HitTestBehavior.translucent,
                child: const SizedBox.expand(),
              ),
            ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
                color: const Color(0xFF1565C0), borderRadius: BorderRadius.circular(7)),
            child: const Center(
              child: Text('FP',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
          const SizedBox(width: 8),
          const Text('FourPoint Hotel',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black)),
        ],
      ),
      actions: [
        IconButton(icon: const Icon(Icons.search, color: Colors.black), onPressed: () {}),
        Stack(
          children: [
            IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.black),
                onPressed: () {}),
            Positioned(
              right: 8, top: 8,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: const Text('7', style: TextStyle(color: Colors.white, fontSize: 9)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekSelector() {
    final weekNum = _isoWeekNum(_weekStart);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quản lý lịch làm việc của nhân viên theo tuần',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Chọn tuần:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey)),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  key: _weekSelectorKey,
                  onTap: () => setState(() => _showCalendar = !_showCalendar),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _showCalendar
                            ? const Color(0xFF1565C0)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Week ${weekNum.toString().padLeft(2, '0')}, ${_weekStart.year}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: _showCalendar ? const Color(0xFF1565C0) : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _isoWeekNum(DateTime date) {
    final thu = date.add(Duration(days: 4 - date.weekday));
    final firstThu = DateTime(thu.year, 1, 1);
    return 1 + ((thu.difference(firstThu).inDays) / 7).floor();
  }

  Widget _buildStickyTable() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _employees.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _employeeCard(i),
    );
  }

  Widget _employeeCard(int empIdx) {
    final emp = _employees[empIdx];
    final avatarColor = _avatarColors[empIdx % _avatarColors.length];
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final cellWidth = (cardWidth - 24 - 4 * 6) / 7;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: avatarColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(emp.initial,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(emp.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            overflow: TextOverflow.ellipsis),
                        Text(emp.jobTitle ?? emp.department ?? '',
                            style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: _dayLabels.map((d) => SizedBox(
                  width: cellWidth,
                  child: Text(d,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey)),
                )).toList(),
              ),
              const SizedBox(height: 6),
              Row(
                children: List.generate(_dayLabels.length, (dayIdx) {
                  final shift = _schedules[empIdx][dayIdx];
                  final key = GlobalKey();
                  return GestureDetector(
                    onTap: () => _pickShift(empIdx, dayIdx, key),
                    child: shift == null
                        ? Container(
                            key: key,
                            width: cellWidth,
                            height: 34,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: const Text('---',
                                style: TextStyle(color: Colors.grey, fontSize: 11)),
                          )
                        : _ShiftBadge(key: key, shift: shift, width: cellWidth),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Bottom bar ───────────────────────────────────────────────────────────────
  Widget _buildBottom(Map<String, int> counts) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tổng số ca - box tối bo góc
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1B4B),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('TỔNG SỐ CA LÀM VIỆC',
                  style: TextStyle(
                      color: Colors.white60, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              const SizedBox(height: 12),
              Row(
                children: _shiftOptions.map((s) {
                  final bg = _shiftColors[s]!;
                  final fg = _shiftTextColors[s]!;
                  return Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                          decoration: BoxDecoration(
                              color: bg, borderRadius: BorderRadius.circular(8)),
                          child: Text(s,
                              style: TextStyle(
                                color: fg, fontSize: 10, fontWeight: FontWeight.bold,
                              )),
                        ),
                        const SizedBox(width: 4),
                        Text('${counts[s] ?? 0}',
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        // Nút Hủy / Lưu
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context: context,
                      title: 'Xác nhận hủy?',
                      message: 'Bạn có chắc chắn muốn hủy tạo lịch làm này không? Hành động này không thể hoàn tác.',
                      cancelText: 'Không',
                      iconBgColor: const Color(0xFFEDE9FE),
                      iconColor: const Color(0xFF7C3AED),
                    );
                    if (confirmed) {
                      if (context.mounted) {
                        Navigator.pop(context, 'cancelled');
                      }
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B7280),
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Hủy tạo',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final hasEmpty = _schedules.any((row) => row.any((s) => s == null));
                    if (hasEmpty) {
                      if (!context.mounted) return;
                      _showErrorToast(context);
                      return;
                    }
                    final confirmed = await showConfirmDialog(
                      context: context,
                      title: 'Xác nhận lưu lịch?',
                      message: 'Bạn có chắc chắn muốn lưu lịch làm này không?',
                    );
                    if (confirmed) {
                      try {
                        final shifts = ScheduleService.toApiShifts(
                          _employees.map((e) => e.id).toList(),
                          _schedules,
                        );
                        await ScheduleService.create(
                          weekStart: _weekStart,
                          shifts: shifts,
                        );
                        // Cũng lưu local để hiển thị ngay
                        ScheduleStore.save(_weekStart, _schedules);
                        if (context.mounted) {
                          showSuccessToast(context, 'Thêm lịch thành công');
                          await Future.delayed(const Duration(milliseconds: 800));
                          Navigator.pop(context, _weekStart.toIso8601String());
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Lỗi: ${e.toString()}'),
                                backgroundColor: Colors.red),
                          );
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Lưu lịch làm việc',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
        // Chú thích
        const ShiftLegend(),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Shift Badge ───────────────────────────────────────────────────────────────

class _ShiftBadge extends StatelessWidget {
  final String shift;
  final double? width;
  const _ShiftBadge({super.key, required this.shift, this.width});

  @override
  Widget build(BuildContext context) {
    final bg = _shiftColors[shift] ?? Colors.grey;
    final fg = _shiftTextColors[shift] ?? Colors.white;
    return Container(
      width: width,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      alignment: Alignment.center,
      child: Text(shift,
          style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

// ── Shift Dropdown Overlay ────────────────────────────────────────────────────

class _ShiftDropdown extends StatelessWidget {
  final String? current;
  final double dropdownWidth;
  final ValueChanged<String?> onSelected;

  const _ShiftDropdown({required this.current, required this.dropdownWidth, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: dropdownWidth,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ..._shiftOptions.map((s) {
              final bg = _shiftColors[s]!;
              final fg = _shiftTextColors[s]!;
              final isSelected = current == s;
              return GestureDetector(
                onTap: () => onSelected(s),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? Border.all(color: Colors.black26, width: 2) : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(s,
                      style: TextStyle(
                          color: fg, fontWeight: FontWeight.bold, fontSize: 11)),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
