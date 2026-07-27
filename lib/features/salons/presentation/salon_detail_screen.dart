import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart' show launchUrl;

import '../../../core/theme/app_theme.dart';
import '../data/salon_repository.dart';

class SalonDetailScreen extends ConsumerWidget {
  final String salonId;
  const SalonDetailScreen({super.key, required this.salonId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salon = ref.watch(salonDetailProvider(salonId));
    final services = ref.watch(salonServicesProvider(salonId));

    return Scaffold(
      body: salon.when(
        data: (s) => CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 220,
              backgroundColor: AppColors.background,
              flexibleSpace: FlexibleSpaceBar(
                background: s.coverImageUrl != null
                    ? Image.network(s.coverImageUrl!, fit: BoxFit.cover)
                    : Container(color: AppColors.surface),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('★ ${s.rating}  ·  ${s.locationLabel}, ${s.country}',
                        style: const TextStyle(color: AppColors.textMuted)),
                    if (s.address != null) ...[
                      const SizedBox(height: 4),
                      Text(s.address!,
                          style: const TextStyle(color: AppColors.textMuted)),
                    ],
                    const SizedBox(height: 12),
                    if (s.description != null) Text(s.description!),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () =>
                                context.push('/salon/$salonId/book'),
                            child: const Text('Book Now'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: s.phone == null
                                ? null
                                : () => launchUrl(Uri.parse('tel:${s.phone}')),
                            child: const Text('Call'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Services',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    services.when(
                      data: (list) => Column(
                        children: list
                            .map((svc) => Card(
                                  child: ListTile(
                                    title: Text(svc.name),
                                    subtitle:
                                        Text('${svc.durationMinutes} min'),
                                    trailing: Text(
                                        '\$${svc.price.toStringAsFixed(2)}'),
                                  ),
                                ))
                            .toList(),
                      ),
                      loading: () => const CircularProgressIndicator(),
                      error: (e, _) => Text('$e'),
                    ),
                    const SizedBox(height: 24),
                    const Text('Gallery',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Consumer(
                      builder: (context, ref, _) {
                        final gallery = ref.watch(salonGalleryProvider(salonId));
                        return gallery.when(
                          data: (photos) => photos.isEmpty
                              ? const Text('No photos yet.',
                                  style: TextStyle(color: AppColors.textMuted))
                              : SizedBox(
                                  height: 100,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: photos.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (context, i) => ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(photos[i],
                                          width: 100,
                                          height: 100,
                                          fit: BoxFit.cover),
                                    ),
                                  ),
                                ),
                          loading: () => const CircularProgressIndicator(),
                          error: (e, _) => Text('$e'),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load salon: $e')),
      ),
    );
  }
}
