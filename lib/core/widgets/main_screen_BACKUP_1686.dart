import 'package:flutter/material.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/chat/screens/chat_list_screen.dart';
import '../../features/task/screens/task_dashboard_screen.dart';
import '../../features/schedule/screens/schedule_screen.dart';
import '../../features/auth/screens/setting_screen.dart';
<<<<<<< HEAD
import '../services/navigation_service.dart';
=======
import '../services/unread_count_service.dart';
import '../services/call_manager.dart';
>>>>>>> origin/chat-features

class MainScreen extends StatefulWidget {
  final int initialIndex;
  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;
  final _unreadService = UnreadCountService();
  final _callManager = CallManager();

  // Key để gọi method trên HomeScreen
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
<<<<<<< HEAD
    _prevIndex = widget.initialIndex;

    // Nếu có pending scroll khi vừa vào MainScreen → trigger sau khi build
    if (NavigationService.pendingScrollToPostId != null) {
      final postId = NavigationService.pendingScrollToPostId!;
      NavigationService.pendingScrollToPostId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _homeKey.currentState?.scrollToPost(postId);
      });
    }
=======
    // Load số lượng tin nhắn chưa đọc
    _unreadService.loadUnreadCount();
    // Lắng nghe thay đổi
    _unreadService.addListener(_onUnreadCountChanged);
    
    // Khởi tạo call manager
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _callManager.init(context);
    });
  }

  @override
  void dispose() {
    _unreadService.removeListener(_onUnreadCountChanged);
    _callManager.dispose();
    super.dispose();
  }

  void _onUnreadCountChanged() {
    setState(() {});
>>>>>>> origin/chat-features
  }

  void _onTabTap(int index) {
    setState(() {
      _currentIndex = index;
    });
    
    // Khi vào tab Tin nhắn, reload lại số lượng
    if (index == 1) {
      Future.delayed(const Duration(milliseconds: 500), () {
        _unreadService.loadUnreadCount();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(key: _homeKey),
          const ChatListScreen(),
          const TaskDashboardScreen(),
          const ScheduleScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF192580),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        elevation: 8,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: _unreadService.unreadCount > 0
                ? Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.chat_bubble_outline),
                      Positioned(
                        top: -4,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _unreadService.unreadCount > 99
                                ? '99+'
                                : '${_unreadService.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : const Icon(Icons.chat_bubble_outline),
            activeIcon: const Icon(Icons.chat_bubble),
            label: 'Tin nhắn',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.task_outlined),
            activeIcon: Icon(Icons.task),
            label: 'Công việc',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Lịch làm',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}
