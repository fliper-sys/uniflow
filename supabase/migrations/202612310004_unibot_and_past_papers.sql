-- UniBot daily limit, to keep AI costs within what membership covers.
create table public.unibot_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  questions integer not null default 0,
  primary key (user_id, day)
);
alter table public.unibot_usage enable row level security;

create or replace function public.use_unibot()
returns boolean
language plpgsql security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
     or not (select a.has_access from public.my_access() a) then
    return false;
  end if;
  insert into public.unibot_usage as u (user_id, day, questions)
  values ((select auth.uid()), (now() at time zone 'Africa/Lagos')::date, 1)
  on conflict (user_id, day) do update set questions = u.questions + 1
  where u.questions < 30;
  return found;
end;
$$;
revoke all on function public.use_unibot() from public, anon;
grant execute on function public.use_unibot() to authenticated;

-- Past question papers
create table public.past_papers (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references public.institutions(id) on delete cascade,
  course_code text not null,
  course_title text not null,
  year integer not null check (year between 1990 and 2100),
  level_label text,
  file_path text unique,
  text_content text,
  has_text boolean generated always as (coalesce(length(trim(text_content)), 0) > 0) stored,
  status text not null default 'draft' check (status in ('draft', 'published')),
  created_at timestamptz not null default now()
);
alter table public.past_papers enable row level security;
create policy "subscribers view published papers" on public.past_papers
  for select to authenticated
  using (status = 'published' and (select a.has_access from public.my_access() a));
create policy "admins manage papers" on public.past_papers
  for all to authenticated
  using (public.is_institution_admin(institution_id))
  with check (public.is_institution_admin(institution_id));

-- Private bucket: files open only through short-lived links.
insert into storage.buckets (id, name, public)
values ('past-papers', 'past-papers', false)
on conflict (id) do nothing;

create policy "subscribers read published paper files" on storage.objects
  for select to authenticated using (
    bucket_id = 'past-papers'
    and exists (
      select 1 from public.past_papers p
      where p.file_path = storage.objects.name and p.status = 'published'
    )
    and (select a.has_access from public.my_access() a)
  );
