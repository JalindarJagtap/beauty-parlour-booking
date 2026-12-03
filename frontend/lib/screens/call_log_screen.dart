import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class CallLogScreen extends StatefulWidget {
  const CallLogScreen({super.key});

  @override
  State<CallLogScreen> createState() => _CallLogScreenState();
}

class _CallLogScreenState extends State<CallLogScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _contacts = [];
  List<Map<String, dynamic>> _users = [];

  String _selectedType = 'ALL';
  int? _selectedUserId;
  DateTime? _selectedDate;

  bool _loading = true;
  bool _syncing = false;
  bool _bgServiceActive = false;
  String? _statusMessage;
  Timer? _foregroundTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    _initData();
    _foregroundTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      _syncDeviceDataToServer(silent: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDeviceDataToServer(silent: true);
    }
  }

  Future<void> _initData() async {
    final statuses = await [
      Permission.phone,
      Permission.contacts,
      Permission.notification,
    ].request();

    await _loadUsers();

    final phoneGranted = statuses[Permission.phone]?.isGranted ?? false;
    if (phoneGranted) {
      final started = await CallSyncBridge.startBackgroundService();
      if (mounted) setState(() => _bgServiceActive = started);
      await _syncDeviceDataToServer(silent: false);
    } else {
      await _loadServerData();
    }
  }

  Future<void> _loadUsers() async {
    try {
      final users = await ApiService.fetchUsers();
      if (mounted) setState(() => _users = users);
    } catch (_) {
      // Ignore if not admin
    }
  }

  Future<void> _syncDeviceDataToServer({bool silent = false}) async {
    if (_syncing) return;
    if (!silent && mounted) setState(() => _syncing = true);

    try {
      final deviceLogs = await CallSyncBridge.getDeviceCallLogs(limit: 50);
      int syncedLogs = 0;
      if (deviceLogs.isNotEmpty) {
        final result = await ApiService.syncCallLogs(deviceLogs);
        syncedLogs = int.tryParse('${result['newly_synced'] ?? 0}') ?? 0;
      }

      final deviceContacts = await CallSyncBridge.getDeviceContacts(limit: 500);
      int syncedContacts = 0;
      if (deviceContacts.isNotEmpty) {
        final cRes = await ApiService.syncContacts(deviceContacts);
        syncedContacts = int.tryParse('${cRes['synced'] ?? 0}') ?? 0;
      }

      if (!silent && mounted) {
        _statusMessage = 'Synced $syncedLogs new calls • $syncedContacts contacts';
      }
      await _loadServerData();
    } catch (e) {
      if (!silent && mounted) {
        setState(() => _statusMessage = 'Sync error: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _loadServerData() async {
    try {
      final dateParam =
          _selectedDate != null ? DateFormat('yyyy-MM-dd').format(_selectedDate!) : null;
      final results = await Future.wait([
        ApiService.fetchCallLogs(
          type: _selectedType,
          search: _searchCtrl.text.trim(),
          userId: _selectedUserId,
          date: dateParam,
        ),
        ApiService.fetchContacts(
          search: _searchCtrl.text.trim(),
          userId: _selectedUserId,
        ),
      ]);

      if (mounted) {
        setState(() {
          _logs = results[0];
          _contacts = results[1];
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2024),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadServerData();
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

  String _dateHeaderLabel(int timestampMs) {
    if (timestampMs <= 0) return 'Unknown Date';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    if (target == today) return 'Today';
    if (target == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Records'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryRose,
          indicatorColor: AppTheme.primaryRose,
          tabs: [
            Tab(text: 'Call Logs (${_logs.length})'),
            Tab(text: 'Contacts (${_contacts.length})'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sync Now',
            onPressed: _syncing ? null : () => _syncDeviceDataToServer(silent: false),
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
            subtitle: Text(_bgServiceActive ? 'Active (every 2 mins)' : 'Paused'),
            value: _bgServiceActive,
            onChanged: _toggleBackgroundService,
          ),
          if (_statusMessage != null)
            Container(
              width: double.infinity,
              color: AppTheme.cardPink,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(
                _statusMessage!,
                style: const TextStyle(color: AppTheme.deepPlum, fontSize: 12),
              ),
            ),
          // User-ID Filter & Date Filter Row
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Row(
              children: [
                if (_users.isNotEmpty)
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int?>(
                      initialValue: _selectedUserId,
                      isDense: true,
                      decoration: InputDecoration(
                        labelText: 'Filter by User',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('All Users', overflow: TextOverflow.ellipsis),
                        ),
                        ..._users.map((u) {
                          final uid = int.tryParse('${u['id']}') ?? 0;
                          final uname = (u['name'] ?? 'User').toString();
                          return DropdownMenuItem<int?>(
                            value: uid,
                            child: Text('#$uid $uname', overflow: TextOverflow.ellipsis),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedUserId = val);
                        _loadServerData();
                      },
                    ),
                  ),
                if (_users.isNotEmpty) const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      _selectedDate == null
                          ? 'All Dates'
                          : DateFormat('dd MMM').format(_selectedDate!),
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (_selectedDate != null)
                  IconButton(
                    tooltip: 'Clear Date',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      setState(() => _selectedDate = null);
                      _loadServerData();
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _loadServerData(),
              decoration: InputDecoration(
                hintText: 'Search number, contact, or user...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: Date-wise & User-wise Call Logs
                      Column(
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children:
                                  ['ALL', 'INCOMING', 'OUTGOING', 'MISSED', 'REJECTED'].map((type) {
                                final selected = _selectedType == type;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(type),
                                    selected: selected,
                                    onSelected: (_) {
                                      setState(() => _selectedType = type);
                                      _loadServerData();
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const Divider(height: 8),
                          Expanded(
                            child: _logs.isEmpty
                                ? const Center(child: Text('No call logs found.'))
                                : RefreshIndicator(
                                    onRefresh: () => _syncDeviceDataToServer(silent: false),
                                    child: ListView.builder(
                                      itemCount: _logs.length,
                                      itemBuilder: (context, index) {
                                        final log = _logs[index];
                                        final ts = int.tryParse('${log['call_timestamp'] ?? 0}') ?? 0;
                                        final header = _dateHeaderLabel(ts);
                                        final prevHeader = index > 0
                                            ? _dateHeaderLabel(
                                                int.tryParse('${_logs[index - 1]['call_timestamp'] ?? 0}') ??
                                                    0,
                                              )
                                            : null;
                                        final showHeader = index == 0 || header != prevHeader;

                                        final name = (log['contact_name'] ?? '').toString().trim();
                                        final number = (log['phone_number'] ?? '').toString();
                                        final type = (log['call_type'] ?? 'UNKNOWN').toString();
                                        final duration =
                                            int.tryParse('${log['duration_seconds'] ?? 0}') ?? 0;
                                        final userName = (log['user_name'] ?? '').toString();
                                        final userId = log['user_id'];
                                        final timeStr = ts > 0
                                            ? DateFormat('hh:mm a').format(
                                                DateTime.fromMillisecondsSinceEpoch(ts),
                                              )
                                            : '';

                                        return Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (showHeader)
                                              Container(
                                                width: double.infinity,
                                                color: AppTheme.cardPink.withValues(alpha: 0.6),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 6,
                                                ),
                                                child: Text(
                                                  header,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 12.5,
                                                    color: AppTheme.deepPlum,
                                                  ),
                                                ),
                                              ),
                                            ListTile(
                                              leading: CircleAvatar(
                                                backgroundColor: Colors.grey.shade100,
                                                child: _callTypeIcon(type),
                                              ),
                                              title: Text(
                                                name.isNotEmpty ? name : number,
                                                style: const TextStyle(fontWeight: FontWeight.w600),
                                              ),
                                              subtitle: Text(
                                                '${name.isNotEmpty ? '$number • ' : ''}$timeStr • User #$userId ($userName)',
                                              ),
                                              trailing: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    _formatDuration(duration),
                                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  const Icon(Icons.cloud_done,
                                                      size: 14, color: Colors.green),
                                                ],
                                              ),
                                            ),
                                            const Divider(height: 1),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      // TAB 2: User-wise Synced Contacts
                      _contacts.isEmpty
                          ? const Center(child: Text('No contacts synced yet.'))
                          : RefreshIndicator(
                              onRefresh: () => _syncDeviceDataToServer(silent: false),
                              child: ListView.separated(
                                itemCount: _contacts.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final c = _contacts[index];
                                  final cName = (c['contact_name'] ?? '').toString().trim();
                                  final cNumber = (c['phone_number'] ?? '').toString();
                                  final userId = c['user_id'];
                                  final userName = (c['user_name'] ?? '').toString();

                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: AppTheme.cardPink,
                                      child: Text(
                                        (cName.isNotEmpty ? cName[0] : '#').toUpperCase(),
                                        style: const TextStyle(
                                          color: AppTheme.primaryRose,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      cName.isNotEmpty ? cName : cNumber,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      '${cName.isNotEmpty ? '$cNumber • ' : ''}User #$userId ($userName)',
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.call, color: AppTheme.primaryRose),
                                      onPressed: () => CallSyncBridge.dialPhone(cNumber),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
