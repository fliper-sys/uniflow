-- One month of membership (NGN 260), student details before selling, and reports.

-- 1. Membership: a single month costs NGN 260; 6 and 12 stay at NGN 200 a month.
alter table public.payments
  drop constraint payments_months_check,
  drop constraint payments_check;
alter table public.payments
  add constraint payments_months_check check (months in (1, 6, 12)),
  add constraint payments_check check (
    amount_kobo = case when months = 1 then 26000 else months * 20000 end);

-- 2. Student details. Kept apart from vendors, which every subscriber can read.
create table public.vendor_applicants (
  vendor_id uuid primary key references public.vendors(id) on delete cascade,
  full_name text not null,
  student_number text not null,
  department text not null,
  level text not null,
  id_card_path text not null,
  submitted_at timestamptz not null default now()
);
alter table public.vendor_applicants enable row level security;
-- No insert or update policy: details arrive through apply_for_shop.
create policy "owner and admins view applicant details" on public.vendor_applicants
  for select to authenticated using (exists (
    select 1 from public.vendors v where v.id = vendor_id
      and (v.owner_id = (select auth.uid())
        or public.is_institution_admin(v.institution_id))));

-- ID cards are private: the student and their institution's admins only.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('student-ids', 'student-ids', false, 3145728,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy "students upload own id card" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'student-ids'
    and split_part(name, '/', 1) = (select auth.uid())::text);
create policy "owner and admins read id cards" on storage.objects
  for select to authenticated using (
    bucket_id = 'student-ids'
    and (split_part(name, '/', 1) = (select auth.uid())::text
      or exists (
        select 1 from public.vendor_applicants a
        join public.vendors v on v.id = a.vendor_id
        where a.id_card_path = objects.name
          and public.is_institution_admin(v.institution_id))));
create policy "students remove unused id cards" on storage.objects
  for delete to authenticated using (
    bucket_id = 'student-ids'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and not exists (select 1 from public.vendor_applicants a
      where a.id_card_path = objects.name));

-- Applications now go through this, so none arrives without student details.
drop policy "students apply for a shop" on public.vendors;

create or replace function public.apply_for_shop(
  institution uuid, shop_name text, shop_bio text, shop_whatsapp text,
  full_name text, student_number text, department text, level text,
  id_card text default null)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  shop public.vendors;
  card text := id_card;
begin
  if (select auth.uid()) is null then raise exception 'Sign in first'; end if;
  if coalesce(trim(shop_name), '') = '' or coalesce(trim(full_name), '') = ''
    or coalesce(trim(student_number), '') = '' or coalesce(trim(department), '') = ''
    or coalesce(trim(level), '') = '' then
    raise exception 'Fill in every student detail';
  end if;

  select * into shop from public.vendors v where v.owner_id = (select auth.uid()) for update;
  if shop.id is not null then
    if shop.status not in ('pending', 'rejected') then
      raise exception 'Your shop has already been reviewed';
    end if;
    -- Keep the card already sent when no new one is chosen.
    if card is null then
      select a.id_card_path into card from public.vendor_applicants a where a.vendor_id = shop.id;
    end if;
  end if;
  if card is null
    or split_part(card, '/', 1) <> (select auth.uid())::text
    or not exists (select 1 from storage.objects o
      where o.bucket_id = 'student-ids' and o.name = card) then
    raise exception 'Add a photo of your student ID card';
  end if;

  if shop.id is null then
    insert into public.vendors (institution_id, owner_id, name, bio, whatsapp)
    values (institution, (select auth.uid()), trim(shop_name),
      nullif(trim(shop_bio), ''), shop_whatsapp)
    returning * into shop;
  else
    update public.vendors v
    set name = trim(shop_name), bio = nullif(trim(shop_bio), ''),
        whatsapp = shop_whatsapp, status = 'pending'
    where v.id = shop.id;
  end if;

  insert into public.vendor_applicants as a
    (vendor_id, full_name, student_number, department, level, id_card_path)
  values (shop.id, trim(apply_for_shop.full_name), trim(apply_for_shop.student_number),
    trim(apply_for_shop.department), trim(apply_for_shop.level), card)
  on conflict (vendor_id) do update set
    full_name = excluded.full_name, student_number = excluded.student_number,
    department = excluded.department, level = excluded.level,
    id_card_path = excluded.id_card_path, submitted_at = now();
end;
$$;

-- A rejected shop is sent again through apply_for_shop, not by editing it.
create or replace function public.update_my_shop(shop_name text, shop_bio text, shop_whatsapp text)
returns void language sql security definer set search_path = ''
as $$
  update public.vendors
  set name = trim(shop_name), bio = nullif(trim(shop_bio), ''), whatsapp = shop_whatsapp
  where owner_id = (select auth.uid()) and trim(shop_name) <> '';
$$;

-- A student's shop cannot be approved until their details are in.
create or replace function public.require_applicant_details()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.status = 'approved' and old.status in ('pending', 'rejected')
    and new.owner_id is not null
    and not exists (select 1 from public.vendor_applicants a where a.vendor_id = new.id) then
    raise exception 'Student details are missing';
  end if;
  return new;
end;
$$;
create trigger vendors_require_details before update of status on public.vendors
  for each row execute function public.require_applicant_details();

-- 3. Reports between a buyer and a vendor, always about one order.
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  reporter_id uuid not null references auth.users(id) on delete cascade,
  about text not null check (about in ('vendor', 'buyer')),
  reason text not null check (char_length(reason) between 1 and 80),
  details text check (char_length(details) <= 500),
  status text not null default 'open' check (status in ('open', 'resolved', 'dismissed')),
  created_at timestamptz not null default now(),
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  unique (order_id, reporter_id)
);
alter table public.reports enable row level security;
-- The reported side cannot read reports. Admins read them through pending_reports.
create policy "reporters view own reports" on public.reports
  for select to authenticated using (reporter_id = (select auth.uid()));

create or replace function public.report_order(target uuid, reason text, details text default null)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  placed public.orders;
  side text;
begin
  select * into placed from public.orders o where o.id = target;
  if placed.id is not null and placed.buyer_id = (select auth.uid()) then
    side := 'vendor';
  elsif exists (select 1 from public.vendors v
      where v.id = placed.vendor_id and v.owner_id = (select auth.uid())) then
    side := 'buyer';
  else
    raise exception 'Not your order';
  end if;
  if exists (select 1 from public.reports r
      where r.order_id = target and r.reporter_id = (select auth.uid())) then
    raise exception 'Already reported';
  end if;
  insert into public.reports (order_id, reporter_id, about, reason, details)
  values (target, (select auth.uid()), side, trim(report_order.reason),
    nullif(left(trim(report_order.details), 500), ''));
end;
$$;

create or replace function public.pending_reports()
returns table (id uuid, created_at timestamptz, about text, reason text, details text,
  order_id uuid, vendor_name text, buyer_name text, buyer_phone text, reporter_name text)
language sql stable security definer set search_path = ''
as $$
  select r.id, r.created_at, r.about, r.reason, r.details, o.id, o.vendor_name,
    buyer.display_name, o.phone, reporter.display_name
  from public.reports r
  join public.orders o on o.id = r.order_id
  join public.vendors v on v.id = o.vendor_id
  left join public.profiles buyer on buyer.id = o.buyer_id
  left join public.profiles reporter on reporter.id = r.reporter_id
  where r.status = 'open' and public.is_institution_admin(v.institution_id)
  order by r.created_at;
$$;

create or replace function public.close_report(target uuid, outcome text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.reports r
  set status = outcome, reviewed_by = (select auth.uid()), reviewed_at = now()
  where r.id = target and r.status = 'open' and exists (
    select 1 from public.orders o join public.vendors v on v.id = o.vendor_id
    where o.id = r.order_id and public.is_institution_admin(v.institution_id));
  if not found then raise exception 'Report not found'; end if;
end;
$$;

revoke all on function
  public.apply_for_shop(uuid, text, text, text, text, text, text, text, text),
  public.report_order(uuid, text, text), public.pending_reports(),
  public.close_report(uuid, text) from public, anon;
grant execute on function
  public.apply_for_shop(uuid, text, text, text, text, text, text, text, text),
  public.report_order(uuid, text, text), public.pending_reports(),
  public.close_report(uuid, text) to authenticated;
