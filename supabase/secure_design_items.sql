-- 正式版：只在本人擁有的獨立 Supabase 專案執行。
-- 此檔不含案件資料或帳號；不需要執行舊版 design_items_all.sql。
-- 若已有資料，先備份。執行後匿名 API 對 design_items 將失效。
begin;

create table if not exists public.design_items (
 id uuid primary key default gen_random_uuid(),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 category text not null check (category in ('待規劃案件','待計算數量案件')),
 content text not null check (char_length(btrim(content)) between 1 and 500),
 done boolean not null default false,
 done_at timestamptz
);
alter table public.design_items
 add column if not exists plan_done boolean not null default false,
 add column if not exists calc_done boolean not null default false,
 add column if not exists revision_count integer not null default 0,
 add column if not exists deal_closed boolean not null default false,
 add column if not exists lost_reason text,
 add column if not exists designer text,
 add column if not exists sales_person text,
 add column if not exists heavy_rack boolean not null default false,
 add column if not exists light_rack boolean not null default false,
 add column if not exists standard_rack boolean not null default false,
 add column if not exists system_form boolean not null default false,
 add column if not exists case_no text,
 add column if not exists department text,
 add column if not exists customer_name text,
 add column if not exists case_year integer,
 add column if not exists historical boolean not null default false,
 add column if not exists source_row integer,
 add column if not exists source_project_name text,
 add column if not exists source_rack_type text,
 add column if not exists source_deal_status text,
 add column if not exists source_calc_book text,
 add column if not exists planning_count integer;

create unique index if not exists design_items_active_case_no_unique
 on public.design_items (case_no)
 where not historical and case_no is not null and btrim(case_no) <> '';

create table if not exists public.design_app_members (
 user_id uuid primary key references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);

-- 避免舊版匿名或其他寬鬆政策繼續生效。
do $$
declare p record;
begin
 for p in select schemaname, tablename, policyname from pg_policies
   where schemaname = 'public' and tablename in ('design_items','design_app_members')
 loop
  execute format('drop policy %I on %I.%I', p.policyname, p.schemaname, p.tablename);
 end loop;
end $$;

revoke all on table public.design_items from public, anon, authenticated;
revoke all on table public.design_app_members from public, anon, authenticated;
-- 表級 REVOKE 不會自動撤銷舊版的欄位級權限。
do $
declare t text; cols text;
begin
 foreach t in array array['design_items','design_app_members'] loop
  select string_agg(quote_ident(column_name), ',') into cols
   from information_schema.columns where table_schema='public' and table_name=t;
  execute format('revoke all privileges (%s) on table public.%I from public, anon, authenticated', cols, t);
 end loop;
end $;
grant usage on schema public to authenticated;
grant select on table public.design_app_members to authenticated;
grant select on table public.design_items to authenticated;
grant insert (category, content, done, plan_done, calc_done, revision_count,
 deal_closed, lost_reason, designer, sales_person, heavy_rack, light_rack,
 standard_rack, system_form, case_no, department, customer_name)
 on public.design_items to authenticated;
grant update (content, done, plan_done, calc_done, revision_count, deal_closed,
 lost_reason, designer, sales_person, heavy_rack, light_rack, standard_rack,
 system_form, case_no, department, customer_name)
 on public.design_items to authenticated;
alter table public.design_items enable row level security;
alter table public.design_app_members enable row level security;

create policy "member sees own permission" on public.design_app_members
 for select to authenticated using (user_id = (select auth.uid()));
create policy "member reads design items" on public.design_items
 for select to authenticated
 using (exists (select 1 from public.design_app_members where user_id = (select auth.uid())));
create policy "member creates active item" on public.design_items
 for insert to authenticated
 with check (not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid())));
create policy "member edits active item" on public.design_items
 for update to authenticated
 using (not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid())))
 with check (not historical and exists (select 1 from public.design_app_members where user_id = (select auth.uid())));

create or replace function public.design_items_set_times()
returns trigger language plpgsql set search_path = '' as $$
begin
 if not new.historical then
   if new.category = '待規劃案件' then
     new.done := new.plan_done and new.calc_done;
   end if;
   if new.revision_count not between 0 and 999
    or char_length(btrim(new.content)) not between 1 and 500
    or char_length(coalesce(new.lost_reason,'')) > 200
    or char_length(coalesce(new.designer,'')) > 50
    or char_length(coalesce(new.sales_person,'')) > 50
    or char_length(coalesce(new.case_no,'')) > 200
    or char_length(coalesce(new.customer_name,'')) > 200
    or (new.department is not null and new.department not in ('內銷','外銷')) then
     raise exception '案件欄位不符合規定' using errcode = '23514';
   end if;
   if new.done then
     new.done_at := coalesce(new.done_at, now());
   else
     new.done_at := null;
   end if;
 end if;
 new.updated_at := now();
 return new;
end $$;
drop trigger if exists design_items_set_times on public.design_items;
create trigger design_items_set_times before insert or update on public.design_items
 for each row execute function public.design_items_set_times();

notify pgrst, 'reload schema';
commit;

-- 先在 Authentication > Users 建立本人帳號，關閉公開註冊。
-- 然後在 SQL Editor 用該使用者 UUID（不要用 email 或密碼）授權：
-- insert into public.design_app_members(user_id) values ('本人-auth-user-uuid'::uuid);
-- 只插入本人一筆，不將 UUID、真實資料、service role 或 secret key 放入 GitHub。
