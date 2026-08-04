import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../data/salon_repository.dart';
import '../../../widgets/floating_nav.dart';
import '../../../widgets/animated_entry.dart';
import '../../../widgets/skeleton.dart';
import '../../../widgets/glass_reveal_header.dart'; // exports GlassSliverHeader

const categories = [
  'Locs',
  'Braids',
  'Twists',
  'Natural Cuts',
  'Wigs',
];

const _categoryIcons = {
  'Locs': FontAwesomeIcons.water,
  'Braids': FontAwesomeIcons.braille,
  'Twists': FontAwesomeIcons.arrowsSpin,
  'Natural Cuts': FontAwesomeIcons.scissors,
  'Wigs': FontAwesomeIcons.crown,
};

class _SalonCard extends StatelessWidget {
  final dynamic salon;
  const _SalonCard({required this.salon});

  @override
  Widget build(BuildContext context) {
    final s = salon;
    return GestureDetector(
      onTap: () => context.push('/salon/${s.id}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      height: double.infinity,
                      child: s.coverImageUrl != null
                          ? Image.network(s.coverImageUrl!, fit: BoxFit.cover)
                          : Container(
                              color: AppColors.background,
                              alignment: Alignment.center,
                              child: const FaIcon(FontAwesomeIcons.store,
                                  color: AppColors.textMuted, size: 20),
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
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const FaIcon(FontAwesomeIcons.solidStar,
                              color: AppColors.accent, size: 10),
                          const SizedBox(width: 3),
                          Text('${s.rating}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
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
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Row(
              children: [
                const FaIcon(FontAwesomeIcons.locationDot,
                    color: AppColors.textMuted, size: 10),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(s.locationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(salonSearchProvider(const SalonSearchParams()));
    final user = ref.watch(currentAppUserProvider);
    final firstName = (user.valueOrNull?.fullName ?? '').split(' ').first;

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async =>
            ref.invalidate(salonSearchProvider(const SalonSearchParams())),
        child: CustomScrollView(
          slivers: [
            GlassSliverHeader(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    firstName.isEmpty ? 'Welcome back' : 'Hey, $firstName 👋',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text('Find a stylist who gets your hair.',
                      style: TextStyle(color: AppColors.textMuted)),
                ],
              ),
              searchBar: GestureDetector(
                onTap: () => context.push('/search'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: const Row(
                    children: [
                      FaIcon(FontAwesomeIcons.magnifyingGlass,
                          color: AppColors.textMuted, size: 16),
                      SizedBox(width: 10),
                      Text('Search salons near you',
                          style: TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16,
                    kFloatingNavHeight + kFloatingNavBottomMargin + 24),
                child: Column(
                  children: [
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final label = categories[i];
                      final icon =
                          _categoryIcons[label] ?? FontAwesomeIcons.scissors;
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
                              FaIcon(icon, color: AppColors.accent, size: 18),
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
                        child: const FaIcon(FontAwesomeIcons.arrowRight,
                            color: Colors.black, size: 16),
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
                            FaIcon(FontAwesomeIcons.store,
                                color: AppColors.textMuted, size: 28),
                            SizedBox(height: 8),
                            Text('No published salons yet',
                                style: TextStyle(color: AppColors.textMuted)),
                          ],
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 200,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: salons.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, i) {
                              final s = salons[i];
                              return AnimatedEntry(
                                delay: Duration(milliseconds: 60 * i),
                                child: SizedBox(
                                  width: 160,
                                  child: _SalonCard(salon: s),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Text('All Salons',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: salons.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemBuilder: (context, i) {
                            return AnimatedEntry(
                              delay: Duration(milliseconds: 40 * i.clamp(0, 8)),
                              child: _SalonCard(salon: salons[i]),
                            );
                          },
                        ),
                      ],
                    );
                  },
                  loading: () => SizedBox(
                    height: 200,
                    child: Skeleton(
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: 4,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, __) => Container(
                          width: 160,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: SkeletonBox(
                                    height: double.infinity, radius: 12),
                              ),
                              SizedBox(height: 8),
                              SkeletonBox(width: 100, height: 14),
                              SizedBox(height: 6),
                              SkeletonBox(width: 70, height: 11),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => Text('Could not load salons: $e',
                      style: const TextStyle(color: Colors.redAccent)),
                ),
                    ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}