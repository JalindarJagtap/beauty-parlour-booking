import 'package:flutter/material.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';
import 'parlour_detail_screen.dart';

class AllParloursScreen extends StatefulWidget {
  final double? userLat;
  final double? userLng;
  final String initialCategory;
  final VoidCallback onBookingCreated;

  const AllParloursScreen({
    super.key,
    required this.userLat,
    required this.userLng,
    this.initialCategory = 'All',
    required this.onBookingCreated,
  });

  @override
  State<AllParloursScreen> createState() => _AllParloursScreenState();
}

class _AllParloursScreenState extends State<AllParloursScreen> {
  final _searchCtrl = TextEditingController();
  late String _selectedCategory;
  List<BeautyParlour> _parlours = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _loadAllParlours();
  }

  Future<void> _loadAllParlours() async {
    setState(() => _loading = true);
    try {
      final raw = await ApiService.fetchParlours(
        lat: widget.userLat,
        lng: widget.userLng,
        showAll: true,
        category: _selectedCategory,
        search: _searchCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _parlours = raw.map(BeautyParlour.fromJson).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Beauty Parlours'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _loadAllParlours(),
              decoration: const InputDecoration(
                hintText: 'Search all parlours, city, service...',
                prefixIcon: Icon(Icons.search_rounded, color: AppTheme.primaryRose),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat);
                    _loadAllParlours();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _parlours.isEmpty
                    ? const Center(child: Text('No parlours found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: _parlours.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final p = _parlours[index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(14),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ParlourDetailScreen(
                                      parlour: p,
                                      onBookingCreated: widget.onBookingCreated,
                                    ),
                                  ),
                                );
                              },
                              leading: CircleAvatar(
                                radius: 26,
                                backgroundColor: p.bannerColors.first,
                                child: const Icon(Icons.spa, color: Colors.white),
                              ),
                              title: Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.deepPlum,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(p.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                                      Text(' ${p.rating}  •  ${p.activeBookingsToday} bookings'),
                                      if (p.distanceKm != null)
                                        Text(
                                          '  •  ${p.distanceKm} km',
                                          style: const TextStyle(
                                            color: AppTheme.primaryRose,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.call, color: AppTheme.primaryRose),
                                onPressed: () => CallSyncBridge.dialPhone(p.phone),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
