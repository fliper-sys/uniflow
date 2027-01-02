-- Profile pictures and shop photos, kept in one public bucket.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 3145728,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- People add and remove files only inside a folder named after their own id.
create policy "people upload own avatars" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'avatars'
    and split_part(name, '/', 1) = (select auth.uid())::text
  );
create policy "people list own avatars" on storage.objects
  for select to authenticated using (
    bucket_id = 'avatars'
    and split_part(name, '/', 1) = (select auth.uid())::text
  );
create policy "people remove own avatars" on storage.objects
  for delete to authenticated using (
    bucket_id = 'avatars'
    and split_part(name, '/', 1) = (select auth.uid())::text
  );

alter table public.vendors add column photo_path text;

-- Owners cannot update their vendor row directly, so the photo goes through this.
create or replace function public.set_my_shop_photo(photo text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if photo is null or split_part(photo, '/', 1) is distinct from (select auth.uid())::text then
    raise exception 'Not your photo';
  end if;
  update public.vendors set photo_path = photo where owner_id = (select auth.uid());
  if not found then
    raise exception 'You do not have a shop';
  end if;
end;
$$;
revoke all on function public.set_my_shop_photo(text) from public, anon;
grant execute on function public.set_my_shop_photo(text) to authenticated;
