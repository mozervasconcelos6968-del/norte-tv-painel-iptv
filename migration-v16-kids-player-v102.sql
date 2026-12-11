-- Migração v16: painel IPTV — Kids Player v1.0.2 (clique/spinner corrigidos).
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente. Código Downloader novo ainda será gerado (fica vazio até lá,
-- para não baixar a v1.0.1 antiga pelo código 8826704).

update public.iptv_apps
set download_url = 'https://is.gd/tBUFuj',
    downloader_code = ''
where slug = 'kids-player';

select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'kids-player';
