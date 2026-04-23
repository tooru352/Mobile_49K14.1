import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';

class StoryInput extends StatefulWidget {
  final VoidCallback? onTap;
  const StoryInput({super.key, this.onTap});

  @override
  State<StoryInput> createState() => _StoryInputState();
}

class _StoryInputState extends State<StoryInput> {
  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final name = user?['name'] as String? ?? '';
    final avatar = user?['avatarUrl'] as String?;
    final initials = name.trim().isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFF1565C0),
          backgroundImage: avatar != null ? NetworkImage(avatar) : null,
          child: avatar == null
              ? Text(initials,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12))
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                'Công việc hôm nay của bạn như thế nào?',
                style: TextStyle(color: Colors.grey[500], fontSize: 14),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
