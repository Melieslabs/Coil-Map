import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../salons/data/salon_repository.dart'
    show salonServicesProvider, salonGalleryProvider;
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

/// One tile in the gallery grid. Either loaded from `salon_photos` (`id` +
/// `existingUrl` set, `file` null) or freshly picked and not yet uploaded
/// (`file` set, `id`/`existingUrl` null).
class _GalleryPhoto {
  final String? id;
  final String? existingUrl;
  final XFile? file;

  const _GalleryPhoto.existing({required this.id, required this.existingUrl})
      : file = null;
  const _GalleryPhoto.picked(this.file)
      : id = null,
        existingUrl = null;
}

/// Create or edit a salon listing. Saves as `draft`; publishing (Stripe
/// payment flips it to `pending_payment` -> `published`) happens on the
/// separate payment screen, not here.
///
/// On open, checks whether the current stylist already has a salon row
/// and, if so, loads it (fields + services + cover photo + gallery) so
/// editing doesn't mean re-entering everything from scratch.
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

  List<_GalleryPhoto> _galleryPhotos = [];
  final Set<String> _removedGalleryIds = {};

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
    final photoRows = await client
        .from('salon_photos')
        .select()
        .eq('salon_id', salonId)
        .order('sort_order');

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

      _galleryPhotos = (photoRows as List)
          .map((r) => _GalleryPhoto.existing(
                id: r['id'] as String,
                existingUrl: r['image_url'] as String,
              ))
          .toList();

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

  Future<void> _pickGalleryPhotos() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isEmpty) return;
    setState(() {
      _galleryPhotos.addAll(picked.map((f) => _GalleryPhoto.picked(f)));
    });
  }

  void _removeGalleryPhoto(int index) {
    final photo = _galleryPhotos[index];
    setState(() {
      if (photo.id != null) _removedGalleryIds.add(photo.id!);
      _galleryPhotos.removeAt(index);
    });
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
        final path =
            '$ownerId/cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('salon-photos').uploadBinary(path, bytes);
        coverUrl = client.storage.from('salon-photos').getPublicUrl(path);
      }
      // If no new image was picked, leave cover_image_url out of the
      // update entirely — the existing one (if any) is left untouched.

      // .select().single() to get the row back — services/gallery need
      // salon_id, which upsert() alone doesn't return.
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

      // Gallery: remove rows the user took out, then upload+insert any
      // newly picked photos. Nothing here reorders or updates rows that
      // were already saved and left untouched — no drag-reorder UI yet,
      // so existing sort_order values are left as-is.
      // NOTE: this only removes the DB row, not the underlying Storage
      // object — deleting the file too needs the storage path, which
      // isn't stored separately from the public URL. Left as a cleanup
      // TODO rather than guessed at.
      for (final id in _removedGalleryIds) {
        await client.from('salon_photos').delete().eq('id', id);
      }

      final alreadyKept =
          _galleryPhotos.where((p) => p.id != null).length;
      var newIndex = 0;
      for (final photo in _galleryPhotos) {
        if (photo.file == null) continue; // already-saved photo, skip
        final bytes = await photo.file!.readAsBytes();
        final path =
            '$ownerId/gallery_${DateTime.now().millisecondsSinceEpoch}_$newIndex.jpg';
        await client.storage.from('salon-photos').uploadBinary(path, bytes);
        final url = client.storage.from('salon-photos').getPublicUrl(path);
        await client.from('salon_photos').insert({
          'salon_id': salonId,
          'image_url': url,
          'sort_order': alreadyKept + newIndex,
        });
        newIndex++;
      }

      ref.invalidate(myStylistSalonProvider);
      ref.invalidate(salonServicesProvider(salonId));
      ref.invalidate(salonGalleryProvider(salonId));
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
          title: Text(
              _existingSalonId == null ? 'Create Listing' : 'Edit Listing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CoverPhotoPicker(
            coverImage: _coverImage,
            existingCoverUrl: _existingCoverUrl,
            onTap: _pickCover,
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Basic info'),
          const SizedBox(height: 10),
          _LabeledField(label: 'Salon name', controller: _nameCtrl),
          const SizedBox(height: 12),
          _LabeledField(label: 'Description', controller: _descCtrl, maxLines: 3),
          const SizedBox(height: 24),
          const _SectionLabel('Location'),
          const SizedBox(height: 10),
          _LabeledField(label: 'City', controller: _cityCtrl),
          const SizedBox(height: 12),
          _LabeledField(label: 'State', controller: _stateCtrl),
          const SizedBox(height: 12),
          _LabeledField(label: 'Country', controller: _countryCtrl),
          const SizedBox(height: 12),
          _LabeledField(label: 'Address', controller: _addressCtrl),
          const SizedBox(height: 24),
          const _SectionLabel('Contact'),
          const SizedBox(height: 10),
          _LabeledField(
            label: 'Phone',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionLabel('Services'),
              TextButton.icon(
                onPressed: () => setState(() => _services.add(_ServiceRow())),
                icon: const FaIcon(FontAwesomeIcons.plus,
                    color: AppColors.accent, size: 14),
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
          const SizedBox(height: 10),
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
                      icon: const FaIcon(FontAwesomeIcons.xmark,
                          color: AppColors.textMuted, size: 16),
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
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionLabel('Gallery'),
              TextButton.icon(
                onPressed: _pickGalleryPhotos,
                icon: const FaIcon(FontAwesomeIcons.images,
                    color: AppColors.accent, size: 14),
                label: const Text('Add photos',
                    style: TextStyle(color: AppColors.accent)),
              ),
            ],
          ),
          const Text(
            'Show off your work — before/after shots, the space, your team.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _GalleryGrid(
            photos: _galleryPhotos,
            onRemove: _removeGalleryPhoto,
            onAdd: _pickGalleryPhotos,
          ),
          const SizedBox(height: 24),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;
  final TextInputType? keyboardType;

  const _LabeledField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: 'Enter $label'.toLowerCase()),
        ),
      ],
    );
  }
}

class _CoverPhotoPicker extends StatelessWidget {
  final XFile? coverImage;
  final String? existingCoverUrl;
  final VoidCallback onTap;

  const _CoverPhotoPicker({
    required this.coverImage,
    required this.existingCoverUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasExisting = coverImage == null && existingCoverUrl != null;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          height: 160,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            image: hasExisting
                ? DecorationImage(
                    image: NetworkImage(existingCoverUrl!), fit: BoxFit.cover)
                : null,
          ),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: hasExisting ? Colors.black38 : null,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FaIcon(FontAwesomeIcons.camera,
                    color: hasExisting ? Colors.white : AppColors.textMuted,
                    size: 22),
                const SizedBox(height: 8),
                Text(
                  coverImage != null
                      ? 'New cover photo selected'
                      : (hasExisting
                          ? 'Tap to change cover photo'
                          : 'Tap to add cover photo'),
                  style: TextStyle(
                      color: hasExisting ? Colors.white : AppColors.textMuted,
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryGrid extends StatelessWidget {
  final List<_GalleryPhoto> photos;
  final ValueChanged<int> onRemove;
  final VoidCallback onAdd;

  const _GalleryGrid({
    required this.photos,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < photos.length; i++) _tile(photos[i], i),
        GestureDetector(
          onTap: onAdd,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppColors.textMuted.withOpacity(0.3), width: 1),
            ),
            child: const Center(
              child: FaIcon(FontAwesomeIcons.plus,
                  color: AppColors.textMuted, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(_GalleryPhoto photo, int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 90,
            height: 90,
            child: photo.existingUrl != null
                ? Image.network(photo.existingUrl!, fit: BoxFit.cover)
                : FutureBuilder<Uint8List>(
                    future: photo.file!.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return Container(color: AppColors.surface);
                      }
                      return Image.memory(snapshot.data!, fit: BoxFit.cover);
                    },
                  ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => onRemove(index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const FaIcon(FontAwesomeIcons.xmark,
                  color: Colors.white, size: 12),
            ),
          ),
        ),
      ],
    );
  }
}