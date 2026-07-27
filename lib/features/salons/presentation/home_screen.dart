import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../data/salon_repository.dart';
import '../../../widgets/floating_nav.dart';

const categories = [
  'Locs',
  'Braids',
  'Twists',
  'Natural Cuts',
  'Wigs',
];

const _categoryIcons = {
  'Locs': Icons.waves_rounded,
  'Braids': Icons.grain_rounded,
  'Twists': Icons.sync_rounded,
  'Natural Cuts': Icons.content_cut_rounded,
  'Wigs': Icons.face_retouching_natural_rounded,
};

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(salonSearchProvider(const SalonSearchParams()));
    final user = ref.watch(currentAppUserProvider);
    final firstName = (user.valueOrNull?.fullName ?? '').split(' ').first;

    return ConsumerScaffold(
      currentIndex: 0,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: () async =>
              ref.invalidate(salonSearchProvider(const SalonSearchParams())),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, kFloatingNavHeight + kFloatingNavBottomMargin + 24),
            children: [
              Text(
                firstName.isEmpty ? 'Welcome back' : 'Hey, $firstName 👋',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text('Find a stylist who gets your hair.',
                  style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => context.push('/search'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final label = categories[i];
                    final icon =
                        _categoryIcons[label] ?? Icons.content_cut_rounded;
                    return GestureDetector(
                      onTap: () => context.push('/search', extra: label),
                      child: Container(
                        width: 72,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, color: AppColors.accent, size: 22),
                            const SizedBox(height: 6),
                            Text(label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'List your salon on CoilMap — reach new clients today.',
                        style: TextStyle(
                            color: Colors.black, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.black12,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_forward_rounded,
                          color: Colors.black),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Nearby Salons',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              nearby.when(
                data: (salons) {
                  if (salons.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.storefront_outlined,
                              color: AppColors.textMuted, size: 32),
                          SizedBox(height: 8),
                          Text('No published salons yet',
                              style: TextStyle(color: AppColors.textMuted)),
                        ],
                      ),
                    );
                  }
                  return SizedBox(
                    height: 200,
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
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        child: SizedBox(
                                          width: double.infinity,
                                          height: double.infinity,
                                          child: s.coverImageUrl != null
                                              ? Image.network(
                                                  s.coverImageUrl!,
                                                  fit: BoxFit.cover)
                                              : Container(
                                                  color: AppColors.background,
                                                  alignment: Alignment.center,
                                                  child: const Icon(
                                                      Icons.storefront_rounded,
                                                      color: AppColors
                                                          .textMuted),
                                                ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 6,
                                        left: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.black54,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.star_rounded,
                                                  color: AppColors.accent,
                                                  size: 12),
                                              const SizedBox(width: 2),
                                              Text('${s.rating}',
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded,
                                        color: AppColors.textMuted, size: 12),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: Text(s.locationLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Could not load salons: $e',
                    style: const TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
