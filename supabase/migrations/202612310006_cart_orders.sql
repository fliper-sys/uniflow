alter table public.products
  add column discount_percent integer not null default 0
  check (discount_percent between 0 and 90);

-- Each vendor sets where they deliver, the transport cost and how long it takes.
create table public.delivery_zones (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  fee_naira integer not null check (fee_naira between 0 and 1000000),
  eta_hours integer not null check (eta_hours between 1 and 720),
  unique (vendor_id, name)
);
alter table public.delivery_zones enable row level security;
create policy "view delivery areas of live shops" on public.delivery_zones
  for select to authenticated using (public.shop_is_live(vendor_id));
create policy "owners manage delivery areas" on public.delivery_zones
  for all to authenticated
  using (exists (select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = (select auth.uid()) and v.status = 'approved'))
  with check (exists (select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = (select auth.uid()) and v.status = 'approved'));

-- Names and prices are copied in, so later edits do not change past orders.
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  buyer_id uuid not null references auth.users(id) on delete cascade,
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  vendor_name text not null,
  vendor_whatsapp text,
  zone_name text not null,
  eta_hours integer not null,
  delivery_fee integer not null,
  items_total integer not null,
  address text not null,
  phone text not null,
  status text not null default 'placed' check (status in
    ('placed', 'accepted', 'on_the_way', 'delivered', 'cancelled', 'declined')),
  placed_at timestamptz not null default now(),
  accepted_at timestamptz,
  sent_at timestamptz,
  closed_at timestamptz
);
create index orders_buyer_idx on public.orders(buyer_id, placed_at desc);
create index orders_vendor_idx on public.orders(vendor_id, placed_at desc);

create table public.order_items (
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  name text not null,
  unit_price integer not null,
  quantity integer not null check (quantity between 1 and 50)
);
create index order_items_order_idx on public.order_items(order_id);

-- Read only for buyer and vendor. All changes go through the functions below.
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
create policy "buyer and vendor view orders" on public.orders
  for select to authenticated using (
    buyer_id = (select auth.uid())
    or exists (select 1 from public.vendors v
      where v.id = vendor_id and v.owner_id = (select auth.uid()))
  );
create policy "buyer and vendor view order items" on public.order_items
  for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id));

create or replace function public.place_order(
  zone uuid, items jsonb, delivery_address text, contact_phone text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  area public.delivery_zones;
  shop public.vendors;
  new_order uuid;
  subtotal integer;
  wanted integer;
begin
  if (select auth.uid()) is null
     or not (select a.has_access from public.my_access() a) then
    raise exception 'Membership needed';
  end if;
  select * into area from public.delivery_zones where id = zone;
  if not found or not public.shop_is_live(area.vendor_id) then
    raise exception 'This delivery area is not available';
  end if;
  select * into shop from public.vendors where id = area.vendor_id;
  if coalesce(trim(delivery_address), '') = '' or coalesce(trim(contact_phone), '') = '' then
    raise exception 'Address and phone are required';
  end if;
  wanted := jsonb_array_length(items);
  if wanted is null or wanted < 1 or wanted > 50 then
    raise exception 'The cart is empty or too large';
  end if;

  insert into public.orders (buyer_id, vendor_id, vendor_name, vendor_whatsapp,
    zone_name, eta_hours, delivery_fee, items_total, address, phone)
  values ((select auth.uid()), shop.id, shop.name, shop.whatsapp,
    area.name, area.eta_hours, area.fee_naira, 0, trim(delivery_address), trim(contact_phone))
  returning id into new_order;

  -- Prices come from the database, never from the app.
  insert into public.order_items (order_id, product_id, name, unit_price, quantity)
  select new_order, p.id, p.name,
    p.price_naira - (p.price_naira * p.discount_percent / 100), i.quantity
  from jsonb_to_recordset(items) as i(product_id uuid, quantity integer)
  join public.products p on p.id = i.product_id
  where p.vendor_id = shop.id and p.status = 'active';

  if (select count(*) from public.order_items where order_id = new_order) <> wanted then
    raise exception 'A product in your cart is no longer available';
  end if;
  select sum(unit_price * quantity) into subtotal
  from public.order_items where order_id = new_order;
  update public.orders set items_total = subtotal where id = new_order;
  return new_order;
end;
$$;

create or replace function public.set_order_status(target uuid, new_status text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.orders o set
    status = new_status,
    accepted_at = case when new_status = 'accepted' then now() else o.accepted_at end,
    sent_at = case when new_status = 'on_the_way' then now() else o.sent_at end,
    closed_at = case when new_status in ('delivered', 'cancelled', 'declined')
      then now() else o.closed_at end
  where o.id = target and (
    (o.buyer_id = (select auth.uid()) and o.status = 'placed' and new_status = 'cancelled')
    or (exists (select 1 from public.vendors v
          where v.id = o.vendor_id and v.owner_id = (select auth.uid()))
        and (o.status, new_status) in (('placed', 'accepted'), ('placed', 'declined'),
          ('accepted', 'on_the_way'), ('on_the_way', 'delivered')))
  );
  if not found then
    raise exception 'That change is not allowed';
  end if;
end;
$$;

revoke all on function public.place_order(uuid, jsonb, text, text),
  public.set_order_status(uuid, text) from public, anon;
grant execute on function public.place_order(uuid, jsonb, text, text),
  public.set_order_status(uuid, text) to authenticated;
