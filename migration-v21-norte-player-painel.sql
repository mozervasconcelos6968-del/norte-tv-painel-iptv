-- Migração v21: painel IPTV — Norte Player VIA PAINEL.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no
-- SQL Editor. Idempotente. Inclui as colunas da v18/v19 (whatsapp,
-- model_slug) caso ainda não tenham sido aplicadas.
--
-- REGRAS (dono, 2026-12-13): "Faça ele via painel" — Norte Player
-- igual aos outros aplicativos: cliente final entra só com usuário
-- e senha; a DNS vem do painel pelo código do aplicativo + login;
-- logo, cor e WhatsApp editáveis no painel pelo Admin/revendedor.
-- A senha NÃO vem do painel: é validada ao vivo contra o Xtream.
-- NÃO mexe em iptv_resolve_login (apps antigos continuam iguais),
-- créditos/planos; sem limite de cliente final continua valendo.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

-- Norte Player na lista de modelos, com banner de Jogos do Dia ligado.
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player', 'Norte Player', '#0a1c56', true, '', ''
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set banner_enabled = true, download_url = 'https://is.gd/dnVJVP' where slug = 'norte-player';

-- =====================================================================
-- 1) iptv_app_config(p_code): marca do aplicativo pelo código gravado
--    nele (nome, logo, cor, banner, WhatsApp) para a tela de login.
--    Código de modelo: só a linha do administrador. Código vendido
--    (único): a linha dele. Nenhum dado de cliente/DNS vaza aqui.
-- =====================================================================
create or replace function public.iptv_app_config(p_code text)
returns table (
  app_name text, logo_url text, color text,
  banner_enabled boolean, whatsapp text
)
language sql
security definer
stable
set search_path = public
as $$
  select a.name, a.logo_url, a.color, a.banner_enabled,
         nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

-- =====================================================================
-- 2) iptv_resolve_app_login(p_code, p_login): resolve o login do
--    cliente NESTE aplicativo. DNS: a do cliente (dns_id); senão a
--    primeira DNS marcada no aplicativo (dns_ids); senão a DNS
--    padrão do revendedor. Marca: nome/logo/cor/banner/WhatsApp da
--    linha do aplicativo (modelo do revendedor ou vendido dele);
--    sem linha do app, cai para a marca do revendedor.
--    App vendido de outro revendedor não resolve login alheio.
-- =====================================================================
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (
  found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean
)
language sql
security definer
stable
set search_path = public
as $$
  select
    true,
    r.user_id,
    c.name,
    coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name),
    coalesce(a.logo_url, r.logo_url),
    a.color,
    coalesce(a.banner_enabled, true),
    nullif(trim(coalesce(a.whatsapp, '')), ''),
    r.theme_id,
    r.theme_colors,
    (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a
    on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code, '')))
  left join lateral (
    select dd.dns
    from public.iptv_dns dd
    where dd.reseller_id = r.user_id
      and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0)
    limit 1
  ) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login, '')))
    and (
      -- modelo: qualquer revendedor com esse modelo liberado resolve
      lower(trim(coalesce(p_code, ''))) in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      -- vendido: só resolve se o aplicativo é do revendedor do cliente
      or a.id is not null
    )
  limit 1;
$$;

revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

-- WhatsApp pelo código (v18/v19), garantido aqui também.
create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql
security definer
stable
set search_path = public
as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Conferência.
select slug, name, banner_enabled, count(*) as linhas
  from public.iptv_apps where slug = 'norte-player'
  group by slug, name, banner_enabled;
select proname from pg_proc
  where proname in ('iptv_app_config', 'iptv_resolve_app_login', 'iptv_app_whatsapp');
select * from public.iptv_app_config('norte-player');
