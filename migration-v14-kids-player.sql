-- Migração v14: painel IPTV — Kids Player na lista de aplicativos modelo.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7/v8.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - Kids Player entra como modelo padrão, COM banner automático,
--   Downloader 5565601, link https://is.gd/EqtY8c.
-- - Admin vê só modelos padrão; revendedor só os liberados para ele.
-- - NÃO mexe em iptv_resolve_login, créditos/planos; sem limite de
--   cliente final continua valendo.

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'kids-player', 'Kids Player', '#f59e0b', true, '5565601', 'https://is.gd/EqtY8c'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), '5565601'),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/EqtY8c'),
    banner_enabled = true
where slug = 'kids-player';

select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug = 'kids-player'
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
