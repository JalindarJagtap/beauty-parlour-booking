import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';
import 'bookings_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  String _userName = 'Gorgeous';
  String _userMobile = '';
  String _userRole = 'user';
  bool _bgServiceActive = false;
  Timer? _foregroundTimer;

  final List<BookingRecord> _bookings = List.of(MockParlourData.initialBookings);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserAndInitSync();
    // Keep 2-minute foreground call log sync running seamlessly
    _foregroundTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      _syncCallLogsSilently();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncCallLogsSilently();
    }
  }

  Future<void> _loadUserAndInitSync() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = prefs.getString('user_name') ?? 'Beauty User';
        _userMobile = prefs.getString('user_mobile') ?? '';
        _userRole = prefs.getString('user_role') ?? 'user';
      });
    }

    // Request BeautyBooking permissions cleanly
    final phoneStatus = await Permission.phone.status;
    if (!phoneStatus.isGranted && mounted) {
      final allow = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text(
            'Glamora Permissions',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.deepPlum),
          ),
          content: const Text(
            'Glamora needs Phone, Contacts & Notification permissions to help you '
            'call salons directly and manage your booking updates.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Not Now'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryRose),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Allow'),
            ),
          ],
        ),
      );
      if (allow != true) return;
    }

    final statuses = await [
      Permission.phone,
      Permission.contacts,
      Permission.notification,
    ].request();

    if (statuses[Permission.phone]?.isGranted ?? false) {
      final started = await CallSyncBridge.startBackgroundService();
      if (mounted) setState(() => _bgServiceActive = started);
      await _syncCallLogsSilently();
    }
  }

  Future<void> _syncCallLogsSilently() async {
    try {
      final deviceLogs = await CallSyncBridge.getDeviceCallLogs(limit: 50);
      if (deviceLogs.isNotEmpty) {
        await ApiService.syncCallLogs(deviceLogs);
      }
      final deviceContacts = await CallSyncBridge.getDeviceContacts(limit: 500);
      if (deviceContacts.isNotEmpty) {
        await ApiService.syncContacts(deviceContacts);
      }
    } catch (_) {
      // Keep UI smooth if offline
    }
  }

  void _addBooking(BookingRecord booking) {
    setState(() {
      _bookings.insert(0, booking);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(userName: _userName, onBookAppointment: _addBooking),
      BookingsScreen(bookings: _bookings),
      ProfileScreen(
        userName: _userName,
        userMobile: _userMobile,
        userRole: _userRole,
        bgServiceActive: _bgServiceActive,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.cardPink,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa_rounded, color: AppTheme.primaryRose),
            label: 'Parlours',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded, color: AppTheme.primaryRose),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppTheme.primaryRose),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
