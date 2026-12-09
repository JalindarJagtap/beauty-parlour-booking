import 'package:flutter/material.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';
import 'all_parlours_screen.dart';
import 'parlour_detail_screen.dart';
import 'register_parlour_screen.dart';

class HomeScreen extends StatefulWidget {
  final String userName;
  final double? userLat;
  final double? userLng;
  final String locationLabel;
  final VoidCallback onRefreshLocation;
  final VoidCallback onBookingCreated;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.userLat,
    required this.userLng,
    required this.locationLabel,
    required this.onRefreshLocation,
    required this.onBookingCreated,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  List<BeautyParlour> _nearbyParlours = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNearbyParlours();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userLat != widget.userLat || oldWidget.userLng != widget.userLng) {
      _loadNearbyParlours();
    }
  }

  Future<void> _loadNearbyParlours() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ApiService.fetchParlours(
        lat: widget.userLat,
        lng: widget.userLng,
        radiusKm: 20,
        category: _selectedCategory,
        search: _searchCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _nearbyParlours = raw.map(BeautyParlour.fromJson).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _openAllParlours() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AllParloursScreen(
          userLat: widget.userLat,
          userLng: widget.userLng,
          initialCategory: _selectedCategory,
          onBookingCreated: widget.onBookingCreated,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topFive = _nearbyParlours.take(5).toList();

    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.softHeaderGradient),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadNearbyParlours,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hello, ${widget.userName} ✨',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.deepPlum,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                GestureDetector(
                                  onTap: widget.onRefreshLocation,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.location_on,
                                          size: 15, color: AppTheme.primaryRose),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '${widget.locationLabel} • Within 20 km',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.refresh,
                                          size: 14, color: AppTheme.primaryRose),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () async {
                              final added = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => RegisterParlourScreen(
                                    initialLat: widget.userLat,
                                    initialLng: widget.userLng,
                                    initialAddress: widget.locationLabel,
                                  ),
                                ),
                              );
                              if (added == true) _loadNearbyParlours();
                            },
                            icon: const Icon(Icons.add_business_outlined, size: 17),
                            label: const Text('Add Shop', style: TextStyle(fontSize: 12.5)),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primaryRose,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppTheme.roseGradient,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryRose.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bridal & Glow Season',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Showing top parlours within 20 km of your location.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => _loadNearbyParlours(),
                        decoration: const InputDecoration(
                          hintText: 'Search beauty parlours, facial, bridal...',
                          prefixIcon: Icon(Icons.search_rounded, color: AppTheme.primaryRose),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: MockParlourData.categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = MockParlourData.categories[index];
                            final selected = _selectedCategory == cat;
                            return ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: AppTheme.primaryRose,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : AppTheme.deepPlum,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color:
                                      selected ? AppTheme.primaryRose : const Color(0xFFF3CEDC),
                                ),
                              ),
                              onSelected: (_) {
                                setState(() => _selectedCategory = cat);
                                _loadNearbyParlours();
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Nearby Parlours (20 km)',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.deepPlum,
                            ),
                          ),
                          TextButton(
                            onPressed: _openAllParlours,
                            child: const Text(
                              'See All →',
                              style: TextStyle(
                                color: AppTheme.primaryRose,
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
              if (_loading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(_error!, style: const TextStyle(color: Colors.red)),
                  ),
                )
              else if (topFive.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'No parlours registered within 20 km of your area yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryRose),
                            onPressed: () async {
                              final added = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => RegisterParlourScreen(
                                    initialLat: widget.userLat,
                                    initialLng: widget.userLng,
                                    initialAddress: widget.locationLabel,
                                  ),
                                ),
                              );
                              if (added == true) _loadNearbyParlours();
                            },
                            icon: const Icon(Icons.add_business_outlined),
                            label: const Text('Register Parlour Near You'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _openAllParlours,
                            child: const Text('See All Registered Parlours'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.separated(
                    itemCount: topFive.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index == topFive.length) {
                        return OutlinedButton.icon(
                          onPressed: _openAllParlours,
                          icon: const Icon(Icons.storefront_outlined),
                          label: const Text('See All Parlours'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRose,
                            side: const BorderSide(color: AppTheme.primaryRose),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        );
                      }

                      final parlour = topFive[index];
                      return _ParlourCard(
                        parlour: parlour,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ParlourDetailScreen(
                                parlour: parlour,
                                onBookingCreated: () {
                                  widget.onBookingCreated();
                                  _loadNearbyParlours();
                                },
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParlourCard extends StatelessWidget {
  final BeautyParlour parlour;
  final VoidCallback onTap;

  const _ParlourCard({required this.parlour, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 112,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: parlour.bannerColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.event_available,
                                size: 14, color: AppTheme.primaryRose),
                            const SizedBox(width: 4),
                            Text(
                              '${parlour.activeBookingsToday} Bookings',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.deepPlum,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          if (parlour.distanceKm != null)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '${parlour.distanceKm} km',
                                style: const TextStyle(
                                  color: AppTheme.primaryRose,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                                const SizedBox(width: 3),
                                Text(
                                  '${parlour.rating} (${parlour.reviewCount})',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.spa, color: Colors.white70, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          parlour.tagline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          parlour.name,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepPlum,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Next: ${parlour.nextAvailableSlot}',
                          style: TextStyle(
                            color: Colors.green.shade800,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 15, color: AppTheme.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          parlour.address,
                          style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 15, color: AppTheme.primaryRose),
                      const SizedBox(width: 4),
                      Text(
                        parlour.phone,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.deepPlum,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Call Parlour',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => CallSyncBridge.dialPhone(parlour.phone),
                        icon: const Icon(Icons.call, color: AppTheme.primaryRose, size: 20),
                      ),
                      const SizedBox(width: 4),
                      FilledButton(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primaryRose,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Book Slot',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
