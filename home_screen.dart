
import 'package:flutter/material.dart';

import 'announcements_screen.dart';
import 'api.dart';
import 'children_screen.dart';
import 'format.dart';
import 'messages_screen.dart';
import 'settings_screen.dart';
import 'offline_admin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
  }

  Future<void> _loadUnread() async {
    try {
      final data = await Api.instance.get('/messages/unread-count');
      if (!mounted) return;
      final n = data is Map ? (data['unread'] as num?)?.toInt() : null;
      setState(() => _unread = n ?? 0);
    } catch (_) {
      // بدون اتصال، شمارنده بدون تغییر می‌ماند
    }
  }

  void _openOfflineAdmin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OfflineAdminScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final family = Api.instance.isFamily;
    final isStudent = Api.instance.role == 'student';

    final userRole = Api.instance.role.trim().toLowerCase();
    final isManager =
        userRole == 'admin' || userRole == 'manager';

    final titles = <String>[
      if (family) (isStudent ? 'کارنامه' : 'فرزندان'),
      'اطلاعیه‌ها',
      'پیام‌ها',
      'تنظیمات',
    ];

    final pages = <Widget>[
      if (family) const ChildrenScreen(),
      const AnnouncementsScreen(),
      MessagesScreen(onChanged: _loadUnread),
      const SettingsScreen(),
    ];

    final destinations = <NavigationDestination>[
      if (family)
        NavigationDestination(
          icon: const Icon(Icons.school_outlined),
          selectedIcon: const Icon(Icons.school),
          label: titles[0],
        ),
      const NavigationDestination(
        icon: Icon(Icons.campaign_outlined),
        selectedIcon: Icon(Icons.campaign),
        label: 'اطلاعیه‌ها',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: _unread > 0,
          label: Text(faDigits(_unread)),
          child: const Icon(Icons.chat_bubble_outline),
        ),
        selectedIcon: const Icon(Icons.chat_bubble),
        label: 'پیام‌ها',
      ),
      const NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        selectedIcon: Icon(Icons.settings),
        label: 'تنظیمات',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          if (isManager)
            IconButton(
              tooltip: 'مدیریت آفلاین',
              onPressed: _openOfflineAdmin,
              icon: const Icon(
                Icons.admin_panel_settings_outlined,
              ),
            ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          _loadUnread();
        },
        destinations: destinations,
      ),
    );
  }
}
