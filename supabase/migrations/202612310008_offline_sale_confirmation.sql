-- Money moves outside the app. The buyer flags that they paid and the vendor
-- checks and confirms the sale. Pay on delivery opens once the order is sent.
create or replace function public.mark_order_paid(target uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.orders set buyer_paid_at = now()
  where id = target and buyer_id = (select auth.uid())
    and buyer_paid_at is null and payment_confirmed_at is null
    and ((payment_method = 'before' and status = 'placed')
      or (payment_method = 'on_delivery' and status in ('on_the_way', 'delivered')));
  if not found then raise exception 'That change is not allowed'; end if;
end;
$$;

create or replace function public.confirm_order_payment(target uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.orders o set payment_confirmed_at = now()
  where o.id = target and o.payment_confirmed_at is null
    and ((o.payment_method = 'before' and o.status = 'placed')
      or (o.payment_method = 'on_delivery' and o.status in ('on_the_way', 'delivered')))
    and exists (select 1 from public.vendors v
      where v.id = o.vendor_id and v.owner_id = (select auth.uid()));
  if not found then raise exception 'That change is not allowed'; end if;
end;
$$;
