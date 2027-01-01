-- Admins cannot read other users' profiles, so this returns only what review needs.
create or replace function public.pending_enrolments()
returns table (
  enrolment_id uuid,
  student_name text,
  programme_name text,
  level_label text,
  requested_at timestamptz
)
language sql stable security definer
set search_path = ''
as $$
  select e.id, pr.display_name, p.name, l.label, e.created_at
  from public.student_enrolments e
  join public.profiles pr on pr.id = e.user_id
  join public.programmes p on p.id = e.programme_id
  left join public.programme_levels l on l.id = e.level_id
  where e.status = 'pending'
    and e.ended_at is null
    and e.user_id <> (select auth.uid())
    and public.is_institution_admin(e.institution_id)
  order by e.created_at;
$$;

create or replace function public.review_enrolment(target_enrolment uuid, approve boolean)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if approve is null then
    raise exception 'A decision is required';
  end if;

  update public.student_enrolments e
  set status = case when approve then 'approved' else 'rejected' end::public.review_status
  where e.id = target_enrolment
    and e.status = 'pending'
    and e.ended_at is null
    and e.user_id <> (select auth.uid())
    and public.is_institution_admin(e.institution_id);

  if not found then
    raise exception 'Request not found, already reviewed, or not yours to review';
  end if;
end;
$$;

revoke all on function public.pending_enrolments() from public, anon;
revoke all on function public.review_enrolment(uuid, boolean) from public, anon;
grant execute on function public.pending_enrolments() to authenticated;
grant execute on function public.review_enrolment(uuid, boolean) to authenticated;
