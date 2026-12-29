-- LocalStore initial schema. Run in Supabase SQL Editor as project owner.
create extension if not exists pgcrypto;

create type public.app_role as enum ('customer','seller','admin','support','finance','moderator');
create type public.listing_status as enum ('active','suspended','removed');
create type public.order_status as enum ('pending_payment','paid','processing','shipped','delivered','cancelled','refunded');
create type public.payment_status as enum ('pending','succeeded','failed','refunded');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text,
  phone text,
  role public.app_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.stores (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references public.profiles(id) on delete cascade,
  store_name text not null check (char_length(store_name) between 2 and 80),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  description text,
  city text,
  province text,
  status text not null default 'active' check (status in ('active','suspended','closed')),
  created_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 160),
  description text,
  category text,
  price numeric(12,2) not null check (price > 0),
  stock integer not null default 0 check (stock >= 0),
  image_url text,
  status public.listing_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  recipient_name text not null,
  phone text not null,
  address_line text not null,
  barangay text,
  city text not null,
  province text not null,
  postal_code text,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id),
  status public.order_status not null default 'pending_payment',
  subtotal numeric(12,2) not null check (subtotal >= 0),
  shipping_total numeric(12,2) not null default 0 check (shipping_total >= 0),
  commission_rate numeric(5,4) not null default 0.0500 check (commission_rate between 0 and 1),
  commission_total numeric(12,2) not null default 0 check (commission_total >= 0),
  grand_total numeric(12,2) not null check (grand_total >= 0),
  created_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  store_id uuid not null references public.stores(id),
  product_name_snapshot text not null,
  unit_price numeric(12,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  line_total numeric(12,2) not null check (line_total >= 0),
  seller_commission numeric(12,2) not null default 0 check (seller_commission >= 0)
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  provider text not null,
  provider_reference text unique,
  amount numeric(12,2) not null check (amount >= 0),
  status public.payment_status not null default 'pending',
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.shipments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  store_id uuid not null references public.stores(id),
  courier text,
  tracking_number text,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id),
  product_id uuid not null references public.products(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  body text,
  created_at timestamptz not null default now(),
  unique(customer_id, product_id)
);

create table public.product_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id),
  product_id uuid not null references public.products(id) on delete cascade,
  reason text not null,
  status text not null default 'open' check (status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now()
);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id),
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table public.marketplace_settings (
  key text primary key,
  value jsonb not null,
  updated_at timestamptz not null default now()
);
insert into public.marketplace_settings(key,value)
values ('commission_rate','0.05'::jsonb)
on conflict (key) do nothing;

-- New signups are always customers. Never accept a role from signup metadata.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id,email,full_name,role)
  values(new.id,new.email,coalesce(new.raw_user_meta_data->>'full_name',''),'customer')
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin'); $$;

create or replace function public.is_store_owner(target_store uuid)
returns boolean language sql stable security definer set search_path = ''
as $$ select exists(select 1 from public.stores where id = target_store and owner_id = auth.uid()); $$;

-- Automatically grant seller role after store creation, without allowing users to self-assign admin.
create or replace function public.set_seller_role()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.profiles set role='seller', updated_at=now() where id=new.owner_id and role='customer';
  return new;
end;
$$;
create trigger store_created_role after insert on public.stores
for each row execute procedure public.set_seller_role();

alter table public.profiles enable row level security;
alter table public.stores enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payments enable row level security;
alter table public.shipments enable row level security;
alter table public.reviews enable row level security;
alter table public.product_reports enable row level security;
alter table public.audit_logs enable row level security;
alter table public.marketplace_settings enable row level security;

create policy "profiles read own or admin" on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy "profiles update own safe fields" on public.profiles for update to authenticated using (id=auth.uid()) with check (id=auth.uid() and role = (select p.role from public.profiles p where p.id=auth.uid()));

create policy "stores public active read" on public.stores for select using (status='active' or owner_id=auth.uid() or public.is_admin());
create policy "users create own store" on public.stores for insert to authenticated with check (owner_id=auth.uid());
create policy "owners update own store" on public.stores for update to authenticated using (owner_id=auth.uid() or public.is_admin()) with check (owner_id=auth.uid() or public.is_admin());

create policy "categories public read" on public.categories for select using (true);
create policy "products public active read" on public.products for select using (status='active' or public.is_admin() or exists(select 1 from public.stores s where s.id=store_id and s.owner_id=auth.uid()));
create policy "seller creates product in own store" on public.products for insert to authenticated with check (public.is_store_owner(store_id));
create policy "seller updates own products" on public.products for update to authenticated using (public.is_store_owner(store_id) or public.is_admin()) with check (public.is_store_owner(store_id) or public.is_admin());
create policy "seller deletes own products" on public.products for delete to authenticated using (public.is_store_owner(store_id) or public.is_admin());

create policy "addresses owner only" on public.addresses for all to authenticated using (user_id=auth.uid() or public.is_admin()) with check (user_id=auth.uid() or public.is_admin());

create policy "orders customer or admin read" on public.orders for select to authenticated using (customer_id=auth.uid() or public.is_admin());
create policy "customers create own order" on public.orders for insert to authenticated with check (customer_id=auth.uid());
create policy "orders admin update" on public.orders for update to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "order items customer seller admin read" on public.order_items for select to authenticated using (
  public.is_admin() or exists(select 1 from public.orders o where o.id=order_id and o.customer_id=auth.uid()) or public.is_store_owner(store_id)
);
create policy "order items customer insert" on public.order_items for insert to authenticated with check (exists(select 1 from public.orders o where o.id=order_id and o.customer_id=auth.uid()));

create policy "payments customer or admin read" on public.payments for select to authenticated using (public.is_admin() or exists(select 1 from public.orders o where o.id=order_id and o.customer_id=auth.uid()));
create policy "payments admin manage" on public.payments for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "shipments customer seller admin read" on public.shipments for select to authenticated using (public.is_admin() or public.is_store_owner(store_id) or exists(select 1 from public.orders o where o.id=order_id and o.customer_id=auth.uid()));
create policy "shipments admin manage" on public.shipments for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "reviews public read" on public.reviews for select using (true);
create policy "customer creates review" on public.reviews for insert to authenticated with check (customer_id=auth.uid());
create policy "customer edits own review" on public.reviews for update to authenticated using (customer_id=auth.uid()) with check (customer_id=auth.uid());

create policy "users create product reports" on public.product_reports for insert to authenticated with check (reporter_id=auth.uid());
create policy "reporter or moderator read reports" on public.product_reports for select to authenticated using (reporter_id=auth.uid() or public.is_admin() or exists(select 1 from public.profiles where id=auth.uid() and role='moderator'));
create policy "admin manages reports" on public.product_reports for update to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "audit logs admin read" on public.audit_logs for select to authenticated using (public.is_admin());
create policy "settings public read" on public.marketplace_settings for select using (true);
create policy "settings admin manage" on public.marketplace_settings for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Seed starter categories.
insert into public.categories(name,slug) values
 ('Electronics','electronics'),('Fashion','fashion'),('Home','home'),('Sports','sports'),('Beauty','beauty')
on conflict (slug) do nothing;

-- IMPORTANT:
-- Do not expose service_role keys in browser code.
-- Promote the first administrator manually from Supabase SQL Editor after creating that account:
-- update public.profiles set role='admin' where email='YOUR_ADMIN_EMAIL';
