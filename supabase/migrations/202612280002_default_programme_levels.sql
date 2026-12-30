create or replace function public.generate_default_year_levels(target_programme uuid)
returns setof public.programme_levels
language plpgsql
security invoker
set search_path = ''
as $$
declare
  target_institution uuid;
  target_duration integer;
  target_structure public.academic_structure;
begin
  select p.institution_id, p.duration_years, p.structure
  into target_institution, target_duration, target_structure
  from public.programmes p
  where p.id = target_programme;

  if target_institution is null then
    raise exception 'Programme not found';
  end if;
  if not public.is_institution_admin(target_institution) then
    raise exception 'Institution administrator permission required';
  end if;
  if target_structure <> 'year' or target_duration is null then
    raise exception 'Only year-based programmes with a configured duration can be generated';
  end if;

  insert into public.programme_levels (programme_id, label, sequence, year_number)
  select target_programme, 'Year ' || seq, seq, seq
  from generate_series(1, target_duration) as levels(seq)
  on conflict (programme_id, sequence) do nothing;

  return query
    select l.* from public.programme_levels l
    where l.programme_id = target_programme
    order by l.sequence;
end;
$$;

revoke all on function public.generate_default_year_levels(uuid) from public;
grant execute on function public.generate_default_year_levels(uuid) to authenticated;
