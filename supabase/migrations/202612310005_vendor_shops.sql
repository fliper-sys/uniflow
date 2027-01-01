-- Students run shops: apply, get approved, 14 days free, then NGN 300 a month.
alter table public.vendors
  add column owner_id uuid unique references auth.users(id) on delete cascade,
  add column approved_at timestamptz;
update public.vendors set approved_at = now() where status = 'approved';

create or replace function public.stamp_vendor_approval()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if new.status = 'approved' and new.approved_at is null then
    new.approved_at := now();
  end if;
  return new;
end;
$$;
create trigger vendors_stamp_approval before insert or update on public.vendors
  for each row execute function public.stamp_vendor_approval();

create table public.vendor_payments (
  reference text primary key,
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  months integer not null check (months in (1, 6, 12)),
  amount_kobo integer not null check (amount_kobo = months * 30000),
  status text not null default 'pending' check (status in ('pending', 'paid')),
  period_end timestamptz,
  created_at timestamptz not null default now(),
  paid_at timestamptz
);
create index vendor_payments_vendor_idx on public.vendor_payments(vendor_id);
alter table public.vendor_payments enable row level security;

-- Shops added by an admin (no owner) are not charged.
create or replace function public.shop_is_live(target uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.vendors v
    where v.id = target and v.status = 'approved'
      and (v.owner_id is null or now() < greatest(
        v.approved_at + interval '14 days',
        (select max(p.period_end) from public.vendor_payments p
          where p.vendor_id = v.id and p.status = 'paid')))
  );
$$;

create or replace function public.live_shop_ids()
returns setof uuid language sql stable security definer set search_path = ''
as $$ select v.id from public.vendors v where public.shop_is_live(v.id); $$;

create or replace function public.my_shop_billing()
returns table (trial_ends_at timestamptz, paid_until timestamptz, live boolean)
language sql stable security definer set search_path = ''
as $$
  select v.approved_at + interval '14 days',
    (select max(p.period_end) from public.vendor_payments p
      where p.vendor_id = v.id and p.status = 'paid'),
    public.shop_is_live(v.id)
  from public.vendors v where v.owner_id = (select auth.uid());
$$;

create or replace function public.apply_shop_payment(payment_reference text, paid_kobo integer)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  payment public.vendor_payments;
  starts timestamptz;
begin
  select * into payment from public.vendor_payments where reference = payment_reference;
  if not found then return; end if;
  perform pg_advisory_xact_lock(hashtext(payment.vendor_id::text));
  select * into payment from public.vendor_payments where reference = payment_reference for update;
  if payment.status = 'paid' then return; end if;
  if paid_kobo is distinct from payment.amount_kobo then
    raise exception 'Amount does not match';
  end if;
  select greatest(
    now(),
    (select v.approved_at + interval '14 days' from public.vendors v where v.id = payment.vendor_id),
    (select max(p.period_end) from public.vendor_payments p
      where p.vendor_id = payment.vendor_id and p.status = 'paid')
  ) into starts;
  update public.vendor_payments
  set status = 'paid', paid_at = now(),
      period_end = starts + make_interval(months => payment.months)
  where reference = payment_reference;
end;
$$;

-- Owners edit details only through this, so they cannot approve themselves.
create or replace function public.update_my_shop(shop_name text, shop_bio text, shop_whatsapp text)
returns void language sql security definer set search_path = ''
as $$
  update public.vendors
  set name = trim(shop_name), bio = nullif(trim(shop_bio), ''), whatsapp = shop_whatsapp,
      status = case when status = 'rejected' then 'pending'::public.review_status else status end
  where owner_id = (select auth.uid()) and trim(shop_name) <> '';
$$;

revoke all on function public.apply_shop_payment(text, integer) from public, anon, authenticated;
grant execute on function public.apply_shop_payment(text, integer) to service_role;
revoke all on function public.my_shop_billing(), public.live_shop_ids(),
  public.update_my_shop(text, text, text) from public, anon;
grant execute on function public.my_shop_billing(), public.live_shop_ids(),
  public.update_my_shop(text, text, text) to authenticated;

drop policy "subscribers view approved vendors" on public.vendors;
create policy "subscribers view live vendors" on public.vendors
  for select to authenticated
  using (public.shop_is_live(id) and (select a.has_access from public.my_access() a));
create policy "owners view own shop" on public.vendors
  for select to authenticated using (owner_id = (select auth.uid()));
create policy "students apply for a shop" on public.vendors
  for insert to authenticated
  with check (owner_id = (select auth.uid()) and status = 'pending' and approved_at is null);

drop policy "subscribers view active products" on public.products;
create policy "subscribers view active products" on public.products
  for select to authenticated using (
    status = 'active'
    and (select a.has_access from public.my_access() a)
    and public.shop_is_live(vendor_id)
  );
create policy "owners manage own products" on public.products
  for all to authenticated
  using (exists (select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = (select auth.uid()) and v.status = 'approved'))
  with check (exists (select 1 from public.vendors v
    where v.id = vendor_id and v.owner_id = (select auth.uid()) and v.status = 'approved'));

-- Product photos are public to view; vendors upload only into their own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-photos', 'product-photos', true, 3145728,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy "vendors upload own product photos" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'product-photos'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (select 1 from public.vendors v
      where v.owner_id = (select auth.uid()) and v.status = 'approved')
  );
