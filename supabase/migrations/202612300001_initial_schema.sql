-- AVRA Academy: initial centralized data schema
-- Apply in Supabase SQL Editor. No service-role key belongs in the browser.

create extension if not exists pgcrypto;

create table if not exists public.avra_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create schema if not exists private;

create or replace function private.is_avra_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $avra_admin$
  select (select auth.uid()) is not null
     and exists (
       select 1 from public.avra_admins a
       where a.user_id = (select auth.uid())
     );
$avra_admin$;

revoke all on function private.is_avra_admin() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.is_avra_admin() to authenticated;

create table if not exists public.course_leads (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  level text not null check (level in ('Foundation','Professional','Executive')),
  format text not null check (char_length(trim(format)) between 1 and 80),
  status text not null default 'new' check (status in ('new','contacted','confirmed','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.club_applications (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  role text not null check (char_length(trim(role)) between 2 and 160),
  company text,
  city text not null check (char_length(trim(city)) between 2 and 160),
  sector text not null,
  connection text not null,
  languages text not null,
  goal text not null,
  contribution text not null check (char_length(trim(contribution)) between 10 and 3000),
  instagram text,
  phone text,
  status text not null default 'new' check (status in ('new','reviewing','accepted','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  body text not null check (char_length(trim(body)) between 10 and 400),
  consent boolean not null default false,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  approved_at timestamptz
);

create table if not exists public.public_profiles (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 120),
  level text not null check (level in ('Foundation','Professional','Executive')),
  about text not null check (char_length(trim(about)) between 2 and 140),
  instagram text,
  consent boolean not null default false,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  approved_at timestamptz
);

create index if not exists course_leads_created_at_idx on public.course_leads (created_at desc);
create index if not exists club_applications_created_at_idx on public.club_applications (created_at desc);
create index if not exists reviews_public_idx on public.reviews (created_at desc) where status = 'approved' and consent = true;
create index if not exists public_profiles_public_idx on public.public_profiles (created_at desc) where status = 'approved' and consent = true;

alter table public.avra_admins enable row level security;
alter table public.course_leads enable row level security;
alter table public.club_applications enable row level security;
alter table public.reviews enable row level security;
alter table public.public_profiles enable row level security;

drop policy if exists "Admins can read admin list" on public.avra_admins;
create policy "Admins can read admin list" on public.avra_admins
  for select to authenticated using (private.is_avra_admin());

drop policy if exists "Public can submit course leads" on public.course_leads;
create policy "Public can submit course leads" on public.course_leads
  for insert to anon, authenticated with check (
    status = 'new'
    and char_length(trim(name)) between 2 and 120
    and level in ('Foundation','Professional','Executive')
  );

drop policy if exists "Admins manage course leads" on public.course_leads;
create policy "Admins manage course leads" on public.course_leads
  for all to authenticated using (private.is_avra_admin()) with check (private.is_avra_admin());

drop policy if exists "Public can submit club applications" on public.club_applications;
create policy "Public can submit club applications" on public.club_applications
  for insert to anon, authenticated with check (status = 'new');

drop policy if exists "Admins manage club applications" on public.club_applications;
create policy "Admins manage club applications" on public.club_applications
  for all to authenticated using (private.is_avra_admin()) with check (private.is_avra_admin());

drop policy if exists "Public can submit reviews for moderation" on public.reviews;
create policy "Public can submit reviews for moderation" on public.reviews
  for insert to anon, authenticated with check (status = 'pending' and approved_at is null);

drop policy if exists "Public can read approved reviews" on public.reviews;
create policy "Public can read approved reviews" on public.reviews
  for select to anon, authenticated using (status = 'approved' and consent = true);

drop policy if exists "Admins manage reviews" on public.reviews;
create policy "Admins manage reviews" on public.reviews
  for all to authenticated using (private.is_avra_admin()) with check (private.is_avra_admin());

drop policy if exists "Public can submit profiles for moderation" on public.public_profiles;
create policy "Public can submit profiles for moderation" on public.public_profiles
  for insert to anon, authenticated with check (status = 'pending' and approved_at is null);

drop policy if exists "Public can read approved profiles" on public.public_profiles;
create policy "Public can read approved profiles" on public.public_profiles
  for select to anon, authenticated using (status = 'approved' and consent = true);

drop policy if exists "Admins manage profiles" on public.public_profiles;
create policy "Admins manage profiles" on public.public_profiles
  for all to authenticated using (private.is_avra_admin()) with check (private.is_avra_admin());

grant insert on public.course_leads, public.club_applications, public.reviews, public.public_profiles to anon, authenticated;
grant select on public.reviews, public.public_profiles to anon, authenticated;
grant select, update, delete on public.course_leads, public.club_applications, public.reviews, public.public_profiles to authenticated;
grant select on public.avra_admins to authenticated;

comment on table public.course_leads is 'Course enquiries submitted from the AVRA Academy website.';
comment on table public.club_applications is 'Private AVRA Club membership applications; personal data is admin-only.';
comment on table public.reviews is 'Public recommendations; visible only after explicit consent and admin approval.';
comment on table public.public_profiles is 'Public member/student profiles; visible only after consent and admin approval.';
