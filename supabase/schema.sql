-- Enable pgcrypto extension for gen_random_uuid()
create extension if not exists pgcrypto;

-- Base Tables

create table if not exists researcly_waitlist (
  id uuid default gen_random_uuid() primary key,
  email text not null unique,
  created_at timestamptz default now()
);

create table if not exists researcly_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar_url text,
  plan text not null default 'free',
  stripe_customer_id text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists researcly_api_keys (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade,
  name text not null,
  key_hash text not null,
  prefix text not null,
  last_used_at timestamptz,
  created_at timestamptz default now()
);

create table if not exists researcly_page_views (
  id uuid default gen_random_uuid() primary key,
  page text not null,
  referrer text,
  user_agent text,
  country text,
  created_at timestamptz default now()
);

-- Product-specific tables

create table if not exists researcly_competitors (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade,
  name text not null,
  industry text not null,
  website text,
  market_position text not null,
  product_focus text not null,
  status text not null,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists researcly_trends (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade,
  title text not null,
  category text not null,
  description text not null,
  impact_level text not null,
  status text not null,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Row Level Security (RLS) Enable

alter table researcly_waitlist enable row level security;
alter table researcly_profiles enable row level security;
alter table researcly_api_keys enable row level security;
alter table researcly_page_views enable row level security;
alter table researcly_competitors enable row level security;
alter table researcly_trends enable row level security;

-- RLS Policies

-- researcly_waitlist: allow public INSERT and SELECT
create policy "Allow insert for all on waitlist" on researcly_waitlist for insert with check (true);
create policy "Allow select for all on waitlist" on researcly_waitlist for select using (true);

-- researcly_profiles: users can read/update their own profile
create policy "Select own profile" on researcly_profiles for select using (id = auth.uid());
create policy "Update own profile" on researcly_profiles for update using (id = auth.uid()) with check (id = auth.uid());

-- researcly_api_keys: users can CRUD their own keys
create policy "Select own api keys" on researcly_api_keys for select using (user_id = auth.uid());
create policy "Insert own api keys" on researcly_api_keys for insert with check (user_id = auth.uid());
create policy "Update own api keys" on researcly_api_keys for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Delete own api keys" on researcly_api_keys for delete using (user_id = auth.uid());

-- researcly_page_views: allow public insert and select (for analytics)
create policy "Allow insert for all on page_views" on researcly_page_views for insert with check (true);
create policy "Allow select for all on page_views" on researcly_page_views for select using (true);

-- researcly_competitors: users can CRUD their own rows
create policy "Select own competitors" on researcly_competitors for select using (user_id = auth.uid());
create policy "Insert own competitors" on researcly_competitors for insert with check (user_id = auth.uid());
create policy "Update own competitors" on researcly_competitors for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Delete own competitors" on researcly_competitors for delete using (user_id = auth.uid());

-- researcly_trends: users can CRUD their own rows
create policy "Select own trends" on researcly_trends for select using (user_id = auth.uid());
create policy "Insert own trends" on researcly_trends for insert with check (user_id = auth.uid());
create policy "Update own trends" on researcly_trends for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "Delete own trends" on researcly_trends for delete using (user_id = auth.uid());

-- Enable RLS on all tables
alter table researcly_waitlist enable row level security;
alter table researcly_profiles enable row level security;
alter table researcly_api_keys enable row level security;
alter table researcly_page_views enable row level security;
alter table researcly_competitors enable row level security;
alter table researcly_trends enable row level security;

-- Triggers for auto-update updated_at column on update

create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

-- Attach trigger to tables with updated_at

drop trigger if exists trg_update_updated_at_profiles on researcly_profiles;
create trigger trg_update_updated_at_profiles
before update on researcly_profiles
for each row execute procedure update_updated_at_column();

drop trigger if exists trg_update_updated_at_competitors on researcly_competitors;
create trigger trg_update_updated_at_competitors
before update on researcly_competitors
for each row execute procedure update_updated_at_column();

drop trigger if exists trg_update_updated_at_trends on researcly_trends;
create trigger trg_update_updated_at_trends
before update on researcly_trends
for each row execute procedure update_updated_at_column();

-- Trigger to auto-create researcly_profiles on auth.user signup

create or replace function researcly_create_profile()
returns trigger as $$
begin
  insert into researcly_profiles (id, created_at, updated_at)
  values (new.id, now(), now())
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure researcly_create_profile();

-- Indexes

create index if not exists idx_researcly_waitlist_email on researcly_waitlist(email);

create index if not exists idx_researcly_competitors_user_id on researcly_competitors(user_id);
create index if not exists idx_researcly_competitors_created_at on researcly_competitors(created_at);

create index if not exists idx_researcly_trends_user_id on researcly_trends(user_id);
create index if not exists idx_researcly_trends_created_at on researcly_trends(created_at);