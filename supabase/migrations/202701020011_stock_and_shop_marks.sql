-- Product quantities, choosing what appears on the market screen, and pinned
-- and favorite shops.

-- A null stock means the vendor does not count this product.
alter table public.products
  add column stock integer check (stock between 0 and 100000),
  add column in_market boolean not null default true;

-- Remembers which order lines took from stock, so only those are returned.
alter table public.order_items add column stock_taken boolean not null default false;

create or replace function public.take_stock()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  new.stock_taken := false;
  -- The row lock makes two buyers of the last item queue up.
  perform 1 from public.products p
    where p.id = new.product_id and p.stock is not null for update;
  if found then
    update public.products p set stock = p.stock - new.quantity
      where p.id = new.product_id and p.stock >= new.quantity;
    if not found then raise exception 'Not enough in stock'; end if;
    new.stock_taken := true;
  end if;
  return new;
end;
$$;
create trigger order_items_take_stock before insert on public.order_items
  for each row execute function public.take_stock();

create or replace function public.return_stock()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.status in ('cancelled', 'declined')
    and old.status not in ('cancelled', 'declined') then
    update public.products p set stock = least(p.stock + i.quantity, 100000)
    from (select product_id, sum(quantity)::integer as quantity
          from public.order_items where order_id = new.id and stock_taken
          group by product_id) i
    where p.id = i.product_id and p.stock is not null;
  end if;
  return new;
end;
$$;
create trigger orders_return_stock after update of status on public.orders
  for each row execute function public.return_stock();

-- Adds or removes without overwriting sales made meanwhile. Row level security
-- still limits this to the owner's own products.
create or replace function public.adjust_stock(target uuid, change integer)
returns void language sql security invoker set search_path = ''
as $$
  update public.products
  set stock = least(greatest(stock + change, 0), 100000)
  where id = target and stock is not null;
$$;
revoke all on function public.adjust_stock(uuid, integer) from public, anon;
grant execute on function public.adjust_stock(uuid, integer) to authenticated;

create table public.shop_marks (
  user_id uuid not null references auth.users(id) on delete cascade,
  vendor_id uuid not null references public.vendors(id) on delete cascade,
  pinned boolean not null default false,
  favorite boolean not null default false,
  primary key (user_id, vendor_id)
);
alter table public.shop_marks enable row level security;
create policy "users manage own shop marks" on public.shop_marks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
