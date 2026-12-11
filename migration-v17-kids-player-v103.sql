-- Migração v17: painel IPTV — Kids Player v1.0.3 (filtro muito mais
-- rigoroso, só infantil de verdade).
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente. Código Downloader da v1.0.3: 9070017 (substitui o 8419049 da v1.0.2).

update public.iptv_apps
set download_url = 'https://is.gd/LlwdHQ',
    downloader_code = '9070017'
where slug = 'kids-player';

select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'kids-player';
