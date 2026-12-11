-- Migração v15: painel IPTV — Kids Player v1.0.1 (filtro kids ampliado).
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro.
--
-- - Link de download do modelo kids-player passa a ser o da v1.0.1:
--   https://is.gd/AZh7ZA
-- - O código Downloader antigo (5565601) apontava para a v1.0.0 e foi
--   limpo para não baixar a versão errada; gravar o código novo da
--   v1.0.1 aqui quando ele for criado no aftv.news.
-- - NÃO mexe em iptv_resolve_login, créditos/planos nem liberações.

update public.iptv_apps
set download_url = 'https://is.gd/AZh7ZA',
    downloader_code = ''
where slug = 'kids-player';

select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug = 'kids-player'
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
