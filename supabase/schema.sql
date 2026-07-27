-- CoilMap schema
-- Run in Supabase SQL editor. Assumes auth.users already exists (Supabase Auth).

create type user_role as enum ('consumer', 'stylist');
create type listing_status as enum ('draft', 'pending_payment', 'published');
create type booking_status as enum ('pending', 'confirmed', 'cancelled');
create type payment_status as enum ('pending', 'succeeded', 'failed');

-- Public profile row, 1:1 with auth.users
create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  role user_role not null,
  full_name text,
  created_at timestamptz not null default now()
);

create table public.salons (
  id uuid primary key default gen_random_uuid(),
  -- unique: v1 is one salon per stylist account (dashboard queries by
  -- owner_id expecting a single row; the client also upserts on this
  -- column). Revisit if multi-location stylists become a real need.
  owner_id uuid not null unique references public.users(id) on delete cascade,
  name text not null,
  description text,
  city text not null,
  state text,
  country text not null,
  phone text,
  address text,
  cover_image_url text,
  rating numeric(2,1) default 0,        -- denormalized avg, updated via trigger/edge fn later
  listing_status listing_status not null default 'draft',
  created_at timestamptz not null default now()
);

create table public.salon_photos (
  id uuid primary key default gen_random_uuid(),
  salon_id uuid not null references public.salons(id) on delete cascade,
  image_url text not null,
  is_gallery_before_after boolean not null default false,
  sort_order int not null default 0
);

create table public.services (
  id uuid primary key default gen_random_uuid(),
  salon_id uuid not null references public.salons(id) on delete cascade,
  name text not null,
  price numeric(10,2) not null,
  duration_minutes int not null default 60
);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  salon_id uuid not null references public.salons(id) on delete cascade,
  consumer_id uuid not null references public.users(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete restrict,
  date date not null,
  time_slot text not null,              -- e.g. "14:00" — simple slot label, v1 has no availability sync
  status booking_status not null default 'pending',
  created_at timestamptz not null default now()
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  salon_id uuid not null references public.salons(id) on delete cascade,
  stripe_payment_id text not null,
  amount numeric(10,2) not null,
  status payment_status not null default 'pending',
  created_at timestamptz not null default now()
);

create index idx_salons_search on public.salons (country, state, city, listing_status);
create index idx_salon_photos_salon on public.salon_photos (salon_id);
create index idx_services_salon on public.services (salon_id);
create index idx_bookings_salon on public.bookings (salon_id);
create index idx_bookings_consumer on public.bookings (consumer_id);

-- ── Row Level Security ──────────────────────────────────────────────
alter table public.users enable row level security;
alter table public.salons enable row level security;
alter table public.salon_photos enable row level security;
alter table public.services enable row level security;
alter table public.bookings enable row level security;
alter table public.payments enable row level security;

create policy "users_select_self" on public.users
  for select using (auth.uid() = id);
create policy "users_update_self" on public.users
  for update using (auth.uid() = id);
create policy "users_insert_self" on public.users
  for insert with check (auth.uid() = id);

create policy "salons_select_published" on public.salons
  for select using (listing_status = 'published' or owner_id = auth.uid());
create policy "salons_insert_owner" on public.salons
  for insert with check (owner_id = auth.uid());
create policy "salons_update_owner" on public.salons
  for update using (owner_id = auth.uid());
create policy "salons_delete_owner" on public.salons
  for delete using (owner_id = auth.uid());

create policy "photos_select" on public.salon_photos
  for select using (
    exists (select 1 from public.salons s where s.id = salon_id
            and (s.listing_status = 'published' or s.owner_id = auth.uid()))
  );
create policy "photos_write_owner" on public.salon_photos
  for all using (
    exists (select 1 from public.salons s where s.id = salon_id and s.owner_id = auth.uid())
  );

create policy "services_select" on public.services
  for select using (
    exists (select 1 from public.salons s where s.id = salon_id
            and (s.listing_status = 'published' or s.owner_id = auth.uid()))
  );
create policy "services_write_owner" on public.services
  for all using (
    exists (select 1 from public.salons s where s.id = salon_id and s.owner_id = auth.uid())
  );

create policy "bookings_select_consumer" on public.bookings
  for select using (consumer_id = auth.uid());
create policy "bookings_select_stylist" on public.bookings
  for select using (
    exists (select 1 from public.salons s where s.id = salon_id and s.owner_id = auth.uid())
  );
create policy "bookings_insert_consumer" on public.bookings
  for insert with check (consumer_id = auth.uid());
create policy "bookings_update_stylist" on public.bookings
  for update using (
    exists (select 1 from public.salons s where s.id = salon_id and s.owner_id = auth.uid())
  );

create policy "payments_select_owner" on public.payments
  for select using (
    exists (select 1 from public.salons s where s.id = salon_id and s.owner_id = auth.uid())
  );

-- Storage: create bucket 'salon-photos' (public) via dashboard, or:
-- insert into storage.buckets (id, name, public) values ('salon-photos', 'salon-photos', true);
-- Enforce upload-path-by-owner in Storage policies (not covered here — separate from table RLS).
