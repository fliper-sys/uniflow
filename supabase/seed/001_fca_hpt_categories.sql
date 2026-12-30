insert into public.institutions (name, slug, city, state, country, status)
values (
  'Federal College of Animal Health and Production Technology, Vom',
  'fcahpt-vom',
  'Vom',
  'Plateau',
  'Nigeria',
  'pilot'
)
on conflict (slug) do update set
  name = excluded.name,
  city = excluded.city,
  state = excluded.state,
  country = excluded.country,
  status = 'pilot';

insert into public.programme_categories (institution_id, code, name, sort_order)
select i.id, c.code, c.name, c.sort_order
from public.institutions i
cross join (values
  ('remedial', 'Remedial', 10),
  ('pre_nd', 'Pre-ND', 20),
  ('pre_hnd', 'Pre-HND', 30),
  ('nd', 'ND', 40),
  ('hnd', 'HND', 50),
  ('affiliate_degree', 'Affiliate Degree', 60),
  ('pgd', 'PGD', 70),
  ('other', 'Other', 80)
) as c(code, name, sort_order)
where i.slug = 'fcahpt-vom'
on conflict (institution_id, code) do update set
  name = excluded.name,
  sort_order = excluded.sort_order,
  status = 'active';
