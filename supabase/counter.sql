-- Shared counter for my-first-app (Version 5: signed-in users only).
-- Run this in Supabase: Dashboard -> SQL Editor -> New query -> paste -> Run.
-- It is safe to run more than once, and safe to run on a database set up by Version 4.

-- 1. A table that holds exactly one row: the counter.
create table if not exists public.counter (
  id    int    primary key default 1 check (id = 1),
  value bigint not null default 0
);

insert into public.counter (id, value)
values (1, 0)
on conflict (id) do nothing;

-- 2. Access rules: only SIGNED-IN users may read the counter,
--    and nobody may write the table directly.
alter table public.counter enable row level security;

-- Remove the Version 4 rule that let anyone read it.
drop policy if exists "Anyone can read the counter" on public.counter;

drop policy if exists "Signed-in users can read the counter" on public.counter;
create policy "Signed-in users can read the counter"
  on public.counter
  for select
  to authenticated
  using (true);

-- Signed-out visitors (the "anon" role) get no access to the table at all.
-- Signed-in users get read access only; changes go through the functions below.
revoke all    on public.counter from anon, authenticated;
grant  select on public.counter to authenticated;

-- 3. The only ways to change it: add one, or reset to zero.
--    These run with the owner's rights, so signed-in users can do exactly these
--    two things and cannot set the counter to any other value.
--    The check inside each function is a second lock: even if someone later
--    grants the function to signed-out visitors by mistake, it still refuses them.
create or replace function public.increment_counter()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_value bigint;
begin
  if auth.uid() is null then
    raise exception 'You must be signed in to change the counter'
      using errcode = '42501';
  end if;
  update public.counter set value = value + 1 where id = 1 returning value into new_value;
  return new_value;
end;
$$;

create or replace function public.reset_counter()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_value bigint;
begin
  if auth.uid() is null then
    raise exception 'You must be signed in to change the counter'
      using errcode = '42501';
  end if;
  update public.counter set value = 0 where id = 1 returning value into new_value;
  return new_value;
end;
$$;

-- Only signed-in users may call them.
revoke execute on function public.increment_counter() from public, anon;
revoke execute on function public.reset_counter()     from public, anon;
grant  execute on function public.increment_counter() to authenticated;
grant  execute on function public.reset_counter()     to authenticated;
