import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/salon_repository.dart';
import 'home_screen.dart' show categories;
import '../../../widgets/animated_entry.dart';

final searchParamsProvider =
    StateProvider<SalonSearchParams>((ref) => const SalonSearchParams());

class SearchResultsScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const SearchResultsScreen({super.key, this.initialCategory});

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  @override
  void initState() {
    super.initState();
    // Seed the filter from the category chip tapped on Home, if any.
    // Runs once per screen instance — after this, filters are driven by
    // in-screen interaction only, so we don't fight the user's later taps.
    if (widget.initialCategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(searchParamsProvider.notifier).state =
            SalonSearchParams(category: widget.initialCategory);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final params = ref.watch(searchParamsProvider);
    final results = ref.watch(salonSearchProvider(params));

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Salon name'),
              onSubmitted: (value) {
                ref.read(searchParamsProvider.notifier).state =
                    SalonSearchParams(
                        query: value,
                        category: params.category,
                        city: params.city,
                        state: params.state,
                        country: params.country);
              },
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final selected = params.category == categories[i];
                return ChoiceChip(
                  label: Text(categories[i]),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(searchParamsProvider.notifier).state =
                        SalonSearchParams(
                            query: params.query,
                            category: selected ? null : categories[i],
                            city: params.city,
                            state: params.state,
                            country: params.country);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: results.when(
              data: (salons) => salons.isEmpty
                  ? const Center(
                      child: Text('No salons match your filters.',
                          style: TextStyle(color: AppColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: salons.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final s = salons[i];
                        return AnimatedEntry(
                          // Cap the stagger so a long results list doesn't
                          // take forever to finish animating in.
                          delay: Duration(
                              milliseconds: 40 * (i > 8 ? 8 : i)),
                          child: ListTile(
                            tileColor: AppColors.surface,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.card)),
                            title: Text(s.name),
                            subtitle:
                                Text('${s.locationLabel} · ★ ${s.rating}'),
                            onTap: () => context.push('/salon/${s.id}'),
                          ),
                        );
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                  child: Text('Search failed: $e',
                      style: const TextStyle(color: Colors.redAccent))),
            ),
          ),
        ],
      ),
    );
  }
}
