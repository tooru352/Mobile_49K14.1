class ScheduleEmployee {
  final String id;
  final String name;
  final String? jobTitle;
  final String? department;
  final String? avatarUrl;

  const ScheduleEmployee({
    required this.id,
    required this.name,
    this.jobTitle,
    this.department,
    this.avatarUrl,
  });

  factory ScheduleEmployee.fromJson(Map<String, dynamic> json) {
    return ScheduleEmployee(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      jobTitle: json['jobTitle'],
      department: json['department'],
      avatarUrl: json['avatarUrl'],
    );
  }

  String get initial => name.trim().split(' ').last[0].toUpperCase();
}

class EmployeeShift {
  final ScheduleEmployee employee;
  final List<String?> days; // 7 ngày T2-CN

  const EmployeeShift({required this.employee, required this.days});

  factory EmployeeShift.fromJson(Map<String, dynamic> json) {
    return EmployeeShift(
      employee: ScheduleEmployee.fromJson(json['employee']),
      days: List<String?>.from(
        (json['days'] as List).map((d) => d == '' ? null : d),
      ),
    );
  }
}

class ScheduleModel {
  final String id;
  final DateTime weekStart;
  final List<EmployeeShift> shifts;

  const ScheduleModel({
    required this.id,
    required this.weekStart,
    required this.shifts,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    return ScheduleModel(
      id: json['_id'] ?? '',
      weekStart: DateTime.parse(json['weekStart']),
      shifts: (json['shifts'] as List)
          .map((s) => EmployeeShift.fromJson(s))
          .toList(),
    );
  }
}
