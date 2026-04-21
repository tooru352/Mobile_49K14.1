import 'package:flutter/material.dart';

// Giá trị lưu vào DB (không dấu)
class AudienceOption {
  final String value;   // lưu vào DB
  final String label;   // hiển thị trên UI
  final IconData icon;
  final Color color;
  const AudienceOption({required this.value, required this.label, required this.icon, required this.color});
}

const kAudienceOptions = [
  AudienceOption(
    value: 'toan_khach_san',
    label: 'Toàn khách sạn',
    icon: Icons.public,
    color: Color(0xFF1976D2),
  ),
  AudienceOption(
    value: 'chi_minh_toi',
    label: 'Chỉ mình tôi',
    icon: Icons.lock,
    color: Color(0xFF757575),
  ),
];

class AudiencePicker extends StatelessWidget {
  final String selected; // value (không dấu)
  final ValueChanged<String> onChanged;

  const AudiencePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  void _show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Chọn đối tượng xem',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ...kAudienceOptions.map((opt) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: opt.color.withOpacity(0.15),
                    child: Icon(opt.icon, color: opt.color, size: 20),
                  ),
                  title: Text(opt.label),
                  trailing: selected == opt.value
                      ? const Icon(Icons.check, color: Color(0xFF1976D2))
                      : null,
                  onTap: () {
                    onChanged(opt.value);
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final opt = kAudienceOptions.firstWhere(
      (o) => o.value == selected,
      orElse: () => kAudienceOptions.first,
    );
    return GestureDetector(
      onTap: () => _show(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: opt.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(opt.icon, size: 14, color: opt.color),
            const SizedBox(width: 4),
            Text(opt.label,
                style: TextStyle(
                    fontSize: 13,
                    color: opt.color,
                    fontWeight: FontWeight.w500)),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 16, color: opt.color),
          ],
        ),
      ),
    );
  }
}
