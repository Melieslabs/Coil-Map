import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/salon_repository.dart';
import '../../../widgets/floating_nav.dart';

const categories = [
  'Locs',
  'Braids',
  'Twists',
  'Natural Cuts',
  'Wigs',
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(salonSearchProvider(const SalonSearchParams()));

    return ConsumerScaffold(
      appBar: AppBar(title: const Text('CoilMap')),
      currentIndex: 0,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, kFloatingNavHeight + kFloatingNavBottomMargin + 24),
          children: [
            GestureDetector(
              onTap: () => context.push('/search'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, color: AppColors.textMuted),
                    SizedBox(width: 8),
                    Text('Search salons near you',
                        style: TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(categories[i]),
                  onPressed: () => context.push('/search', extra: categories[i]),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Text(
                'List your salon on CoilMap — reach new clients today.',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Nearby Salons',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            nearby.when(
              data: (salons) => SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: salons.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final s = salons[i];
                    return GestureDetector(
                      onTap: () => context.push('/salon/${s.id}'),
                      child: Container(
                        width: 160,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: s.coverImageUrl != null
                                    ? Image.network(s.coverImageUrl!,
                                        fit: BoxFit.cover, width: double.infinity)
                                    : Container(color: AppColors.background),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(s.locationLabel,
                                style: const TextStyle(
                                    color: AppColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Could not load salons: $e',
                  style: const TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
  }
}
