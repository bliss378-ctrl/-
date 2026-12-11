-- OUR MONEY: Supabase schema (run once in SQL Editor)
-- Use the anon/publishable key in the app. NEVER use service_role in a browser.

create extension if not exists pgcrypto;

create table if not exists public.finance_households (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.finance_members (
  household_id uuid not null references public.finance_households(id) on delete cascade,
  user_id uuid not null unique references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  created_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

create table if not exists public.finance_data (
  household_id uuid primary key references public.finance_households(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  version bigint not null default 1,
  updated_at timestamptz not null default now()
);

alter table public.finance_households enable row level security;
alter table public.finance_members enable row level security;
alter table public.finance_data enable row level security;

drop policy if exists members_read_self on public.finance_members;
create policy members_read_self on public.finance_members
for select to authenticated using (user_id = auth.uid());

drop policy if exists households_read_members on public.finance_households;
create policy households_read_members on public.finance_households
for select to authenticated using (
  exists (select 1 from public.finance_members m
          where m.household_id = finance_households.id and m.user_id = auth.uid())
);

drop policy if exists finance_data_read_members on public.finance_data;
create policy finance_data_read_members on public.finance_data
for select to authenticated using (
  exists (select 1 from public.finance_members m
          where m.household_id = finance_data.household_id and m.user_id = auth.uid())
);

drop policy if exists finance_data_update_members on public.finance_data;
create policy finance_data_update_members on public.finance_data
for update to authenticated using (
  exists (select 1 from public.finance_members m
          where m.household_id = finance_data.household_id and m.user_id = auth.uid())
) with check (
  exists (select 1 from public.finance_members m
          where m.household_id = finance_data.household_id and m.user_id = auth.uid())
);

grant select on public.finance_households, public.finance_members to authenticated;
grant select, update on public.finance_data to authenticated;

create or replace function public.create_finance_household(p_name text)
returns table(household_id uuid, invite_code text)
language plpgsql security definer
set search_path = public, auth
as $$
declare
  v_user uuid := auth.uid();
  v_id uuid;
  v_code text;
begin
  if v_user is null then raise exception '로그인이 필요합니다.'; end if;
  if exists (select 1 from public.finance_members where user_id = v_user) then
    raise exception '이미 공동 가계부에 가입되어 있습니다.';
  end if;

  loop
    v_code := upper(substr(encode(gen_random_bytes(8), 'hex'), 1, 12));
    exit when not exists (select 1 from public.finance_households where invite_code = v_code);
  end loop;

  insert into public.finance_households(name, invite_code, created_by)
  values (coalesce(nullif(trim(p_name), ''), '우리집 가계부'), v_code, v_user)
  returning id into v_id;

  insert into public.finance_members(household_id, user_id, role)
  values (v_id, v_user, 'owner');

  insert into public.finance_data(household_id, payload, version)
  values (
    v_id,
    jsonb_build_object(
      'transactions','[]'::jsonb,
      'budgets','{}'::jsonb,
      'fixed','[]'::jsonb,
      'assets','[]'::jsonb,
      'settings','{}'::jsonb
    ),
    1
  );

  return query select v_id, v_code;
end;
$$;

create or replace function public.join_finance_household(p_invite_code text)
returns uuid
language plpgsql security definer
set search_path = public, auth
as $$
declare
  v_user uuid := auth.uid();
  v_house uuid;
  v_existing uuid;
begin
  if v_user is null then raise exception '로그인이 필요합니다.'; end if;

  select id into v_house
  from public.finance_households
  where invite_code = upper(trim(p_invite_code));

  if v_house is null then raise exception '유효하지 않은 초대 코드입니다.'; end if;

  select household_id into v_existing
  from public.finance_members where user_id = v_user;

  if v_existing is not null then
    if v_existing = v_house then return v_house; end if;
    raise exception '이미 다른 공동 가계부에 가입되어 있습니다.';
  end if;

  insert into public.finance_members(household_id, user_id, role)
  values (v_house, v_user, 'member');

  return v_house;
end;
$$;

revoke all on function public.create_finance_household(text) from public;
revoke all on function public.join_finance_household(text) from public;
grant execute on function public.create_finance_household(text) to authenticated;
grant execute on function public.join_finance_household(text) to authenticated;
