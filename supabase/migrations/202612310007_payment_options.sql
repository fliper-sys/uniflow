alter table public.vendors
  add column payment_mode text not null default 'on_delivery'
  check (payment_mode in ('on_delivery', 'before', 'both'));

-- Where to send money. Only the owner reads this table; a buyer sees the
-- details only on their own pay-before order.
create table public.vendor_pay_details (
  vendor_id uuid primary key references public.vendors(id) on delete cascade,
  details text not null check (length(trim(details)) between 1 and 300)
);
alter table public.vendor_pay_details enable row level security;
create policy "owners view own pay details" on public.vendor_pay_details
  for select to authenticated using (exists (select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = (select auth.uid())));

alter table public.orders
  add column payment_method text not null default 'on_delivery'
    check (payment_method in ('on_delivery', 'before')),
  add column pay_details text,
  add column buyer_paid_at timestamptz,
  add column payment_confirmed_at timestamptz;

create or replace function public.set_payment_options(mode text, pay_to text)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  shop uuid;
begin
  select id into shop from public.vendors
  where owner_id = (select auth.uid()) and status = 'approved';
  if shop is null then raise exception 'No approved shop'; end if;
  if mode <> 'on_delivery' and coalesce(trim(pay_to), '') = '' then
    raise exception 'Payment details are required';
  end if;
  update public.vendors set payment_mode = mode where id = shop;
  if coalesce(trim(pay_to), '') <> '' then
    insert into public.vendor_pay_details (vendor_id, details) values (shop, trim(pay_to))
    on conflict (vendor_id) do update set details = excluded.details;
  end if;
end;
$$;

drop function public.place_order(uuid, jsonb, text, text);
create function public.place_order(
  zone uuid, items jsonb, delivery_address text, contact_phone text,
  method text default 'on_delivery')
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  area public.delivery_zones;
  shop public.vendors;
  new_order uuid;
  subtotal integer;
  wanted integer;
  pay_to text;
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
  if method is null or method not in ('on_delivery', 'before')
     or (shop.payment_mode <> 'both' and shop.payment_mode <> method) then
    raise exception 'This vendor does not accept that payment option';
  end if;
  if method = 'before' then
    select d.details into pay_to from public.vendor_pay_details d where d.vendor_id = shop.id;
    if pay_to is null then raise exception 'Vendor has no payment details'; end if;
  end if;
  if coalesce(trim(delivery_address), '') = '' or coalesce(trim(contact_phone), '') = '' then
    raise exception 'Address and phone are required';
  end if;
  wanted := jsonb_array_length(items);
  if wanted is null or wanted < 1 or wanted > 50 then
    raise exception 'The cart is empty or too large';
  end if;

  insert into public.orders (buyer_id, vendor_id, vendor_name, vendor_whatsapp,
    zone_name, eta_hours, delivery_fee, items_total, address, phone,
    payment_method, pay_details)
  values ((select auth.uid()), shop.id, shop.name, shop.whatsapp,
    area.name, area.eta_hours, area.fee_naira, 0, trim(delivery_address), trim(contact_phone),
    method, pay_to)
  returning id into new_order;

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

-- The buyer says they have paid; only the vendor can confirm it arrived.
create or replace function public.mark_order_paid(target uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.orders set buyer_paid_at = now()
  where id = target and buyer_id = (select auth.uid())
    and payment_method = 'before' and status = 'placed' and buyer_paid_at is null;
  if not found then raise exception 'That change is not allowed'; end if;
end;
$$;

create or replace function public.confirm_order_payment(target uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.orders o set payment_confirmed_at = now()
  where o.id = target and o.payment_method = 'before' and o.status = 'placed'
    and o.payment_confirmed_at is null
    and exists (select 1 from public.vendors v
      where v.id = o.vendor_id and v.owner_id = (select auth.uid()));
  if not found then raise exception 'That change is not allowed'; end if;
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
    -- No self-service cancel once money is said to be sent.
    (o.buyer_id = (select auth.uid()) and o.status = 'placed' and new_status = 'cancelled'
      and o.buyer_paid_at is null and o.payment_confirmed_at is null)
    or (exists (select 1 from public.vendors v
          where v.id = o.vendor_id and v.owner_id = (select auth.uid()))
        and (o.status, new_status) in (('placed', 'accepted'), ('placed', 'declined'),
          ('accepted', 'on_the_way'), ('on_the_way', 'delivered'))
        and (new_status <> 'accepted' or o.payment_method = 'on_delivery'
          or o.payment_confirmed_at is not null))
  );
  if not found then
    raise exception 'That change is not allowed';
  end if;
end;
$$;

revoke all on function public.set_payment_options(text, text),
  public.place_order(uuid, jsonb, text, text, text),
  public.mark_order_paid(uuid), public.confirm_order_payment(uuid) from public, anon;
grant execute on function public.set_payment_options(text, text),
  public.place_order(uuid, jsonb, text, text, text),
  public.mark_order_paid(uuid), public.confirm_order_payment(uuid) to authenticated;
