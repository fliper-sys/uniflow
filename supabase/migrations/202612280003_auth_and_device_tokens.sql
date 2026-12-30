create table public.user_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  consent_type text not null check (consent_type = 'account_registration'),
  version text not null default 'v1',
  accepted_at timestamptz not null default now(),
  unique (user_id, consent_type, version)
);

alter table public.user_consents enable row level security;
create policy "users can view own account consent" on public.user_consents
  for select to authenticated using (user_id = (select auth.uid()));

create or replace function public.handle_new_uniflow_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_name text;
  requested_phone text;
begin
  requested_name := nullif(trim(new.raw_user_meta_data ->> 'display_name'), '');
  requested_phone := nullif(trim(new.raw_user_meta_data ->> 'phone'), '');

  insert into public.profiles (id, display_name, phone)
  values (
    new.id,
    coalesce(requested_name, nullif(split_part(coalesce(new.email, ''), '@', 1), ''), 'Student'),
    requested_phone
  )
  on conflict (id) do nothing;

  if new.raw_user_meta_data ->> 'account_consent' = 'true' then
    insert into public.user_consents (user_id, consent_type, version)
    values (new.id, 'account_registration', 'v1')
    on conflict (user_id, consent_type, version) do nothing;
  end if;

  return new;
end;
$$;

revoke all on function public.handle_new_uniflow_user() from public;
drop trigger if exists on_auth_user_created_uniflow on auth.users;
create trigger on_auth_user_created_uniflow
  after insert on auth.users
  for each row execute function public.handle_new_uniflow_user();

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique,
  platform text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens(user_id);
alter table public.device_tokens enable row level security;
create policy "users can view own device tokens" on public.device_tokens
  for select to authenticated using (user_id = (select auth.uid()));
create policy "users can register own device tokens" on public.device_tokens
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "users can update own device tokens" on public.device_tokens
  for update to authenticated using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy "users can remove own device tokens" on public.device_tokens
  for delete to authenticated using (user_id = (select auth.uid()));

comment on table public.user_consents is 'Account registration consent only; this is not acceptance of unpublished terms or privacy notices.';
comment on table public.device_tokens is 'User-owned FCM tokens; privileged notification sends must run server-side.';
