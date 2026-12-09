import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';
import 'call_log_screen.dart';
import 'login_screen.dart';
import 'register_parlour_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String userName;
  final String userMobile;
  final String userRole;
  final bool bgServiceActive;

  const ProfileScreen({
    super.key,
    required this.userName,
    required this.userMobile,
    required this.userRole,
    required this.bgServiceActive,
  });

  Future<void> _logout(BuildContext context) async {
    await CallSyncBridge.stopBackgroundService();
    await ApiService.clearSession();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.softHeaderGradient),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'My Profile',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.deepPlum,
              ),
            ),
            const SizedBox(height: 18),
            // Profile Header Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: const BoxDecoration(
                        gradient: AppTheme.roseGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          userName.isNotEmpty ? userName[0].toUpperCase() : 'B',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.deepPlum,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            userMobile.isNotEmpty ? '+91 $userMobile' : 'Glamora Member',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: userRole == 'admin' ? AppTheme.primaryRose : AppTheme.cardPink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              userRole == 'admin' ? 'ADMIN' : 'MEMBER',
                              style: TextStyle(
                                color: userRole == 'admin' ? Colors.white : AppTheme.primaryRose,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Activity & Preferences',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            // Call Logs Section (Visible ONLY to Admin)
            if (userRole == 'admin') ...[
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.cardPink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.call_outlined, color: AppTheme.primaryRose),
                  ),
                  title: const Text(
                    'Call Logs',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepPlum,
                    ),
                  ),
                  subtitle: Text(
                    bgServiceActive
                        ? 'Auto-sync active • View all synced calls'
                        : 'View & sync your call history',
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: AppTheme.primaryRose),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CallLogScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            Card(
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegisterParlourScreen()),
                  );
                },
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.cardPink,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.add_business_outlined, color: AppTheme.primaryRose),
                ),
                title: const Text(
                  'Register Your Parlour',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.deepPlum),
                ),
                subtitle: const Text(
                  'Add your beauty parlour with live GPS location',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                ),
                trailing: const Icon(Icons.chevron_right, color: AppTheme.primaryRose),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
