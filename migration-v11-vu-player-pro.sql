-- Migração v11: painel IPTV — VU PLAYER PRO na lista de aplicativos modelo.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7/v8.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - VU Player Pro é modelo padrão, COM banner automático, DNS pelo painel.
-- - Downloader 8193556, link https://is.gd/4QMSIf.
-- - Revendedor só vê o app quando o admin liberar (apps_liberados).
-- - NÃO mexe em iptv_resolve_login, créditos/planos; sem limite de cliente.

-- =====================================================================
-- 1) Semeia vu-player-pro para quem já é revendedor (só cria se não
--    existir; a linha só fica visível quando o admin liberar o app).
-- =====================================================================
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'vu-player-pro', 'VU Player Pro', '#7c3aed', true, '8193556', 'https://is.gd/4QMSIf'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

-- =====================================================================
-- 2) Pré-preenche Downloader/link/banner onde estiver vazio (não
--    sobrescreve o que o admin já tiver colocado).
-- =====================================================================
update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), '8193556'),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/4QMSIf'),
    banner_enabled = true
where slug = 'vu-player-pro';

-- =====================================================================
-- 3) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug = 'vu-player-pro'
  group by slug, name, banner_enabled, downloader_code, download_url;
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
