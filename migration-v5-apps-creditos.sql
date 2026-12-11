-- Migração v5: painel IPTV — APLICATIVOS com logo separada + CRÉDITOS,
-- PLANO (mensal/vitalício) e APPS LIBERADOS da revenda.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - SEM LIMITE de cliente final: nenhum teto de clientes por revendedor.
--   Créditos são só controle do admin e NUNCA travam cadastro de cliente.
-- - Revenda VITALÍCIA: plano 'vitalicio' = vende uma vez, sem mensalidade,
--   não vence e não consome crédito por mês. Padrão: 'mensal'.
-- - Cada aplicativo tem logo própria separada (iptv_apps): trocar a logo
--   de um app não mexe nos outros.
-- - NÃO mexe em iptv_resolve_login: o login dos clientes continua igual.

-- =====================================================================
-- 1) public.iptv_apps — aplicativos de um revendedor (logo por app).
-- =====================================================================
create table if not exists public.iptv_apps (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.iptv_resellers(user_id) on delete cascade,
  slug text not null check (length(trim(slug)) > 0),
  name text not null check (length(trim(name)) > 0),
  logo_url text,
  color text,
  banner_enabled boolean not null default true,
  dns_ids jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.iptv_apps enable row level security;

create unique index if not exists iptv_apps_owner_slug_unique
  on public.iptv_apps (owner_id, slug);
create index if not exists iptv_apps_owner_idx
  on public.iptv_apps (owner_id);

drop trigger if exists trg_iptv_apps_updated on public.iptv_apps;
create trigger trg_iptv_apps_updated
  before update on public.iptv_apps
  for each row execute function public.iptv_touch_updated_at();

-- RLS: só o dono gerencia os próprios aplicativos.
drop policy if exists "dono gerencia os proprios aplicativos" on public.iptv_apps;
create policy "dono gerencia os proprios aplicativos" on public.iptv_apps for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

grant select, insert, update, delete on public.iptv_apps to authenticated;

-- Aplicativos iniciais para quem já é revendedor (só cria se não existir).
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, logo_url)
select r.user_id, 'norte-tv', coalesce(nullif(trim(r.app_name), ''), 'Norte TV'), '#d4a017', true, r.logo_url
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled)
select r.user_id, 'ntv-futebol', 'NTv Futebol', '#22c55e', true
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled)
select r.user_id, 'cinemax-tv', 'Cinemax TV', '#e5b80b', false
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

-- =====================================================================
-- 2) Revenda: créditos, plano (mensal/vitalicio) e apps liberados.
--    Sem limite de clientes: nada aqui limita iptv_clients.
-- =====================================================================
alter table public.iptv_resellers
  add column if not exists creditos integer not null default 0;
alter table public.iptv_resellers
  add column if not exists plano text not null default 'mensal';
alter table public.iptv_resellers
  add column if not exists apps_liberados jsonb not null default '[]'::jsonb;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'iptv_resellers_creditos_check' and conrelid = 'public.iptv_resellers'::regclass) then
    alter table public.iptv_resellers
      add constraint iptv_resellers_creditos_check check (creditos >= 0);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'iptv_resellers_plano_check' and conrelid = 'public.iptv_resellers'::regclass) then
    alter table public.iptv_resellers
      add constraint iptv_resellers_plano_check check (plano in ('mensal', 'vitalicio'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'iptv_resellers_apps_liberados_check' and conrelid = 'public.iptv_resellers'::regclass) then
    alter table public.iptv_resellers
      add constraint iptv_resellers_apps_liberados_check check (jsonb_typeof(apps_liberados) = 'array');
  end if;
end $$;

-- =====================================================================
-- 3) RLS: o revendedor NÃO muda o próprio blocked, créditos, plano nem
--    apps liberados (só o admin). Mantém a pegadinha do Postgres:
--    WITH CHECK do admin continua restrito ao admin.
-- =====================================================================
drop policy if exists "revendedor atualiza o proprio painel" on public.iptv_resellers;
create policy "revendedor atualiza o proprio painel" on public.iptv_resellers for update
  using (auth.uid() = user_id)
  with check (
    auth.uid() = user_id
    and blocked = (select r.blocked from public.iptv_resellers r where r.user_id = iptv_resellers.user_id)
    and creditos = (select r.creditos from public.iptv_resellers r where r.user_id = iptv_resellers.user_id)
    and plano = (select r.plano from public.iptv_resellers r where r.user_id = iptv_resellers.user_id)
    and apps_liberados = (select r.apps_liberados from public.iptv_resellers r where r.user_id = iptv_resellers.user_id)
  );

-- =====================================================================
-- 4) Conferência (rodar e olhar o resultado).
-- =====================================================================
select count(*) as total_iptv_apps from public.iptv_apps;
select plano, count(*) as revendedores from public.iptv_resellers group by plano;
select column_name from information_schema.columns
  where table_schema = 'public' and table_name = 'iptv_resellers'
    and column_name in ('creditos', 'plano', 'apps_liberados')
  order by column_name;
select policyname, cmd from pg_policies
  where tablename in ('iptv_apps', 'iptv_resellers')
  order by tablename, policyname;
