create extension if not exists pgcrypto;

create type public.membership_role as enum (
  'student', 'moderator', 'department_admin', 'institution_admin', 'platform_admin'
);
create type public.review_status as enum ('pending', 'approved', 'rejected', 'suspended');
create type public.academic_structure as enum ('year', 'semester', 'custom');

create table public.institutions (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  city text,
  state text,
  country text not null default 'Nigeria',
  status text not null default 'pilot' check (status in ('pilot', 'active', 'inactive')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  phone text,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.institution_memberships (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.membership_role not null default 'student',
  status public.review_status not null default 'pending',
  created_at timestamptz not null default now(),
  unique (institution_id, user_id, role)
);

create table public.departments (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  name text not null,
  code text,
  status text not null default 'active' check (status in ('active', 'inactive')),
  created_at timestamptz not null default now(),
  unique (institution_id, name),
  unique (institution_id, code),
  unique (institution_id, id)
);

create table public.programme_categories (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  code text not null,
  name text not null,
  sort_order integer not null default 0,
  status text not null default 'active' check (status in ('active', 'inactive')),
  created_at timestamptz not null default now(),
  unique (institution_id, code),
  unique (institution_id, name),
  unique (institution_id, id)
);

create table public.programmes (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  category_id uuid not null references public.programme_categories(id) on delete restrict,
  department_id uuid references public.departments(id) on delete set null,
  name text not null,
  code text,
  duration_years integer check (duration_years is null or duration_years between 1 and 20),
  structure public.academic_structure not null default 'year',
  qualification_title text,
  status text not null default 'draft' check (status in ('draft', 'active', 'inactive')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (institution_id, code),
  unique (institution_id, name),
  unique (institution_id, id),
  constraint programmes_category_in_same_institution foreign key (institution_id, category_id)
    references public.programme_categories(institution_id, id) deferrable initially deferred,
  constraint programmes_department_in_same_institution foreign key (institution_id, department_id)
    references public.departments(institution_id, id) deferrable initially deferred
);

create table public.programme_affiliations (
  id uuid primary key default gen_random_uuid(),
  programme_id uuid not null references public.programmes(id) on delete cascade,
  awarding_institution text not null,
  award_title text not null,
  approval_reference text,
  valid_from date,
  valid_until date,
  status text not null default 'unverified' check (status in ('unverified', 'verified', 'inactive')),
  created_at timestamptz not null default now()
);

create table public.programme_levels (
  id uuid primary key default gen_random_uuid(),
  programme_id uuid not null references public.programmes(id) on delete cascade,
  label text not null,
  sequence integer not null check (sequence > 0),
  year_number integer check (year_number is null or year_number > 0),
  semester_number integer check (semester_number is null or semester_number > 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (programme_id, sequence),
  unique (programme_id, label),
  unique (programme_id, id)
);

create table public.academic_sessions (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  label text not null,
  starts_on date,
  ends_on date,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  unique (institution_id, label),
  unique (institution_id, id),
  check (starts_on is null or ends_on is null or starts_on <= ends_on)
);

create table public.student_enrolments (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  programme_id uuid not null references public.programmes(id) on delete restrict,
  level_id uuid references public.programme_levels(id) on delete set null,
  session_id uuid references public.academic_sessions(id) on delete set null,
  admission_number text,
  admission_year integer,
  status public.review_status not null default 'pending',
  started_at date not null default current_date,
  ended_at date,
  created_at timestamptz not null default now(),
  unique (id, institution_id, user_id),
  constraint enrolment_programme_in_same_institution foreign key (institution_id, programme_id)
    references public.programmes(institution_id, id) deferrable initially deferred,
  constraint enrolment_level_in_programme foreign key (programme_id, level_id)
    references public.programme_levels(programme_id, id) deferrable initially deferred,
  constraint enrolment_session_in_institution foreign key (institution_id, session_id)
    references public.academic_sessions(institution_id, id) deferrable initially deferred
);
create index student_enrolments_user_idx on public.student_enrolments(user_id, created_at desc);
create index student_enrolments_institution_status_idx on public.student_enrolments(institution_id, status);

create table public.verification_requests (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  enrolment_id uuid not null references public.student_enrolments(id) on delete cascade,
  submitted_by uuid not null references public.profiles(id) on delete cascade,
  status public.review_status not null default 'pending',
  evidence_path text,
  reviewer_id uuid references public.profiles(id) on delete set null,
  review_note text,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint verification_matches_own_enrolment foreign key (enrolment_id, institution_id, submitted_by)
    references public.student_enrolments(id, institution_id, user_id) deferrable initially deferred
);
create index verification_requests_institution_status_idx on public.verification_requests(institution_id, status, created_at);

create or replace function public.is_institution_admin(target_institution uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.institution_memberships m
    where m.institution_id = target_institution
      and m.user_id = (select auth.uid())
      and m.role in ('institution_admin', 'platform_admin')
      and m.status = 'approved'
  );
$$;

alter table public.institutions enable row level security;
alter table public.profiles enable row level security;
alter table public.institution_memberships enable row level security;
alter table public.departments enable row level security;
alter table public.programme_categories enable row level security;
alter table public.programmes enable row level security;
alter table public.programme_affiliations enable row level security;
alter table public.programme_levels enable row level security;
alter table public.academic_sessions enable row level security;
alter table public.student_enrolments enable row level security;
alter table public.verification_requests enable row level security;

create policy "signed in users can view pilot institutions" on public.institutions
  for select to authenticated using (status in ('pilot', 'active'));
create policy "users can view own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "users can create own profile" on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));
create policy "users can update own profile" on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "members can view own memberships" on public.institution_memberships
  for select to authenticated using (user_id = (select auth.uid()) or public.is_institution_admin(institution_id));
create policy "users can request student membership" on public.institution_memberships
  for insert to authenticated with check (user_id = (select auth.uid()) and role = 'student' and status = 'pending');
create policy "institution admins manage memberships" on public.institution_memberships
  for update to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));

create policy "signed in users can view active departments" on public.departments
  for select to authenticated using (status = 'active');
create policy "institution admins manage departments" on public.departments
  for all to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));
create policy "signed in users can view active categories" on public.programme_categories
  for select to authenticated using (status = 'active');
create policy "institution admins manage categories" on public.programme_categories
  for all to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));
create policy "signed in users can view active programmes" on public.programmes
  for select to authenticated using (status = 'active');
create policy "institution admins manage programmes" on public.programmes
  for all to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));
create policy "signed in users can view verified programme affiliations" on public.programme_affiliations
  for select to authenticated using (status = 'verified');
create policy "institution admins manage affiliations" on public.programme_affiliations
  for all to authenticated using (exists (select 1 from public.programmes p where p.id = programme_id and public.is_institution_admin(p.institution_id)))
  with check (exists (select 1 from public.programmes p where p.id = programme_id and public.is_institution_admin(p.institution_id)));
create policy "signed in users can view active levels" on public.programme_levels
  for select to authenticated using (is_active);
create policy "institution admins manage programme levels" on public.programme_levels
  for all to authenticated using (exists (select 1 from public.programmes p where p.id = programme_id and public.is_institution_admin(p.institution_id)))
  with check (exists (select 1 from public.programmes p where p.id = programme_id and public.is_institution_admin(p.institution_id)));
create policy "signed in users can view sessions" on public.academic_sessions
  for select to authenticated using (true);
create policy "institution admins manage sessions" on public.academic_sessions
  for all to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));

create policy "students view own enrolments and admins view institution enrolments" on public.student_enrolments
  for select to authenticated using (user_id = (select auth.uid()) or public.is_institution_admin(institution_id));
create policy "students submit own pending enrolments" on public.student_enrolments
  for insert to authenticated with check (user_id = (select auth.uid()) and status = 'pending');
create policy "institution admins review enrolments" on public.student_enrolments
  for update to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));

create policy "students view own verification requests and admins view assigned institution" on public.verification_requests
  for select to authenticated using (submitted_by = (select auth.uid()) or public.is_institution_admin(institution_id));
create policy "students submit own verification requests" on public.verification_requests
  for insert to authenticated with check (submitted_by = (select auth.uid()) and status = 'pending');
create policy "institution admins review verification requests" on public.verification_requests
  for update to authenticated using (public.is_institution_admin(institution_id)) with check (public.is_institution_admin(institution_id));

comment on table public.institutions is 'Independent platform institution records; inclusion does not imply institutional endorsement.';
comment on table public.programme_affiliations is 'Affiliate-degree details must remain unverified until confirmed against approved institutional records.';
