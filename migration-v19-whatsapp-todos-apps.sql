-- Migração v19: painel IPTV — WhatsApp na tela de login de TODOS os
-- aplicativos (Norte TV, NTv Futebol, IBO, Norte Player e demais
-- modelos/vendidos) + links/Downloader novos do Norte TV v1.2.6,
-- NTv Futebol v1.0.3 e IBO v1.0.1.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no
-- SQL Editor. Idempotente: pode rodar mais de uma vez sem erro.
-- Inclui a v18 (colunas whatsapp/model_slug + RPC), que ainda não
-- tinha sido aplicada no servidor — rodar só esta v19 resolve as duas.
--
-- REGRAS (dono, 2026-12-12):
-- - Na tela de login de cada app aparece o botão verde "Contate o
--   revendedor para obter seu acesso" com o WhatsApp configurado
--   NESTE aplicativo no painel.
-- - Admin edita o dele e o de qualquer aplicativo; revendedor edita
--   só os aplicativos dele (lista dele no painel + RLS da v7).
-- - App do dono (código do modelo): mostra o número configurado na
--   linha do administrador; sem configuração, o app usa o número do
--   dono embutido.
-- - App vendido (código único): mostra só o número do revendedor
--   configurado; sem configuração, só o texto, sem número — nunca o
--   número do dono.
-- - NÃO mexe em iptv_resolve_login, créditos/planos nem DNS.

-- =====================================================================
-- 1) Colunas (v18): whatsapp do revendedor neste app e model_slug.
-- =====================================================================
alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

-- =====================================================================
-- 2) Norte Player na lista de modelos (v18), se ainda não existir.
-- =====================================================================
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player', 'Norte Player', '#0a1c56', false, '', 'https://is.gd/f65Jyp'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

-- =====================================================================
-- 3) Leitura pública do WhatsApp pelo código gravado no app.
--    - Código de modelo (app do dono): devolve só a linha do
--      administrador, nunca a de um revendedor.
--    - Código de aplicativo vendido (único): devolve o WhatsApp da
--      linha dele (null se o revendedor não configurou).
--    Só devolve o número; nenhum outro dado do painel vaza.
-- =====================================================================
create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql
security definer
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

-- =====================================================================
-- 4) Links/Downloader novos (preenchidos na publicação dos APKs).
-- =====================================================================
-- Links novos conferidos abrindo sem login (2026-12-12). Os códigos
-- Downloader novos dependem do captcha do go.aftvnews.com (gerar no
-- navegador e trocar aqui/no painel): por enquanto os códigos
-- antigos continuam registrados.
update public.iptv_apps set download_url = 'https://is.gd/JFVq7C' where slug = 'norte-tv';
update public.iptv_apps set download_url = 'https://is.gd/qxGWQ7' where slug = 'ntv-futebol';
update public.iptv_apps set download_url = 'https://is.gd/YUc7fm' where slug = 'ibo';

-- =====================================================================
-- 5) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug in ('norte-tv', 'ntv-futebol', 'ibo', 'norte-player')
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select column_name, data_type from information_schema.columns
  where table_schema = 'public' and table_name = 'iptv_apps'
    and column_name in ('whatsapp', 'model_slug')
  order by column_name;
select * from public.iptv_app_whatsapp('norte-tv');
select * from public.iptv_app_whatsapp('ntv-futebol');
select * from public.iptv_app_whatsapp('ibo');
