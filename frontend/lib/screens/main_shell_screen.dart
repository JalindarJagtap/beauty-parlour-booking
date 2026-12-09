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

  double? _userLat;
  double? _userLng;
  String _locationLabel = 'Detecting location...';

  List<BookingRecord> _bookings = [];
  bool _bookingsLoading = true;
  Timer? _foregroundTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserAndInitSync();
    _loadBookings();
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

  Future<void> _loadBookings() async {
    try {
      final raw = await ApiService.fetchBookings();
      if (mounted) {
        setState(() {
          _bookings = raw.map(BookingRecord.fromJson).toList();
          _bookingsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _bookingsLoading = false);
    }
  }

  Future<void> _refreshLocation() async {
    final loc = await CallSyncBridge.getCurrentLocation();
    if (mounted) {
      setState(() {
        if (loc != null) {
          _userLat = double.tryParse('${loc['lat']}');
          _userLng = double.tryParse('${loc['lng']}');
          _locationLabel = (loc['label'] ?? 'Current Location').toString();
        } else {
          _locationLabel = 'All Registered Cities';
        }
      });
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

    final phoneStatus = await Permission.phone.status;
    final locStatus = await Permission.locationWhenInUse.status;
    if ((!phoneStatus.isGranted || !locStatus.isGranted) && mounted) {
      final allow = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text(
            'Glamora Permissions',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.deepPlum),
          ),
          content: const Text(
            'Glamora needs Location, Phone, Contacts & Notification permissions to find '
            'beauty parlours within 20 km and manage your booking updates.',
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
      if (allow != true) {
        if (mounted) setState(() => _locationLabel = 'Location off • Showing all');
        return;
      }
    }

    final statuses = await [
      Permission.locationWhenInUse,
      Permission.phone,
      Permission.contacts,
      Permission.notification,
    ].request();

    if (statuses[Permission.locationWhenInUse]?.isGranted ?? false) {
      await _refreshLocation();
    } else if (mounted) {
      setState(() => _locationLabel = 'Location off • Showing all');
    }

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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        userName: _userName,
        userLat: _userLat,
        userLng: _userLng,
        locationLabel: _locationLabel,
        onRefreshLocation: _refreshLocation,
        onBookingCreated: _loadBookings,
      ),
      BookingsScreen(
        bookings: _bookings,
        loading: _bookingsLoading,
        onRefresh: _loadBookings,
      ),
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
