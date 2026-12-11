-- Migração v13: painel IPTV — Color Play e Nova Play na lista de aplicativos modelo.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7/v8.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - Color Play entra como modelo padrão, COM banner automático,
--   Downloader 4331254, link https://is.gd/KIHwNB.
-- - Nova Play entra como modelo padrão, COM banner automático,
--   Downloader 1126373, link https://is.gd/aRi8Z9.
-- - Admin vê só modelos padrão; revendedor só os liberados para ele.
-- - NÃO mexe em iptv_resolve_login, créditos/planos; sem limite de
--   cliente final continua valendo.

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'color-play', 'Color Play', '#ec4899', true, '4331254', 'https://is.gd/KIHwNB'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'nova-play', 'Nova Play', '#06b6d4', true, '1126373', 'https://is.gd/aRi8Z9'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), '4331254'),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/KIHwNB'),
    banner_enabled = true
where slug = 'color-play';

update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), '1126373'),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/aRi8Z9'),
    banner_enabled = true
where slug = 'nova-play';

select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug in ('color-play', 'nova-play')
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
