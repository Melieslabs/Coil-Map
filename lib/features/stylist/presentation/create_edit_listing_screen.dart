import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../salons/data/salon_repository.dart' show salonServicesProvider;
import 'stylist_dashboard_screen.dart' show myStylistSalonProvider;

/// One row in the services editor. Owns its own controllers so the list
/// can grow/shrink freely; disposed alongside the parent state.
class _ServiceRow {
  /// Null for a row the user just added; set once it's a row loaded from
  /// (or saved to) an existing DB row. Lets save() update-in-place instead
  /// of delete+recreate, which would break once a service has bookings.
  String? id;
  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final durationCtrl = TextEditingController(text: '60');

  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
  }
}

/// Create or edit a salon listing. Saves as `draft`; publishing (Stripe
/// payment flips it to `pending_payment` -> `published`) happens on the
/// separate payment screen, not here.
///
/// On open, checks whether the current stylist already has a salon row
/// and, if so, loads it (fields + services + cover photo preview) so
/// editing doesn't mean re-typing everything from scratch.
class CreateEditListingScreen extends ConsumerStatefulWidget {
  const CreateEditListingScreen({super.key});

  @override
  ConsumerState<CreateEditListingScreen> createState() =>
      _CreateEditListingScreenState();
}

class _CreateEditListingScreenState
    extends ConsumerState<CreateEditListingScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  XFile? _coverImage;
  String? _existingCoverUrl;
  String? _existingSalonId;
  bool _saving = false;
  bool _loadingExisting = true;

  List<_ServiceRow> _services = [_ServiceRow()];
  Set<String> _initialServiceIds = {};
  Map<String, String> _removedServiceNames = {};

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final client = ref.read(supabaseProvider);
    final ownerId = client.auth.currentUser?.id;
    if (ownerId == null) {
      setState(() => _loadingExisting = false);
      return;
    }

    final row = await client
        .from('salons')
        .select()
        .eq('owner_id', ownerId)
        .maybeSingle();

    if (row == null) {
      if (mounted) setState(() => _loadingExisting = false);
      return;
    }

    final salonId = row['id'] as String;
    final serviceRows =
        await client.from('services').select().eq('salon_id', salonId);

    if (!mounted) return;
    setState(() {
      _existingSalonId = salonId;
      _nameCtrl.text = (row['name'] as String?) ?? '';
      _descCtrl.text = (row['description'] as String?) ?? '';
      _cityCtrl.text = (row['city'] as String?) ?? '';
      _stateCtrl.text = (row['state'] as String?) ?? '';
      _countryCtrl.text = (row['country'] as String?) ?? '';
      _phoneCtrl.text = (row['phone'] as String?) ?? '';
      _addressCtrl.text = (row['address'] as String?) ?? '';
      _existingCoverUrl = row['cover_image_url'] as String?;

      if ((serviceRows as List).isNotEmpty) {
        for (final s in _services) {
          s.dispose();
        }
        _services = serviceRows.map((r) {
          final svc = _ServiceRow();
          svc.id = r['id'] as String;
          svc.nameCtrl.text = r['name'] as String;
          svc.priceCtrl.text = (r['price'] as num).toString();
          svc.durationCtrl.text = (r['duration_minutes'] as num).toString();
          return svc;
        }).toList();
        _initialServiceIds =
            serviceRows.map((r) => r['id'] as String).toSet();
        _removedServiceNames = {
          for (final r in serviceRows) r['id'] as String: r['name'] as String
        };
      }

      _loadingExisting = false;
    });
  }

  @override
  void dispose() {
    for (final s in _services) {
      s.dispose();
    }
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _coverImage = picked);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final client = ref.read(supabaseProvider);
    final ownerId = client.auth.currentUser?.id;
    if (ownerId == null) return;

    try {
      String? coverUrl;
      if (_coverImage != null) {
        final bytes = await _coverImage!.readAsBytes();
        final path = '$ownerId/cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('salon-photos').uploadBinary(path, bytes);
        coverUrl = client.storage.from('salon-photos').getPublicUrl(path);
      }
      // If no new image was picked, leave cover_image_url out of the
      // update entirely — the existing one (if any) is left untouched.

      // .select().single() to get the row back — services need salon_id,
      // which upsert() alone doesn't return.
      final salonRow = await client.from('salons').upsert({
        'owner_id': ownerId,
        'name': _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'country': _countryCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        if (coverUrl != null) 'cover_image_url': coverUrl,
        'listing_status': 'draft',
      }, onConflict: 'owner_id').select().single();
      final salonId = salonRow['id'] as String;

      // Diff against what was loaded, rather than delete-all-then-insert:
      // a service with existing bookings can't be deleted (FK constraint
      // on bookings.service_id), so wiping and recreating every row broke
      // as soon as any service had a booking against it.
      final currentIds =
          _services.map((s) => s.id).whereType<String>().toSet();
      final removedIds = _initialServiceIds.difference(currentIds);

      final skippedDeletes = <String>[];
      for (final id in removedIds) {
        try {
          await client.from('services').delete().eq('id', id);
        } on PostgrestException catch (e) {
          if (e.code == '23503') {
            // Has existing bookings — leave it in place rather than crash.
            skippedDeletes.add(_removedServiceNames[id] ?? 'A service');
          } else {
            rethrow;
          }
        }
      }

      for (final s in _services) {
        final name = s.nameCtrl.text.trim();
        if (name.isEmpty) continue; // unused blank "add service" row
        final data = {
          'name': name,
          'price': double.tryParse(s.priceCtrl.text.trim()) ?? 0,
          'duration_minutes': int.tryParse(s.durationCtrl.text.trim()) ?? 60,
        };
        if (s.id != null) {
          await client.from('services').update(data).eq('id', s.id!);
        } else {
          await client
              .from('services')
              .insert({...data, 'salon_id': salonId});
        }
      }

      // TODO: gallery photo uploads into `salon_photos` (before/after
      // gallery) — cover photo works, gallery does not yet.

      ref.invalidate(myStylistSalonProvider);
      ref.invalidate(salonServicesProvider(salonId));
      if (mounted) {
        if (skippedDeletes.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                "${skippedDeletes.join(', ')} couldn't be removed — "
                'already has bookings against it, so it stays listed.'),
          ));
        }
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingExisting) {
      return Scaffold(
        appBar: AppBar(title: const Text('Salon Listing')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
          title: Text(_existingSalonId == null ? 'Create Listing' : 'Edit Listing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _pickCover,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 140,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(18),
                  image: (_coverImage == null && _existingCoverUrl != null)
                      ? DecorationImage(
                          image: NetworkImage(_existingCoverUrl!),
                          fit: BoxFit.cover)
                      : null,
                ),
                child: Container(
                  color: (_existingCoverUrl != null && _coverImage == null)
                      ? Colors.black38
                      : null,
                  alignment: Alignment.center,
                  child: Text(
                    _coverImage != null
                        ? 'New cover photo selected'
                        : (_existingCoverUrl != null
                            ? 'Tap to change cover photo'
                            : 'Tap to add cover photo'),
                    style: TextStyle(
                        color: _existingCoverUrl != null && _coverImage == null
                            ? Colors.white
                            : null),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'Salon name')),
          const SizedBox(height: 12),
          TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Description')),
          const SizedBox(height: 12),
          TextField(
              controller: _cityCtrl,
              decoration: const InputDecoration(hintText: 'City')),
          const SizedBox(height: 12),
          TextField(
              controller: _stateCtrl,
              decoration: const InputDecoration(hintText: 'State')),
          const SizedBox(height: 12),
          TextField(
              controller: _countryCtrl,
              decoration: const InputDecoration(hintText: 'Country')),
          const SizedBox(height: 12),
          TextField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(hintText: 'Phone')),
          const SizedBox(height: 12),
          TextField(
              controller: _addressCtrl,
              decoration: const InputDecoration(hintText: 'Address')),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Services',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              TextButton.icon(
                onPressed: () => setState(() => _services.add(_ServiceRow())),
                icon: const Icon(Icons.add, color: AppColors.accent),
                label: const Text('Add service',
                    style: TextStyle(color: AppColors.accent)),
              ),
            ],
          ),
          const Text(
            'At least one service is required — customers pick from this '
            'list when booking.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _services.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _services[i].nameCtrl,
                        decoration:
                            const InputDecoration(hintText: 'Service name'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _services[i].priceCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: 'Price'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _services[i].durationCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: 'Mins'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: _services.length == 1
                          ? null // keep at least one row visible
                          : () => setState(() {
                                _services[i].dispose();
                                _services.removeAt(i);
                              }),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
