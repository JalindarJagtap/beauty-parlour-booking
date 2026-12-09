import 'package:flutter/material.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';

class BookingsScreen extends StatefulWidget {
  final List<BookingRecord> bookings;
  final bool loading;
  final Future<void> Function() onRefresh;

  const BookingsScreen({
    super.key,
    required this.bookings,
    required this.loading,
    required this.onRefresh,
  });

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  String _filter = 'Upcoming';

  Future<void> _cancelBooking(int id) async {
    try {
      await ApiService.cancelBooking(id);
      await widget.onRefresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.bookings.where((b) => b.status == _filter).toList();

    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.softHeaderGradient),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Text(
                'My Appointments',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepPlum,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: ['Upcoming', 'Completed', 'Cancelled'].map((tab) {
                  final selected = _filter == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tab),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppTheme.primaryRose,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppTheme.deepPlum,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _filter = tab),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: widget.loading
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? RefreshIndicator(
                          onRefresh: widget.onRefresh,
                          child: ListView(
                            children: [
                              SizedBox(
                                height: 240,
                                child: Center(
                                  child: Text(
                                    'No $_filter appointments yet.',
                                    style: const TextStyle(color: AppTheme.textMuted),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: widget.onRefresh,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final b = items[index];
                              final msg =
                                  'Hello ${b.parlourName}, regarding my Glamora appointment on '
                                  '${b.dateLabel} at ${b.timeSlot} (${b.servicesSummary}).';
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              b.parlourName,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.deepPlum,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppTheme.cardPink,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              b.status,
                                              style: const TextStyle(
                                                color: AppTheme.primaryRose,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        b.servicesSummary,
                                        style: const TextStyle(
                                            color: AppTheme.textMuted, fontSize: 13),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          const Icon(Icons.calendar_today,
                                              size: 14, color: AppTheme.primaryRose),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${b.dateLabel} • ${b.timeSlot}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.deepPlum,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            '₹${b.totalAmount}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.primaryRose,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (b.status == 'Upcoming') ...[
                                        const Divider(height: 20),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    CallSyncBridge.dialPhone(b.parlourPhone),
                                                icon: const Icon(Icons.call, size: 17),
                                                label: const Text('Call'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: AppTheme.primaryRose,
                                                  side: const BorderSide(
                                                      color: AppTheme.primaryRose),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: FilledButton.icon(
                                                onPressed: () =>
                                                    CallSyncBridge.sendSms(b.parlourPhone, msg),
                                                icon: const Icon(Icons.message_rounded, size: 17),
                                                label: const Text('Message'),
                                                style: FilledButton.styleFrom(
                                                  backgroundColor: AppTheme.primaryRose,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              tooltip: 'Cancel Appointment',
                                              icon: Icon(Icons.cancel_outlined,
                                                  color: Colors.red.shade400),
                                              onPressed: () => _cancelBooking(b.id),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
