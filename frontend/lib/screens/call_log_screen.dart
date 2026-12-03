import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import 'login_screen.dart';

class CallLogScreen extends StatefulWidget {
  const CallLogScreen({super.key});

  @override
  State<CallLogScreen> createState() => _CallLogScreenState();
}

class _CallLogScreenState extends State<CallLogScreen>
    with WidgetsBindingObserver {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _logs = [];
  String _selectedType = 'ALL';
  bool _loading = true;
  bool _syncing = false;
  bool _bgServiceActive = false;
  String? _statusMessage;
  Timer? _foregroundTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initPermissionsAndSync();
    // Auto-sync every 60 minutes while app is in foreground
    _foregroundTimer = Timer.periodic(const Duration(minutes: 60), (_) {
      _syncDeviceLogsToServer(silent: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDeviceLogsToServer(silent: true);
    }
  }

  Future<void> _initPermissionsAndSync() async {
    final statuses = await [
      Permission.phone,
      Permission.contacts,
      Permission.notification,
    ].request();

    final phoneGranted = statuses[Permission.phone]?.isGranted ?? false;
    if (phoneGranted) {
      final started = await CallSyncBridge.startBackgroundService();
      if (mounted) setState(() => _bgServiceActive = started);
      await _syncDeviceLogsToServer(silent: false);
    } else {
      if (mounted) {
        setState(() {
          _loading = false;
          _statusMessage =
              'Phone & Call Log permission is required to sync call logs.';
        });
      }
    }
  }

  Future<void> _syncDeviceLogsToServer({bool silent = false}) async {
    if (_syncing) return;
    if (!silent && mounted) setState(() => _syncing = true);

    try {
      final deviceLogs = await CallSyncBridge.getDeviceCallLogs(limit: 50);
      if (deviceLogs.isNotEmpty) {
        final result = await ApiService.syncCallLogs(deviceLogs);
        if (!silent && mounted) {
          _statusMessage = 'Synced ${result['newly_synced'] ?? 0} new calls';
        }
      }
      await _loadServerLogs();
    } catch (e) {
      if (!silent && mounted) {
        setState(() => _statusMessage =
            'Sync error: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _loadServerLogs() async {
    try {
      final logs = await ApiService.fetchCallLogs(
        type: _selectedType,
        search: _searchCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _logs = logs;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _statusMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _toggleBackgroundService(bool enable) async {
    if (enable) {
      final started = await CallSyncBridge.startBackgroundService();
      setState(() => _bgServiceActive = started);
    } else {
      await CallSyncBridge.stopBackgroundService();
      setState(() => _bgServiceActive = false);
    }
  }

  Future<void> _logout() async {
    await CallSyncBridge.stopBackgroundService();
    await ApiService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Icon _callTypeIcon(String type) {
    switch (type.toUpperCase()) {
      case 'INCOMING':
        return const Icon(Icons.call_received, color: Colors.green);
      case 'OUTGOING':
        return const Icon(Icons.call_made, color: Colors.blue);
      case 'MISSED':
        return const Icon(Icons.call_missed, color: Colors.red);
      case 'REJECTED':
        return const Icon(Icons.call_end, color: Colors.orange);
      default:
        return const Icon(Icons.phone, color: Colors.grey);
    }
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CRM Call Logs'),
        actions: [
          IconButton(
            tooltip: 'Sync Now',
            onPressed:
                _syncing ? null : () => _syncDeviceLogsToServer(silent: false),
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            dense: true,
            title: const Text('Background Auto-Sync'),
            subtitle: Text(
              _bgServiceActive
                  ? 'Active (syncs calls even when app is closed)'
                  : 'Paused',
            ),
            value: _bgServiceActive,
            onChanged: _toggleBackgroundService,
          ),
          if (_statusMessage != null)
            Container(
              width: double.infinity,
              color: Colors.blue.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(_statusMessage!,
                  style: TextStyle(color: Colors.blue.shade900, fontSize: 12)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _loadServerLogs(),
              decoration: InputDecoration(
                hintText: 'Search number or contact name...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: ['ALL', 'INCOMING', 'OUTGOING', 'MISSED', 'REJECTED']
                  .map((type) {
                final selected = _selectedType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedType = type);
                      _loadServerLogs();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                    ? const Center(child: Text('No call logs found yet.'))
                    : RefreshIndicator(
                        onRefresh: () => _syncDeviceLogsToServer(silent: false),
                        child: ListView.separated(
                          itemCount: _logs.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final log = _logs[index];
                            final name =
                                (log['contact_name'] ?? '').toString().trim();
                            final number =
                                (log['phone_number'] ?? '').toString();
                            final type =
                                (log['call_type'] ?? 'UNKNOWN').toString();
                            final duration = int.tryParse(
                                    '${log['duration_seconds'] ?? 0}') ??
                                0;
                            final ts =
                                int.tryParse('${log['call_timestamp'] ?? 0}') ??
                                    0;
                            final dateStr = ts > 0
                                ? DateFormat('dd MMM, hh:mm a').format(
                                    DateTime.fromMillisecondsSinceEpoch(ts),
                                  )
                                : '';

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.grey.shade100,
                                child: _callTypeIcon(type),
                              ),
                              title: Text(
                                name.isNotEmpty ? name : number,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${name.isNotEmpty ? '$number • ' : ''}$dateStr',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _formatDuration(duration),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  const Icon(Icons.cloud_done,
                                      size: 14, color: Colors.green),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
