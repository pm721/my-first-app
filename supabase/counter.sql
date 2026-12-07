-- Shared counter for my-first-app.
-- Run this once in Supabase: Dashboard -> SQL Editor -> New query -> paste -> Run.

-- 1. A table that holds exactly one row: the counter.
create table if not exists public.counter (
  id    int    primary key default 1 check (id = 1),
  value bigint not null default 0
);

insert into public.counter (id, value)
values (1, 0)
on conflict (id) do nothing;

-- 2. Access rules: anyone may READ the counter, nobody may write the table directly.
alter table public.counter enable row level security;

drop policy if exists "Anyone can read the counter" on public.counter;
create policy "Anyone can read the counter"
  on public.counter
  for select
  to anon, authenticated
  using (true);

grant select on public.counter to anon, authenticated;

-- 3. The only ways to change it: add one, or reset to zero.
--    These run with the owner's rights, so visitors can do exactly these two things
--    and cannot set the counter to any other value.
create or replace function public.increment_counter()
returns bigint
language sql
security definer
set search_path = ''
as $$
  update public.counter set value = value + 1 where id = 1 returning value;
$$;

create or replace function public.reset_counter()
returns bigint
language sql
security definer
set search_path = ''
as $$
  update public.counter set value = 0 where id = 1 returning value;
$$;

revoke execute on function public.increment_counter() from public;
revoke execute on function public.reset_counter()     from public;
grant  execute on function public.increment_counter() to anon, authenticated;
grant  execute on function public.reset_counter()     to anon, authenticated;
