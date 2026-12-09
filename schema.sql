-- Chiho Menu SOP Library: database schema for Supabase project gwzsjlxvvpuslevlfqdt (bonchon-manager-game)
-- Run once in the Supabase SQL editor (or apply as a migration). Only creates chiho_* objects; existing tables are untouched.
-- Then run seed.sql to add the 25 menu books.

create table if not exists public.chiho_users(
  username text primary key,
  pw_hash text not null,
  role text not null default 'staff' check (role in ('staff','admin')),
  created_at timestamptz not null default now()
);
create table if not exists public.chiho_sessions(
  token uuid primary key default gen_random_uuid(),
  username text not null references public.chiho_users(username) on delete cascade on update cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '30 days'
);
create table if not exists public.chiho_menus(
  id text primary key,
  sort int not null default 100,
  category text not null,
  name_th text not null,
  name_en text not null default '',
  aliases text not null default '',
  description text not null default '',
  src_no int,
  page_from int,
  page_to int,
  doc_date date,
  cover_crop numeric[],
  cover text,
  page_count int not null default 0,
  updated_at timestamptz not null default now(),
  updated_by text
);
create table if not exists public.chiho_pages(
  menu_id text not null references public.chiho_menus(id) on delete cascade on update cascade,
  page_no int not null,
  img text not null,
  primary key(menu_id, page_no)
);
alter table public.chiho_users enable row level security;
alter table public.chiho_sessions enable row level security;
alter table public.chiho_menus enable row level security;
alter table public.chiho_pages enable row level security;
revoke all on public.chiho_users, public.chiho_sessions, public.chiho_menus, public.chiho_pages from anon, authenticated;

create or replace function public.chiho_auth(p_token uuid, p_admin boolean default false)
returns public.chiho_users language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users;
begin
  select u.* into r from chiho_sessions s join chiho_users u on u.username = s.username
   where s.token = p_token and s.expires_at > now();
  if r.username is null then raise exception 'not_signed_in' using errcode = '28000'; end if;
  if p_admin and r.role <> 'admin' then raise exception 'admin_only' using errcode = '42501'; end if;
  return r;
end $$;
revoke execute on function public.chiho_auth(uuid, boolean) from public, anon, authenticated;

create or replace function public.chiho_login(p_user text, p_pw text)
returns json language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users; t uuid;
begin
  perform pg_sleep(0.3);
  select * into r from chiho_users where username = lower(trim(p_user));
  if r.username is null or r.pw_hash <> crypt(coalesce(p_pw,''), r.pw_hash) then
    return json_build_object('ok', false);
  end if;
  delete from chiho_sessions where expires_at < now();
  insert into chiho_sessions(username) values (r.username) returning token into t;
  return json_build_object('ok', true, 'token', t, 'user', r.username, 'role', r.role);
end $$;

create or replace function public.chiho_logout(p_token uuid)
returns void language sql security definer set search_path to 'public' as $$
  delete from chiho_sessions where token = p_token;
$$;

create or replace function public.chiho_whoami(p_token uuid)
returns json language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users;
begin
  r := chiho_auth(p_token);
  return json_build_object('user', r.username, 'role', r.role);
end $$;

create or replace function public.chiho_menus_list(p_token uuid)
returns json language plpgsql security definer set search_path to 'public','extensions' as $$
begin
  perform chiho_auth(p_token);
  return coalesce((select json_agg(json_build_object(
    'id',id,'sort',sort,'category',category,'name_th',name_th,'name_en',name_en,'aliases',aliases,
    'description',description,'src_no',src_no,'page_from',page_from,'page_to',page_to,'doc_date',doc_date,
    'cover_crop',cover_crop,'cover',cover,'page_count',page_count,'updated_at',updated_at,'updated_by',updated_by)
    order by sort, name_en) from chiho_menus), '[]'::json);
end $$;

create or replace function public.chiho_page_get(p_token uuid, p_id text, p_no int)
returns text language plpgsql security definer set search_path to 'public','extensions' as $$
begin
  perform chiho_auth(p_token);
  return (select img from chiho_pages where menu_id = p_id and page_no = p_no);
end $$;

create or replace function public.chiho_menu_save(p_token uuid, p_menu json)
returns text language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users; v_id text; v_old text;
begin
  r := chiho_auth(p_token, true);
  v_old := nullif(p_menu->>'old_id','');
  v_id := lower(regexp_replace(coalesce(nullif(p_menu->>'id',''), 'menu-' || substr(md5(random()::text),1,8)), '[^a-zA-Z0-9-]+', '-', 'g'));
  if v_old is not null and v_old <> v_id then
    update chiho_menus set id = v_id where id = v_old;
  end if;
  insert into chiho_menus as m(id, sort, category, name_th, name_en, aliases, description, src_no, page_from, page_to, doc_date, cover_crop, updated_at, updated_by)
  values (v_id, coalesce(nullif(p_menu->>'sort','')::int, 100), coalesce(nullif(p_menu->>'category',''),'อื่น ๆ'),
          coalesce(p_menu->>'name_th',''), coalesce(p_menu->>'name_en',''), coalesce(p_menu->>'aliases',''),
          coalesce(p_menu->>'description',''), nullif(p_menu->>'src_no','')::int, nullif(p_menu->>'page_from','')::int, nullif(p_menu->>'page_to','')::int,
          nullif(p_menu->>'doc_date','')::date,
          case when json_typeof(p_menu->'cover_crop') = 'array' then array(select json_array_elements_text(p_menu->'cover_crop'))::numeric[] end,
          now(), r.username)
  on conflict (id) do update set sort = excluded.sort, category = excluded.category, name_th = excluded.name_th,
     name_en = excluded.name_en, aliases = excluded.aliases, description = excluded.description,
     src_no = excluded.src_no, page_from = excluded.page_from, page_to = excluded.page_to, doc_date = excluded.doc_date,
     cover_crop = excluded.cover_crop, updated_at = now(), updated_by = r.username;
  return v_id;
end $$;

create or replace function public.chiho_menu_delete(p_token uuid, p_id text)
returns void language plpgsql security definer set search_path to 'public','extensions' as $$
begin
  perform chiho_auth(p_token, true);
  delete from chiho_menus where id = p_id;
end $$;

create or replace function public.chiho_page_put(p_token uuid, p_id text, p_no int, p_img text)
returns void language plpgsql security definer set search_path to 'public','extensions' as $$
begin
  perform chiho_auth(p_token, true);
  if p_img not like 'data:image/%' then raise exception 'bad_image'; end if;
  insert into chiho_pages(menu_id, page_no, img) values (p_id, p_no, p_img)
  on conflict (menu_id, page_no) do update set img = excluded.img;
end $$;

create or replace function public.chiho_pages_done(p_token uuid, p_id text, p_count int, p_cover text)
returns void language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users;
begin
  r := chiho_auth(p_token, true);
  delete from chiho_pages where menu_id = p_id and page_no > p_count;
  update chiho_menus set page_count = (select count(*) from chiho_pages where menu_id = p_id),
    cover = case when p_cover is null then cover when p_cover = '' then null else p_cover end,
    updated_at = now(), updated_by = r.username where id = p_id;
end $$;

create or replace function public.chiho_users_list(p_token uuid)
returns json language plpgsql security definer set search_path to 'public','extensions' as $$
begin
  perform chiho_auth(p_token, true);
  return coalesce((select json_agg(json_build_object('user',username,'role',role) order by role, username) from chiho_users), '[]'::json);
end $$;

create or replace function public.chiho_user_save(p_token uuid, p_user text, p_pw text, p_role text)
returns void language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users; u text := lower(trim(p_user));
begin
  r := chiho_auth(p_token, true);
  if u = '' or p_role not in ('staff','admin') then raise exception 'bad_input'; end if;
  if u = r.username and p_role <> 'admin' then raise exception 'cannot_demote_self'; end if;
  if exists(select 1 from chiho_users where username = u) then
    update chiho_users set role = p_role,
      pw_hash = case when coalesce(p_pw,'') = '' then pw_hash else crypt(p_pw, gen_salt('bf')) end
    where username = u;
  else
    if coalesce(p_pw,'') = '' then raise exception 'password_required'; end if;
    insert into chiho_users(username, pw_hash, role) values (u, crypt(p_pw, gen_salt('bf')), p_role);
  end if;
end $$;

create or replace function public.chiho_user_delete(p_token uuid, p_user text)
returns void language plpgsql security definer set search_path to 'public','extensions' as $$
declare r chiho_users;
begin
  r := chiho_auth(p_token, true);
  if lower(p_user) = r.username then raise exception 'cannot_delete_self'; end if;
  delete from chiho_users where username = lower(p_user);
end $$;

revoke execute on function public.chiho_login(text,text), public.chiho_logout(uuid), public.chiho_whoami(uuid),
  public.chiho_menus_list(uuid), public.chiho_page_get(uuid,text,int), public.chiho_menu_save(uuid,json),
  public.chiho_menu_delete(uuid,text), public.chiho_page_put(uuid,text,int,text), public.chiho_pages_done(uuid,text,int,text),
  public.chiho_users_list(uuid), public.chiho_user_save(uuid,text,text,text), public.chiho_user_delete(uuid,text) from public;
grant execute on function public.chiho_login(text,text), public.chiho_logout(uuid), public.chiho_whoami(uuid),
  public.chiho_menus_list(uuid), public.chiho_page_get(uuid,text,int), public.chiho_menu_save(uuid,json),
  public.chiho_menu_delete(uuid,text), public.chiho_page_put(uuid,text,int,text), public.chiho_pages_done(uuid,text,int,text),
  public.chiho_users_list(uuid), public.chiho_user_save(uuid,text,text,text), public.chiho_user_delete(uuid,text) to anon, authenticated;

-- Logins: staff "chiho" and admin "elle". Staff password was typed as "Welcoem1" in the request; Welcome1 is assumed. Change in the app (จัดการ > ผู้ใช้).
insert into public.chiho_users(username, pw_hash, role) values
  ('chiho', extensions.crypt('Welcome1', extensions.gen_salt('bf')), 'staff'),
  ('elle',  extensions.crypt('Welcome1', extensions.gen_salt('bf')), 'admin')
on conflict (username) do nothing;
