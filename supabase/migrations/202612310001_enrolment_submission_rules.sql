-- Students may only request active programmes and levels.
drop policy "students submit own pending enrolments" on public.student_enrolments;
create policy "students submit own pending enrolments" on public.student_enrolments
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and status = 'pending'
    and ended_at is null
    and exists (
      select 1 from public.programmes p
      where p.id = student_enrolments.programme_id and p.status = 'active'
    )
    and (
      level_id is null
      or exists (
        select 1 from public.programme_levels l
        where l.id = student_enrolments.level_id and l.is_active
      )
    )
  );

-- One open request or enrolment per student per institution. Rejected ones may be retried.
create unique index student_enrolments_one_open_idx
  on public.student_enrolments (user_id, institution_id)
  where ended_at is null and status <> 'rejected';
