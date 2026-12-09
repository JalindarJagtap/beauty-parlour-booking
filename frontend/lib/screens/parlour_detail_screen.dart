import 'package:flutter/material.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';

class ParlourDetailScreen extends StatefulWidget {
  final BeautyParlour parlour;
  final VoidCallback onBookingCreated;

  const ParlourDetailScreen({
    super.key,
    required this.parlour,
    required this.onBookingCreated,
  });

  @override
  State<ParlourDetailScreen> createState() => _ParlourDetailScreenState();
}

class _ParlourDetailScreenState extends State<ParlourDetailScreen> {
  final Set<String> _selectedServiceIds = {};
  String _selectedDate = 'Today';
  String? _selectedSlot;
  bool _submitting = false;

  final List<String> _dates = ['Today', 'Tomorrow', 'Sat, 05 Dec', 'Sun, 06 Dec'];

  int get _totalAmount {
    return widget.parlour.services
        .where((s) => _selectedServiceIds.contains(s.id))
        .fold(0, (sum, s) => sum + s.price);
  }

  String get _selectedServicesSummary {
    return widget.parlour.services
        .where((s) => _selectedServiceIds.contains(s.id))
        .map((s) => s.name)
        .join(', ');
  }

  Future<void> _bookAppointment() async {
    if (_selectedServiceIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least 1 service.')),
      );
      return;
    }
    if (_selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an available time slot.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ApiService.createBooking(
        parlourId: widget.parlour.id,
        servicesSummary: _selectedServicesSummary,
        dateLabel: _selectedDate,
        timeSlot: _selectedSlot!,
        totalAmount: _totalAmount,
      );
      widget.onBookingCreated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
      if (mounted) setState(() => _submitting = false);
      return;
    }
    if (mounted) setState(() => _submitting = false);
    if (!mounted) return;

    final appointmentMsg =
        'Hello ${widget.parlour.name}, I have booked an appointment via Glamora for '
        '$_selectedServicesSummary on $_selectedDate at $_selectedSlot. Please confirm!';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: AppTheme.cardPink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: AppTheme.primaryRose, size: 42),
              ),
              const SizedBox(height: 14),
              const Text(
                'Appointment Requested!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepPlum,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${widget.parlour.name}\n$_selectedDate • $_selectedSlot • ₹$_totalAmount',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              const Text(
                'Notify the parlour directly by Call or Message:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepPlum,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => CallSyncBridge.dialPhone(widget.parlour.phone),
                      icon: const Icon(Icons.call, color: AppTheme.primaryRose),
                      label: const Text('Call Parlour'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryRose,
                        side: const BorderSide(color: AppTheme.primaryRose),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => CallSyncBridge.sendSms(widget.parlour.phone, appointmentMsg),
                      icon: const Icon(Icons.message_rounded),
                      label: const Text('Send Message'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryRose,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Done', style: TextStyle(color: AppTheme.textMuted)),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.parlour;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 190,
            pinned: true,
            backgroundColor: AppTheme.primaryRose,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                p.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: p.bannerColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.spa_rounded,
                    size: 72,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Contact & Live Bookings Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.place_outlined, color: AppTheme.primaryRose, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p.address,
                                  style: const TextStyle(fontSize: 13.5, color: AppTheme.deepPlum),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 18),
                          Row(
                            children: [
                              const Icon(Icons.phone_in_talk, color: AppTheme.primaryRose, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                p.phone,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.deepPlum,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardPink,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '${p.activeBookingsToday} Already Booked Today',
                                  style: const TextStyle(
                                    color: AppTheme.primaryRose,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Select Services',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepPlum,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...p.services.map((service) {
                    final selected = _selectedServiceIds.contains(service.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: selected ? AppTheme.cardPink.withValues(alpha: 0.55) : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: selected ? AppTheme.primaryRose : const Color(0xFFF3CEDC),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CheckboxListTile(
                        value: selected,
                        activeColor: AppTheme.primaryRose,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        title: Text(
                          service.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.deepPlum,
                          ),
                        ),
                        subtitle: Text(
                          service.duration,
                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                        ),
                        secondary: Text(
                          '₹${service.price}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryRose,
                          ),
                        ),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedServiceIds.add(service.id);
                            } else {
                              _selectedServiceIds.remove(service.id);
                            }
                          });
                        },
                      ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose Date',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepPlum,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _dates.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final date = _dates[idx];
                        final selected = _selectedDate == date;
                        return ChoiceChip(
                          label: Text(date),
                          selected: selected,
                          selectedColor: AppTheme.primaryRose,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppTheme.deepPlum,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _selectedDate = date),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Available Time Slots',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepPlum,
                        ),
                      ),
                      Text(
                        '${p.bookedSlots.length} booked',
                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: MockParlourData.allTimeSlots.map((slot) {
                      final isBooked = p.bookedSlots.contains(slot);
                      final isSelected = _selectedSlot == slot;
                      return ChoiceChip(
                        label: Text(isBooked ? '$slot (Booked)' : slot),
                        selected: isSelected,
                        onSelected: isBooked ? null : (_) => setState(() => _selectedSlot = slot),
                        selectedColor: AppTheme.primaryRose,
                        disabledColor: Colors.grey.shade200,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isBooked
                              ? Colors.grey
                              : isSelected
                                  ? Colors.white
                                  : AppTheme.deepPlum,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF3CEDC))),
        ),
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Estimate', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                Text(
                  '₹$_totalAmount',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepPlum,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: FilledButton(
                onPressed: _submitting ? null : _bookAppointment,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryRose,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Book Appointment',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
