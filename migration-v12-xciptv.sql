-- Migração v12: painel IPTV — XCIPTV na lista de aplicativos modelo.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7/v8.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - XCIPTV entra como modelo padrão, SEM banner automático, cor azul,
--   Downloader 5855590, link https://is.gd/uMLttN.
-- - Admin vê só modelos padrão; revendedor só os liberados para ele.
-- - NÃO mexe em iptv_resolve_login, créditos/planos; sem limite de
--   cliente final continua valendo.

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'xciptv', 'XCIPTV', '#1d4ed8', false, '5855590', 'https://is.gd/uMLttN'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), '5855590'),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/uMLttN'),
    banner_enabled = false
where slug = 'xciptv';

select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug = 'xciptv'
  group by slug, name, banner_enabled, downloader_code, download_url;
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
