import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../salons/data/salon_repository.dart' show salonSearchProvider;
import 'stylist_dashboard_screen.dart' show myStylistSalonProvider;

/// Stripe checkout to publish/renew a listing.
///
/// TEMPORARILY BYPASSED — Stripe wiring deferred. This screen currently
/// publishes the listing directly with no payment step. Before shipping,
/// swap _publish() back to a real Supabase Edge Function that:
///   1. Creates a Stripe PaymentIntent for the listing fee.
///   2. On webhook confirmation, updates salons.listing_status = 'published'
///      and inserts a row into `payments`.
/// The client would only call the Edge Function and present the Stripe
/// sheet (flutter_stripe's confirmPayment) with the returned client_secret.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _processing = false;

  Future<void> _publish() async {
    setState(() => _processing = true);
    try {
      final client = ref.read(supabaseProvider);
      final ownerId = client.auth.currentUser!.id;
      // No payment recorded — bypass only. `owner_id` is unique, so this
      // always targets exactly the current stylist's one salon row.
      await client
          .from('salons')
          .update({'listing_status': 'published'}).eq('owner_id', ownerId);
      ref.invalidate(myStylistSalonProvider);
      ref.invalidate(salonSearchProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Publish Listing')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const FaIcon(FontAwesomeIcons.store,
                        color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Publish your listing',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'A listing fee applies to publish and keep your salon '
                    'visible in customer search.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.accent.withOpacity(0.4)),
              ),
              child: const Row(
                children: [
                  FaIcon(FontAwesomeIcons.circleInfo,
                      color: AppColors.accent, size: 16),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Dev mode: payment is skipped for now — this '
                      'publishes the listing immediately with no charge.',
                      style: TextStyle(color: AppColors.accent, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _processing ? null : _publish,
              child: _processing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Publish (no payment yet)'),
            ),
          ],
        ),
      ),
    );
  }
}