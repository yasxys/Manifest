-- =====================================================================
-- Manifest: tabelas, Row Level Security e funções para o Supabase
-- Execute este arquivo inteiro no SQL Editor do Supabase (pode rodar de novo sem problemas).
-- =====================================================================

-- Atualiza updated_at automaticamente
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end $$;

-- 1) Perfil (uma linha por usuário; id = id do usuário em auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '',
  photo text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2) Afirmações: favoritas, lidas, rotina diária e afirmações criadas pelo usuário
create table if not exists public.affirmations (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  text text not null default '',
  category text not null default '',
  is_custom boolean not null default false,
  is_favorite boolean not null default false,
  is_read boolean not null default false,
  in_routine boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 3) Diário (inclui Cartas ao Universo: kind = 'carta')
create table if not exists public.diary_entries (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  title text not null default '',
  body text not null default '',
  kind text not null default '',
  entry_date date not null default current_date,
  updated_ms bigint not null default 0,
  is_favorite boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 4) Objetivos da aba Minha Realidade
create table if not exists public.goals (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key text not null,
  category_index int not null,
  position int not null default 0,
  text text not null default '',
  done boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

-- 5) Textos e imagens de Minha Realidade (key = 'ideal' ou 'c0'..'c6')
create table if not exists public.reality (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key text not null,
  content text not null default '',
  images jsonb not null default '[]',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

-- 6) Manifestações (desejos)
create table if not exists public.manifestations (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  title text not null default '',
  category text not null default '',
  status text not null default 'a',
  started_on date,
  realized_on date,
  description text not null default '',
  feeling text not null default '',
  affirmation text not null default '',
  images jsonb not null default '[]',
  links jsonb not null default '[]',
  memories jsonb not null default '[]',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 7) Vision boards
create table if not exists public.vision_boards (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  name text not null default '',
  category text not null default '',
  bg text not null default '#F3EEFF',
  items jsonb not null default '[]',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 8) Técnicas de manifestação
create table if not exists public.technique_progress (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  technique_id text not null,
  reps int not null default 0,
  note text not null default '',
  is_favorite boolean not null default false,
  is_done boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, technique_id)
);

-- 9) Histórico e progresso: dias de atividade e humor do dia
create table if not exists public.activity_days (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  day date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

create table if not exists public.mood_logs (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  day date not null,
  moods jsonb not null default '[]',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

-- 10) Autoconceito (respostas e características)
create table if not exists public.self_concept (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key text not null,
  value jsonb not null default 'null',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

-- ---------------------------------------------------------------------
-- Row Level Security: cada pessoa só vê, cria, edita e exclui as próprias linhas
-- ---------------------------------------------------------------------
do $$
declare
  t text;
  c text;
begin
  foreach t in array array['profiles','affirmations','diary_entries','goals','reality',
    'manifestations','vision_boards','technique_progress','activity_days','mood_logs','self_concept']
  loop
    c := case when t = 'profiles' then 'id' else 'user_id' end;

    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);

    execute format('drop trigger if exists trg_updated_at on public.%I', t);
    execute format('create trigger trg_updated_at before update on public.%I
                    for each row execute function public.set_updated_at()', t);

    execute format('drop policy if exists "own select" on public.%I', t);
    execute format('create policy "own select" on public.%I for select to authenticated
                    using (%I = (select auth.uid()))', t, c);

    execute format('drop policy if exists "own insert" on public.%I', t);
    execute format('create policy "own insert" on public.%I for insert to authenticated
                    with check (%I = (select auth.uid()))', t, c);

    execute format('drop policy if exists "own update" on public.%I', t);
    execute format('create policy "own update" on public.%I for update to authenticated
                    using (%I = (select auth.uid())) with check (%I = (select auth.uid()))', t, c, c);

    execute format('drop policy if exists "own delete" on public.%I', t);
    execute format('create policy "own delete" on public.%I for delete to authenticated
                    using (%I = (select auth.uid()))', t, c);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- Cria o perfil automaticamente quando alguém se cadastra (usa o nome informado)
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'name', ''))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- "Excluir conta": apaga o usuário logado (e, em cascata, todos os dados dele)
-- ---------------------------------------------------------------------
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = '' as $$
begin
  delete from auth.users where id = (select auth.uid());
end $$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
