-- SwapSchool database setup. Run once in Supabase: SQL Editor > New query > Run.

create extension if not exists pgcrypto with schema extensions;

-- Public listing data
create table if not exists public.items (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (char_length(title) between 1 and 60),
  cat         text not null,
  cond        text not null,
  type        text not null check (type in ('give','swap')),
  description text not null check (char_length(description) between 1 and 400),
  owner       text not null check (char_length(owner) between 1 and 40),
  sec         text not null check (char_length(sec) between 1 and 30),
  photo       text,
  status      text not null default 'open' check (status in ('open','claimed','hidden')),
  reports     int  not null default 0,
  created_at  timestamptz not null default now()
);

-- Private data: contact details and PIN hash. Nobody can read this table directly.
create table if not exists public.item_private (
  item_id  uuid primary key references public.items(id) on delete cascade,
  contact  text not null check (char_length(contact) between 1 and 80),
  pin_hash text not null
);

alter table public.items        enable row level security;
alter table public.item_private enable row level security;

-- Students may only READ visible listings. All writes go through the functions below.
drop policy if exists "read visible items" on public.items;
create policy "read visible items" on public.items
  for select to anon, authenticated using (status in ('open','claimed'));

-- Post an item
create or replace function public.post_item(
  p_title text, p_cat text, p_cond text, p_type text, p_description text,
  p_owner text, p_sec text, p_contact text, p_pin text, p_photo text
) returns uuid
language plpgsql security definer set search_path = public, extensions as $$
declare new_id uuid;
begin
  if p_pin !~ '^\d{4}$' then raise exception 'PIN must be 4 digits'; end if;
  if p_type not in ('give','swap') then raise exception 'Invalid type'; end if;
  if p_photo is not null and p_photo not like '%/storage/v1/object/public/item-photos/%' then
    raise exception 'Invalid photo'; end if;
  insert into items(title,cat,cond,type,description,owner,sec,photo)
    values (trim(p_title),p_cat,p_cond,p_type,trim(p_description),trim(p_owner),trim(p_sec),p_photo)
    returning id into new_id;
  insert into item_private(item_id,contact,pin_hash)
    values (new_id, trim(p_contact), crypt(p_pin, gen_salt('bf')));
  return new_id;
end $$;

-- Reveal contact only when someone presses "Request this item"
create or replace function public.get_contact(p_id uuid) returns text
language sql security definer set search_path = public as $$
  select p.contact from item_private p join items i on i.id = p.item_id
  where p.item_id = p_id and i.status = 'open';
$$;

-- Owner actions (PIN checked on the server)
create or replace function public.claim_item(p_id uuid, p_pin text) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
begin
  update items set status = 'claimed'
   where id = p_id and exists (select 1 from item_private
         where item_id = p_id and pin_hash = crypt(p_pin, pin_hash));
  return found;
end $$;

create or replace function public.delete_item(p_id uuid, p_pin text) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
begin
  delete from items
   where id = p_id and exists (select 1 from item_private
         where item_id = p_id and pin_hash = crypt(p_pin, pin_hash));
  return found;
end $$;

-- Reports: 3 reports automatically hide a post until a moderator reviews it
create or replace function public.report_item(p_id uuid) returns void
language sql security definer set search_path = public as $$
  update items set reports = reports + 1,
         status = case when reports + 1 >= 3 then 'hidden' else status end
   where id = p_id and status in ('open','claimed');
$$;

-- Photo storage: public bucket, JPEG only, max 500 KB per file
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('item-photos','item-photos', true, 512000, array['image/jpeg'])
on conflict (id) do nothing;

drop policy if exists "upload item photos" on storage.objects;
create policy "upload item photos" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'item-photos');
