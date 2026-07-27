# CoilMap

## Setup
1. `flutter create .` in this folder if you need platform folders (android/ios), or drop this `lib/` into an existing Flutter project.
2. `flutter pub get`
3. Run `supabase/schema.sql` in your Supabase project's SQL editor.
4. Create a public Storage bucket named `salon-photos`.
5. Run with your Supabase credentials:
   ```
   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=xxxx
   ```

## What's built
- Full schema + RLS (the Stripe payment gate is enforced at the DB level: `salons` select policy only exposes `listing_status = 'published'` to non-owners — no client-side filtering needed).
- Auth: signup with role selection, login, profile fetch.
- Consumer flow: home (categories + nearby), search with location/category filters, salon detail (services + gallery + call/book), booking (table_calendar + fixed time slots), my bookings.
- Stylist dashboard: listing status, booking accept/decline.
- Theme: exact tokens from spec, applied via ThemeData so widgets don't hardcode colors.

## Not done — needs your input before building further
- **Stripe**: `payment_screen.dart` is a stub. You need a Supabase Edge Function with the Stripe secret key that creates a PaymentIntent and, on webhook, flips `listing_status` to `published` and inserts into `payments`. Client-side Stripe secret keys are never safe to ship — this can't be finished purely in Flutter.
- **Listing services/gallery editor**: `create_edit_listing_screen.dart` saves the salon row and cover photo only. Adding/removing `services` rows and gallery photos follows the same pattern (see comment in that file) but isn't written yet.
- **Signup + email confirmation**: if your Supabase project requires email confirmation, `auth_repository.dart`'s profile-row insert will fail (no session yet when `signUp` returns). Either disable email confirmation for v1, or move the profile insert to a `on_auth_user_created` Postgres trigger instead of client-side insert — more robust either way.
- **Rating**: `salons.rating` is a plain column with no automatic computation. Decide whether it's manually set by admin, or computed via a trigger/view averaging booking reviews (which aren't modeled yet — no reviews table in the current spec).
