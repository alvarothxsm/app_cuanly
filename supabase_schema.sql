-- Cuanly (Supabase) - initial schema
-- Paste this whole script into Supabase Dashboard > SQL Editor and run it.
-- Safe to re-run (uses IF NOT EXISTS / DROP POLICY IF EXISTS where appropriate).

begin;

-- 1) Extensions (for gen_random_uuid)
create extension if not exists pgcrypto;

-- 2) Helper: auto-update updated_at
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 3) Products table (matches lib/services/product_service.dart)
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  variant text not null default '',
  category text not null default '',
  purchase_price integer not null default 0 check (purchase_price >= 0), -- modal/HPP per unit
  image_url text,
  price integer not null default 0 check (price >= 0), -- harga jual
  stock integer not null default 0 check (stock >= 0),
  status text not null default 'available' check (status in ('available', 'dp', 'sold')),
  dp_paid integer not null default 0 check (dp_paid >= 0),
  dp_remaining integer not null default 0 check (dp_remaining >= 0),
  customer_name text not null default '',
  customer_phone text not null default '',
  dp_due_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Keep older installs in sync with the "Tambah Produk" fields.
alter table public.products
  add column if not exists category text not null default '',
  add column if not exists purchase_price integer not null default 0,
  add column if not exists image_url text,
  add column if not exists customer_name text not null default '',
  add column if not exists customer_phone text not null default '',
  add column if not exists dp_due_date date;

create index if not exists products_user_id_created_at_idx
  on public.products (user_id, created_at desc);

drop trigger if exists set_products_updated_at on public.products;
create trigger set_products_updated_at
before update on public.products
for each row execute function public.set_updated_at();

alter table public.products enable row level security;

drop policy if exists "products_select_own" on public.products;
create policy "products_select_own"
on public.products for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "products_insert_own" on public.products;
create policy "products_insert_own"
on public.products for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "products_update_own" on public.products;
create policy "products_update_own"
on public.products for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "products_delete_own" on public.products;
create policy "products_delete_own"
on public.products for delete
to authenticated
using (auth.uid() = user_id);

-- 4) Transactions table (matches lib/services/report_service.dart)
-- `month` uses the app's display format (e.g. 'Nov 2026') so it matches the UI filter.
create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  month text not null, -- e.g. 'Nov 2026' (matches app filter)
  revenue integer not null default 0 check (revenue >= 0), -- Penjualan
  cogs integer not null default 0 check (cogs >= 0), -- HPP / modal barang
  expense integer not null default 0 check (expense >= 0), -- pengeluaran operasional
  dp_received integer not null default 0 check (dp_received >= 0),
  dp_outstanding integer not null default 0 check (dp_outstanding >= 0),
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists transactions_user_id_month_idx
  on public.transactions (user_id, month);

drop trigger if exists set_transactions_updated_at on public.transactions;
create trigger set_transactions_updated_at
before update on public.transactions
for each row execute function public.set_updated_at();

alter table public.transactions enable row level security;

drop policy if exists "transactions_select_own" on public.transactions;
create policy "transactions_select_own"
on public.transactions for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "transactions_insert_own" on public.transactions;
create policy "transactions_insert_own"
on public.transactions for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "transactions_update_own" on public.transactions;
create policy "transactions_update_own"
on public.transactions for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "transactions_delete_own" on public.transactions;
create policy "transactions_delete_own"
on public.transactions for delete
to authenticated
using (auth.uid() = user_id);

commit;

-- OPTIONAL: product and profile photo storage (used by
-- ImageStorageService.uploadImage for both product photos and the profile
-- photo in user metadata). Create the bucket in Storage > New bucket named
-- "product-images" and mark it public, or override the name with
-- --dart-define=SUPABASE_PRODUCT_BUCKET=your-bucket. Without a bucket the app
-- still saves products and names, just without a photo.
--
-- To let users change only their own files, add these Storage policies:
--
-- insert into storage.buckets (id, name, public)
-- values ('product-images', 'product-images', true)
-- on conflict (id) do update set public = true;
--
-- create policy "product_images_select_own" on storage.objects
-- for select to authenticated
-- using (bucket_id = 'product-images'
--   and (storage.foldername(name))[1] = auth.uid()::text);
--
-- create policy "product_images_insert_own" on storage.objects
-- for insert to authenticated
-- with check (bucket_id = 'product-images'
--   and (storage.foldername(name))[1] = auth.uid()::text);
--
-- create policy "product_images_update_own" on storage.objects
-- for update to authenticated
-- using (bucket_id = 'product-images'
--   and (storage.foldername(name))[1] = auth.uid()::text)
-- with check (bucket_id = 'product-images'
--   and (storage.foldername(name))[1] = auth.uid()::text);
--
-- create policy "product_images_delete_own" on storage.objects
-- for delete to authenticated
-- using (bucket_id = 'product-images'
--   and (storage.foldername(name))[1] = auth.uid()::text);

-- OPTIONAL: sample data
-- SQL Editor runs without an auth session, so auth.uid() is NULL there.
-- Replace YOUR_USER_UUID with a real user id from Dashboard > Authentication > Users,
-- then uncomment and run. (Within the app, inserts can omit user_id because it defaults to auth.uid().)
--
-- insert into public.transactions (user_id, month, revenue, cogs, expense, dp_received, dp_outstanding, note)
-- values ('YOUR_USER_UUID', 'Nov 2026', 9700000, 5250000, 200000, 240000, 240000, 'Contoh data');
--
-- insert into public.products (user_id, name, variant, price, stock, status, dp_paid, dp_remaining)
-- values
--   ('YOUR_USER_UUID', 'james bogies', 'Hitam · L', 720000, 3, 'available', 0, 0),
--   ('YOUR_USER_UUID', 'stone island parka', 'Putih · 42', 900000, 1, 'sold', 0, 0),
--   ('YOUR_USER_UUID', 'prung jacket', 'Navy · M', 480000, 1, 'dp', 200000, 280000);
