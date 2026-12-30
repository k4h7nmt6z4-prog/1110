-- 僅在全新、獨立的 Supabase 專案執行。若已有同名資料表，整筆交易會回滾。
begin;
create table public.design_app_members (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.design_app_members enable row level security;
revoke all on public.design_app_members from anon, authenticated;
grant select on public.design_app_members to authenticated;
create policy "members can check own membership" on public.design_app_members
  for select to authenticated using (user_id = (select auth.uid()));

create table public.design_items (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  category text not null check (category in ('待規劃案件','待計算數量案件')),
  content text not null check (length(btrim(content)) between 1 and 500),
  done boolean not null default false,
  done_at timestamptz,
  plan_done boolean not null default false,
  calc_done boolean not null default false,
  revision_count integer not null default 0 check (revision_count between 0 and 999),
  deal_closed boolean not null default false,
  lost_reason text,
  designer text,
  sales_person text,
  heavy_rack boolean not null default false,
  light_rack boolean not null default false,
  standard_rack boolean not null default false,
  system_form boolean not null default false,
  case_no text unique,
  department text check (department is null or department in ('內銷','外銷')),
  customer_name text,
  case_year integer check (case_year between 1900 and 9999),
  historical boolean not null default false,
  source_row integer,
  source_project_name text,
  source_rack_type text,
  source_deal_status text,
  source_calc_book text,
  planning_count integer check (planning_count >= 0)
);
alter table public.design_items enable row level security;
revoke all on public.design_items from anon, authenticated;
grant select, insert, update on public.design_items to authenticated;

create policy "authorized members read cases" on public.design_items
  for select to authenticated using (exists (select 1 from public.design_app_members where user_id = (select auth.uid())));
create policy "authorized members create active cases" on public.design_items
  for insert to authenticated with check (
    not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid()))
  );
create policy "authorized members update active cases" on public.design_items
  for update to authenticated using (
    not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid()))
  ) with check (
    not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid()))
  );

create function public.sync_design_item_completion() returns trigger
  language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  if not new.historical and new.category = '待規劃案件' then
    new.done := new.plan_done and new.calc_done;
  end if;
  if new.done then
    if tg_op = 'INSERT' then
      new.done_at := now();
    elsif old.done is distinct from new.done then
      new.done_at := now();
    else
      new.done_at := old.done_at;
    end if;
  else
    new.done_at := null;
  end if;
  return new;
end;
$$;
create trigger design_item_completion before insert or update on public.design_items
  for each row execute function public.sync_design_item_completion();

create table public.design_import_guard (
  schema_version text primary key check (schema_version = 'isolated-design-history-v1')
);
insert into public.design_import_guard values ('isolated-design-history-v1');
alter table public.design_import_guard enable row level security;
revoke all on public.design_import_guard from anon, authenticated;
commit;

-- 管理者操作：先在 Authentication > Users 建立使用者（關閉公開註冊），再以下列 SQL 授權。
-- insert into public.design_app_members (user_id)
-- select id from auth.users where email = 'authorized-user@example.com';
