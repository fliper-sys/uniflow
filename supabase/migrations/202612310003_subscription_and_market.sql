-- Subscriptions: 14 days free, then NGN 200 a month, prepaid for 6 or 12 months.
create table public.payments (
  reference text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  months integer not null check (months in (6, 12)),
  amount_kobo integer not null check (amount_kobo = months * 20000),
  status text not null default 'pending' check (status in ('pending', 'paid')),
  period_end timestamptz,
  created_at timestamptz not null default now(),
  paid_at timestamptz
);
create index payments_user_idx on public.payments(user_id);
alter table public.payments enable row level security;
-- No insert or update policy: only server functions write payments.
create policy "users view own payments" on public.payments
  for select to authenticated using (user_id = (select auth.uid()));

-- The trial runs from auth.users, which students cannot edit.
create or replace function public.my_access()
returns table (trial_ends_at timestamptz, paid_until timestamptz, has_access boolean)
language sql stable security definer
set search_path = ''
as $$
  with a as (
    select
      (select u.created_at + interval '14 days' from auth.users u
        where u.id = (select auth.uid())) as trial,
      (select max(p.period_end) from public.payments p
        where p.user_id = (select auth.uid()) and p.status = 'paid') as paid
  )
  select a.trial, a.paid,
    coalesce(now() < greatest(a.trial, a.paid), false)
    or exists (
      select 1 from public.institution_memberships m
      where m.user_id = (select auth.uid()) and m.status = 'approved'
        and m.role in ('institution_admin', 'platform_admin')
    )
  from a;
$$;

create or replace function public.apply_payment(payment_reference text, paid_kobo integer)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  payment public.payments;
  starts timestamptz;
begin
  select * into payment from public.payments where reference = payment_reference;
  if not found then return; end if;
  -- One payment at a time per user, so periods stack correctly.
  perform pg_advisory_xact_lock(hashtext(payment.user_id::text));
  select * into payment from public.payments where reference = payment_reference for update;
  if payment.status = 'paid' then return; end if;
  if paid_kobo is distinct from payment.amount_kobo then
    raise exception 'Amount does not match';
  end if;

  select greatest(
    now(),
    (select u.created_at + interval '14 days' from auth.users u where u.id = payment.user_id),
    (select max(p.period_end) from public.payments p
      where p.user_id = payment.user_id and p.status = 'paid')
  ) into starts;

  update public.payments
  set status = 'paid', paid_at = now(),
      period_end = starts + make_interval(months => payment.months)
  where reference = payment_reference;
end;
$$;

revoke all on function public.my_access() from public, anon;
grant execute on function public.my_access() to authenticated;
revoke all on function public.apply_payment(text, integer) from public, anon, authenticated;
grant execute on function public.apply_payment(text, integer) to service_role;

-- Marketplace
create table public.vendors (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  name text not null,
  bio text,
  whatsapp text check (whatsapp is null or whatsapp ~ '^[0-9]{8,15}$'),
  status public.review_status not null default 'pending',
  created_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  name text not null,
  description text,
  category text not null default 'Other',
  price_naira integer not null check (price_naira > 0),
  image_url text check (image_url is null or image_url like 'https://%'),
  status text not null default 'draft' check (status in ('draft', 'active', 'inactive')),
  created_at timestamptz not null default now()
);

create table public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

alter table public.vendors enable row level security;
alter table public.products enable row level security;
alter table public.favorites enable row level security;

create policy "subscribers view approved vendors" on public.vendors
  for select to authenticated
  using (status = 'approved' and (select a.has_access from public.my_access() a));
create policy "admins manage vendors" on public.vendors
  for all to authenticated
  using (public.is_institution_admin(institution_id))
  with check (public.is_institution_admin(institution_id));

create policy "subscribers view active products" on public.products
  for select to authenticated using (
    status = 'active'
    and (select a.has_access from public.my_access() a)
    and exists (select 1 from public.vendors v where v.id = vendor_id and v.status = 'approved')
  );
create policy "admins manage products" on public.products
  for all to authenticated
  using (exists (select 1 from public.vendors v where v.id = vendor_id and public.is_institution_admin(v.institution_id)))
  with check (exists (select 1 from public.vendors v where v.id = vendor_id and public.is_institution_admin(v.institution_id)));

create policy "users manage own favorites" on public.favorites
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
