-- UniCareer jobs, bookable services, student deliverers and "needs attention" counts.

create or replace function public.is_any_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.institution_memberships m
    where m.user_id = (select auth.uid()) and m.status = 'approved'
      and m.role in ('institution_admin', 'platform_admin'));
$$;

-- 1. Jobs. Anyone signed in may post; an admin approves before students see it.
create table public.jobs (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  poster_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 3 and 80),
  organisation text not null check (char_length(trim(organisation)) between 2 and 80),
  kind text not null check (kind in ('Part-time', 'Internship', 'Full-time', 'Gig', 'Volunteer')),
  location text not null check (char_length(trim(location)) between 2 and 80),
  pay text check (char_length(pay) <= 60),
  description text not null check (char_length(trim(description)) between 20 and 2000),
  requirements text check (char_length(requirements) <= 1000),
  deadline date not null,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'closed')),
  created_at timestamptz not null default now()
);
create index jobs_open_idx on public.jobs(status, deadline);

create table public.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs(id) on delete cascade,
  applicant_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) between 3 and 80),
  phone text not null check (phone ~ '^[0-9]{10,15}$'),
  email text not null check (char_length(email) between 5 and 120),
  course text not null check (char_length(trim(course)) between 2 and 80),
  level text not null check (char_length(trim(level)) between 1 and 20),
  about text not null check (char_length(trim(about)) between 20 and 1000),
  experience text check (char_length(experience) <= 1000),
  link text check (char_length(link) <= 200),
  status text not null default 'submitted'
    check (status in ('submitted', 'shortlisted', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (job_id, applicant_id)
);

alter table public.jobs enable row level security;
alter table public.job_applications enable row level security;

create policy "people see open jobs and their own" on public.jobs
  for select to authenticated using (
    (status = 'approved' and deadline >= current_date)
    or poster_id = (select auth.uid())
    or public.is_institution_admin(institution_id)
    or exists (select 1 from public.job_applications a
      where a.job_id = id and a.applicant_id = (select auth.uid())));
create policy "people post jobs for review" on public.jobs
  for insert to authenticated
  with check (poster_id = (select auth.uid()) and status = 'pending');
create policy "posters remove own jobs" on public.jobs
  for delete to authenticated using (poster_id = (select auth.uid()));
create policy "admins review jobs" on public.jobs
  for update to authenticated using (public.is_institution_admin(institution_id))
  with check (public.is_institution_admin(institution_id));

create or replace function public.close_job(target uuid)
returns void language sql security definer set search_path = ''
as $$
  update public.jobs set status = 'closed'
  where id = target and poster_id = (select auth.uid());
$$;

-- Definer, so this policy and the one on jobs do not call each other forever.
create or replace function public.job_is_mine(target uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.jobs j
    where j.id = target and j.poster_id = (select auth.uid()));
$$;
create or replace function public.job_takes_applications(target uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.jobs j
    where j.id = target and j.status = 'approved' and j.deadline >= current_date
      and j.poster_id <> (select auth.uid()));
$$;

create policy "applicant and poster view applications" on public.job_applications
  for select to authenticated using (
    applicant_id = (select auth.uid()) or public.job_is_mine(job_id));
create policy "students apply to open jobs" on public.job_applications
  for insert to authenticated with check (
    applicant_id = (select auth.uid()) and status = 'submitted'
    and public.job_takes_applications(job_id));
create policy "applicants withdraw" on public.job_applications
  for delete to authenticated using (applicant_id = (select auth.uid()));

create or replace function public.answer_application(target uuid, answer text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.job_applications a set status = answer, updated_at = now()
  where a.id = target and public.job_is_mine(a.job_id)
    and answer in ('shortlisted', 'accepted', 'declined');
  if not found then raise exception 'That change is not allowed'; end if;
end;
$$;

-- 2. Bookable services are products a customer books a time for.
alter table public.products
  add column is_service boolean not null default false,
  add column duration_minutes integer check (duration_minutes between 15 and 480);
alter table public.vendors
  add column work_days integer[] not null default '{1,2,3,4,5,6}',
  add column opens_at integer not null default 540 check (opens_at between 0 and 1439),
  add column closes_at integer not null default 1080 check (closes_at between 1 and 1440),
  add column pickup_spot text check (char_length(pickup_spot) <= 120);

create or replace function public.set_shop_hours(days integer[], opens integer, closes integer)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if days is null or cardinality(days) = 0 or not days <@ array[1,2,3,4,5,6,7]
    or opens >= closes then
    raise exception 'Check the opening hours';
  end if;
  update public.vendors set work_days = days, opens_at = opens, closes_at = closes
  where owner_id = (select auth.uid());
end;
$$;

create or replace function public.set_pickup_spot(spot text)
returns void language sql security definer set search_path = ''
as $$
  update public.vendors set pickup_spot = nullif(left(trim(spot), 120), '')
  where owner_id = (select auth.uid());
$$;

-- Services are booked, not added to a cart.
create or replace function public.refuse_ordered_services()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.products p where p.id = new.product_id and p.is_service) then
    raise exception 'Book this service instead of ordering it';
  end if;
  return new;
end;
$$;
create trigger order_items_no_services before insert on public.order_items
  for each row execute function public.refuse_ordered_services();

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.products(id) on delete set null,
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  customer_id uuid not null references auth.users(id) on delete cascade,
  service_name text not null,
  vendor_name text not null,
  price integer not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  phone text not null,
  note text check (char_length(note) <= 300),
  status text not null default 'requested'
    check (status in ('requested', 'confirmed', 'declined', 'cancelled', 'completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index bookings_vendor_idx on public.bookings(vendor_id, starts_at);
create index bookings_customer_idx on public.bookings(customer_id, starts_at);
alter table public.bookings enable row level security;
create policy "customer and provider view bookings" on public.bookings
  for select to authenticated using (
    customer_id = (select auth.uid())
    or exists (select 1 from public.vendors v
      where v.id = vendor_id and v.owner_id = (select auth.uid())));

-- Taken times, without saying who took them.
create or replace function public.busy_times(shop uuid, day date)
returns table (starts_at timestamptz, ends_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select b.starts_at, b.ends_at from public.bookings b
  where b.vendor_id = shop and b.status in ('requested', 'confirmed')
    and (b.starts_at at time zone 'Africa/Lagos')::date = day;
$$;

create or replace function public.book_service(
  service uuid, start_time timestamptz, contact_phone text, note text default null)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  item public.products;
  shop public.vendors;
  finish timestamptz;
  local_start timestamp;
  from_minute integer;
  new_booking uuid;
begin
  if not exists (select 1 from public.my_access() a where a.has_access) then
    raise exception 'Your access has ended';
  end if;
  select * into item from public.products p
    where p.id = service and p.is_service and p.status = 'active';
  if item.id is null or not public.shop_is_live(item.vendor_id) then
    raise exception 'This service is not available';
  end if;
  -- One booking at a time for a provider, so two people cannot take one slot.
  select * into shop from public.vendors v where v.id = item.vendor_id for update;
  if shop.owner_id = (select auth.uid()) then
    raise exception 'You cannot book your own service';
  end if;
  finish := start_time + make_interval(mins => coalesce(item.duration_minutes, 60));
  local_start := start_time at time zone 'Africa/Lagos';
  from_minute := extract(hour from local_start)::integer * 60
    + extract(minute from local_start)::integer;
  if start_time <= now() or start_time > now() + interval '60 days'
    or not extract(isodow from local_start)::integer = any(shop.work_days)
    or from_minute < shop.opens_at
    or from_minute + coalesce(item.duration_minutes, 60) > shop.closes_at then
    raise exception 'Choose a time within opening hours';
  end if;
  if exists (select 1 from public.bookings b
      where b.vendor_id = shop.id and b.status in ('requested', 'confirmed')
        and b.starts_at < finish and b.ends_at > start_time) then
    raise exception 'That time has just been taken';
  end if;
  insert into public.bookings (product_id, vendor_id, customer_id, service_name,
    vendor_name, price, starts_at, ends_at, phone, note)
  values (item.id, shop.id, (select auth.uid()), item.name, shop.name,
    item.price_naira - (item.price_naira * item.discount_percent / 100),
    start_time, finish, trim(contact_phone), nullif(left(trim(note), 300), ''))
  returning id into new_booking;
  return new_booking;
end;
$$;

create or replace function public.set_booking_status(target uuid, new_status text)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  booking public.bookings;
  provider boolean;
  customer boolean;
begin
  select * into booking from public.bookings b where b.id = target for update;
  provider := exists (select 1 from public.vendors v
    where v.id = booking.vendor_id and v.owner_id = (select auth.uid()));
  customer := booking.customer_id = (select auth.uid());
  if not coalesce(
    (provider and booking.status = 'requested' and new_status in ('confirmed', 'declined'))
    or (provider and booking.status = 'confirmed' and new_status in ('completed', 'cancelled'))
    or (customer and booking.status in ('requested', 'confirmed') and new_status = 'cancelled'),
    false) then
    raise exception 'That change is not allowed';
  end if;
  update public.bookings set status = new_status, updated_at = now() where id = target;
end;
$$;

-- 3. Students who carry orders from a vendor to a buyer for a fee.
create table public.deliverers (
  user_id uuid primary key references auth.users(id) on delete cascade,
  institution_id uuid not null references public.institutions(id) on delete cascade,
  full_name text not null,
  phone text not null check (phone ~ '^[0-9]{10,15}$'),
  student_number text not null,
  department text not null,
  level text not null,
  id_card_path text not null,
  fee integer not null check (fee between 0 and 20000),
  areas text not null check (char_length(areas) between 2 and 200),
  available boolean not null default true,
  status public.review_status not null default 'pending',
  created_at timestamptz not null default now()
);
alter table public.deliverers enable row level security;
create policy "deliverer and admins view registration" on public.deliverers
  for select to authenticated using (
    user_id = (select auth.uid()) or public.is_institution_admin(institution_id));
create policy "admins review deliverers" on public.deliverers
  for update to authenticated using (public.is_institution_admin(institution_id))
  with check (public.is_institution_admin(institution_id));

create policy "admins read deliverer id cards" on storage.objects
  for select to authenticated using (
    bucket_id = 'student-ids'
    and exists (select 1 from public.deliverers d
      where d.id_card_path = objects.name
        and public.is_institution_admin(d.institution_id)));
create policy "keep deliverer id cards" on storage.objects
  as restrictive for delete to authenticated using (
    bucket_id <> 'student-ids'
    or not exists (select 1 from public.deliverers d where d.id_card_path = objects.name));

create or replace function public.apply_as_deliverer(
  institution uuid, full_name text, phone text, student_number text,
  department text, level text, fee integer, areas text, id_card text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if coalesce(trim(full_name), '') = '' or coalesce(trim(student_number), '') = ''
    or coalesce(trim(department), '') = '' or coalesce(trim(level), '') = '' then
    raise exception 'Fill in every student detail';
  end if;
  if id_card is null or split_part(id_card, '/', 1) <> (select auth.uid())::text
    or not exists (select 1 from storage.objects o
      where o.bucket_id = 'student-ids' and o.name = id_card) then
    raise exception 'Add a photo of your student ID card';
  end if;
  insert into public.deliverers as d (user_id, institution_id, full_name, phone,
    student_number, department, level, id_card_path, fee, areas)
  values ((select auth.uid()), institution, trim(apply_as_deliverer.full_name),
    apply_as_deliverer.phone, trim(apply_as_deliverer.student_number),
    trim(apply_as_deliverer.department), trim(apply_as_deliverer.level), id_card,
    apply_as_deliverer.fee, trim(apply_as_deliverer.areas))
  on conflict (user_id) do update set
    full_name = excluded.full_name, phone = excluded.phone,
    student_number = excluded.student_number, department = excluded.department,
    level = excluded.level, id_card_path = excluded.id_card_path,
    fee = excluded.fee, areas = excluded.areas, status = 'pending'
  where d.status in ('pending', 'rejected');
  if not found then raise exception 'You are already registered'; end if;
end;
$$;

create or replace function public.update_delivery_profile(
  new_fee integer, new_areas text, is_available boolean)
returns void language sql security definer set search_path = ''
as $$
  update public.deliverers set fee = new_fee, areas = trim(new_areas), available = is_available
  where user_id = (select auth.uid());
$$;

create table public.deliveries (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  deliverer_id uuid not null references public.deliverers(user_id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete cascade,
  fee integer not null,
  pickup text not null,
  status text not null default 'requested' check (status in
    ('requested', 'accepted', 'collected', 'delivered', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index deliveries_one_active_idx on public.deliveries(order_id)
  where status in ('requested', 'accepted', 'collected', 'delivered');
-- No policies: everything is read and written through the functions below, so
-- a deliverer never sees prices or payment details.
alter table public.deliveries enable row level security;

-- 'buyer', 'vendor' or null for the signed-in user.
create or replace function public.order_side(target uuid)
returns text language sql stable security definer set search_path = ''
as $$
  select case
    when o.buyer_id = (select auth.uid()) then 'buyer'
    when v.owner_id = (select auth.uid()) then 'vendor'
  end
  from public.orders o join public.vendors v on v.id = o.vendor_id
  where o.id = target;
$$;

create or replace function public.available_deliverers(target uuid)
returns table (user_id uuid, full_name text, fee integer, areas text, pickup text)
language sql stable security definer set search_path = ''
as $$
  select d.user_id, d.full_name, d.fee, d.areas, v.pickup_spot
  from public.orders o
  join public.vendors v on v.id = o.vendor_id
  join public.deliverers d on d.institution_id = v.institution_id
  where o.id = target and public.order_side(target) is not null
    and d.status = 'approved' and d.available
    and d.user_id <> o.buyer_id and d.user_id is distinct from v.owner_id
  order by d.fee, d.full_name;
$$;

create or replace function public.request_delivery(target uuid, deliverer uuid, pickup text default null)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  chosen record;
  spot text;
begin
  if public.order_side(target) is null then raise exception 'Not your order'; end if;
  if not exists (select 1 from public.orders o where o.id = target and o.status = 'accepted') then
    raise exception 'The vendor must accept the order first';
  end if;
  select * into chosen from public.available_deliverers(target) a where a.user_id = deliverer;
  if chosen.user_id is null then raise exception 'That deliverer is not available'; end if;
  spot := coalesce(nullif(left(trim(pickup), 120), ''), chosen.pickup);
  if spot is null then raise exception 'Say where to collect it'; end if;
  insert into public.deliveries (order_id, deliverer_id, requested_by, fee, pickup)
  values (target, deliverer, (select auth.uid()), chosen.fee, spot);
end;
$$;

create or replace function public.set_delivery_status(target uuid, new_status text)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  job public.deliveries;
  carrier boolean;
  asker boolean;
begin
  select * into job from public.deliveries d where d.id = target for update;
  carrier := job.deliverer_id = (select auth.uid());
  asker := job.requested_by = (select auth.uid());
  if not coalesce(
    (carrier and job.status = 'requested' and new_status in ('accepted', 'declined'))
    or (carrier and job.status = 'accepted' and new_status = 'collected')
    or (carrier and job.status = 'collected' and new_status = 'delivered')
    or (asker and job.status in ('requested', 'accepted') and new_status = 'cancelled'),
    false) then
    raise exception 'That change is not allowed';
  end if;
  update public.deliveries set status = new_status, updated_at = now() where id = target;
  -- The buyer and vendor see the order move without doing anything.
  if new_status = 'collected' then
    update public.orders set status = 'on_the_way', sent_at = now()
    where id = job.order_id and status = 'accepted';
  elsif new_status = 'delivered' then
    update public.orders set status = 'delivered', closed_at = now()
    where id = job.order_id and status = 'on_the_way';
  end if;
end;
$$;

create or replace function public.stop_delivery_with_order()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.status in ('cancelled', 'declined') then
    update public.deliveries set status = 'cancelled', updated_at = now()
    where order_id = new.id and status in ('requested', 'accepted');
  end if;
  return new;
end;
$$;
create trigger orders_stop_delivery after update of status on public.orders
  for each row execute function public.stop_delivery_with_order();

-- What a deliverer sees: the goods, the vendor and the two places. Phone
-- numbers only once they have taken the job, and only while it is live.
create or replace function public.my_deliveries()
returns table (id uuid, status text, fee integer, pickup text, dropoff text,
  vendor_name text, items text, vendor_phone text, buyer_phone text, created_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select d.id, d.status, d.fee, d.pickup, o.address || ' · ' || o.zone_name, o.vendor_name,
    (select string_agg(i.quantity || ' × ' || i.name, ', ')
      from public.order_items i where i.order_id = o.id),
    case when d.status in ('accepted', 'collected') then o.vendor_whatsapp end,
    case when d.status in ('accepted', 'collected') then o.phone end,
    d.created_at
  from public.deliveries d join public.orders o on o.id = d.order_id
  where d.deliverer_id = (select auth.uid())
  order by d.created_at desc limit 50;
$$;

-- The latest delivery of each order the signed-in user bought or sold.
create or replace function public.order_deliveries()
returns table (id uuid, order_id uuid, status text, fee integer,
  deliverer_name text, deliverer_phone text, mine boolean)
language sql stable security definer set search_path = ''
as $$
  select distinct on (d.order_id) d.id, d.order_id, d.status, d.fee, r.full_name,
    case when d.status in ('accepted', 'collected') then r.phone end,
    d.requested_by = (select auth.uid())
  from public.deliveries d
  join public.deliverers r on r.user_id = d.deliverer_id
  join public.orders o on o.id = d.order_id
  join public.vendors v on v.id = o.vendor_id
  where o.buyer_id = (select auth.uid()) or v.owner_id = (select auth.uid())
  order by d.order_id, d.created_at desc;
$$;

-- 4. What needs the signed-in user, for the badges.
create or replace function public.my_attention(orders_seen timestamptz, career_seen timestamptz)
returns table (shop integer, purchases integer, deliveries integer, career integer)
language sql stable security definer set search_path = ''
as $$
  select
    -- Waiting on me as a vendor or provider.
    (select count(*) from public.orders o join public.vendors v on v.id = o.vendor_id
      where v.owner_id = (select auth.uid())
        and (o.status = 'placed'
          or (o.buyer_paid_at is not null and o.payment_confirmed_at is null
            and o.status not in ('cancelled', 'declined'))))::integer
    + (select count(*) from public.bookings b join public.vendors v on v.id = b.vendor_id
      where v.owner_id = (select auth.uid()) and b.status = 'requested'
        and b.starts_at > now())::integer,
    -- News about what I bought or booked, since I last looked.
    (select count(*) from public.orders o
      where o.buyer_id = (select auth.uid())
        and greatest(o.accepted_at, o.sent_at, o.closed_at, o.payment_confirmed_at) > orders_seen)::integer
    + (select count(*) from public.bookings b
      where b.customer_id = (select auth.uid()) and b.status <> 'requested'
        and b.updated_at > orders_seen)::integer,
    (select count(*) from public.deliveries d
      where d.deliverer_id = (select auth.uid()) and d.status = 'requested')::integer,
    (select count(*) from public.job_applications a join public.jobs j on j.id = a.job_id
      where j.poster_id = (select auth.uid()) and a.status = 'submitted')::integer
    + (select count(*) from public.job_applications a
      where a.applicant_id = (select auth.uid()) and a.status <> 'submitted'
        and a.updated_at > career_seen)::integer;
$$;

do $$
declare
  signature text;
begin
  foreach signature in array array[
    'public.is_any_admin()', 'public.close_job(uuid)', 'public.job_is_mine(uuid)',
    'public.job_takes_applications(uuid)', 'public.answer_application(uuid, text)',
    'public.set_shop_hours(integer[], integer, integer)', 'public.set_pickup_spot(text)',
    'public.busy_times(uuid, date)', 'public.book_service(uuid, timestamptz, text, text)',
    'public.set_booking_status(uuid, text)',
    'public.apply_as_deliverer(uuid, text, text, text, text, text, integer, text, text)',
    'public.update_delivery_profile(integer, text, boolean)', 'public.order_side(uuid)',
    'public.available_deliverers(uuid)', 'public.request_delivery(uuid, uuid, text)',
    'public.set_delivery_status(uuid, text)', 'public.my_deliveries()',
    'public.order_deliveries()', 'public.my_attention(timestamptz, timestamptz)'
  ] loop
    execute format('revoke all on function %s from public, anon', signature);
    execute format('grant execute on function %s to authenticated', signature);
  end loop;
end;
$$;
