import 'package:flutter/material.dart';
import '../models/parlour_models.dart';
import '../services/api_service.dart';
import '../services/call_sync_bridge.dart';
import '../theme/app_theme.dart';

class RegisterParlourScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String initialAddress;

  const RegisterParlourScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.initialAddress = '',
  });

  @override
  State<RegisterParlourScreen> createState() => _RegisterParlourScreenState();
}

class _RegisterParlourScreenState extends State<RegisterParlourScreen> {
  final _nameCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _serviceNameCtrl = TextEditingController();
  final _servicePriceCtrl = TextEditingController();

  String _category = 'Bridal';
  double? _lat;
  double? _lng;
  bool _saving = false;

  final List<Map<String, dynamic>> _services = [
    {'name': 'Facial & Glow', 'price': 999, 'duration': '45 min'},
    {'name': 'Bridal Makeup', 'price': 4999, 'duration': '2 hr'},
  ];

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLat;
    _lng = widget.initialLng;
    _addressCtrl.text = widget.initialAddress;
    if (_lat == null || _lng == null) {
      _detectGps();
    }
  }

  Future<void> _detectGps() async {
    final loc = await CallSyncBridge.getCurrentLocation();
    if (loc != null && mounted) {
      setState(() {
        _lat = double.tryParse('${loc['lat']}');
        _lng = double.tryParse('${loc['lng']}');
        if (_addressCtrl.text.trim().isEmpty) {
          _addressCtrl.text = (loc['label'] ?? '').toString();
        }
      });
    }
  }

  void _addService() {
    final sName = _serviceNameCtrl.text.trim();
    final sPrice = int.tryParse(_servicePriceCtrl.text.trim()) ?? 0;
    if (sName.isEmpty || sPrice <= 0) return;
    setState(() {
      _services.add({'name': sName, 'price': sPrice, 'duration': '45 min'});
      _serviceNameCtrl.clear();
      _servicePriceCtrl.clear();
    });
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter parlour name, address & 10-digit phone.')),
      );
      return;
    }
    if (_lat == null || _lng == null) {
      await _detectGps();
      if (_lat == null || _lng == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable GPS Location to register parlour.')),
        );
        return;
      }
    }

    setState(() => _saving = true);
    try {
      await ApiService.registerParlour(
        name: _nameCtrl.text.trim(),
        tagline: _taglineCtrl.text.trim().isEmpty ? _category : _taglineCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        category: _category,
        latitude: _lat!,
        longitude: _lng!,
        services: _services,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _serviceNameCtrl.dispose();
    _servicePriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = MockParlourData.categories.where((c) => c != 'All').toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Register Beauty Parlour')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardPink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.my_location, color: AppTheme.primaryRose),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _lat != null && _lng != null
                        ? 'GPS Ready: ${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}'
                        : 'GPS not detected yet',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.deepPlum),
                  ),
                ),
                TextButton(onPressed: _detectGps, child: const Text('Refresh')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Parlour Name *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Contact Number *'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Primary Category'),
            items: categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _category = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _taglineCtrl,
            decoration: const InputDecoration(
              labelText: 'Specialities (e.g. Bridal, Facial, Hair)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(labelText: 'Shop Address *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cityCtrl,
            decoration: const InputDecoration(labelText: 'Taluka / City (e.g. Rahata)'),
          ),
          const SizedBox(height: 18),
          const Text(
            'Services',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppTheme.deepPlum),
          ),
          const SizedBox(height: 8),
          ..._services.map(
            (s) => ListTile(
              dense: true,
              title: Text('${s['name']}'),
              trailing: Text('₹${s['price']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _serviceNameCtrl,
                  decoration: const InputDecoration(hintText: 'Service name'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _servicePriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: '₹ Price'),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle, color: AppTheme.primaryRose, size: 30),
                onPressed: _addService,
              ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryRose,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Save & Publish Parlour', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
