-- Migração v8: painel IPTV — código DOWNLOADER e LINK DE DOWNLOAD
-- por aplicativo (aparecem no cartão do app, para baixar direto).
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - Na tela Aplicativos, cada app mostra código de identificação,
--   código Downloader e link de download direto (com copiar/baixar).
-- - Admin preenche Downloader/link ao cadastrar aplicativo vendido ou
--   editando o aplicativo; revendedor vê os do app liberado dele.
-- - NÃO mexe em iptv_resolve_login, apps liberados, créditos/planos;
--   sem limite de cliente final continua valendo.

-- =====================================================================
-- 1) Colunas novas em iptv_apps (só cria se não existirem).
-- =====================================================================
alter table public.iptv_apps
  add column if not exists download_url text,
  add column if not exists downloader_code text;

-- =====================================================================
-- 2) Pré-preenche os modelos padrão já conhecidos, só onde estiver
--    vazio (não sobrescreve o que o admin já tiver colocado).
-- =====================================================================
update public.iptv_apps set downloader_code = '2582482', download_url = 'https://is.gd/WuHEX5'
  where slug = 'norte-tv'
    and (downloader_code is null or trim(downloader_code) = '')
    and (download_url is null or trim(download_url) = '');

update public.iptv_apps set downloader_code = '5185416', download_url = 'https://is.gd/aNrz4I'
  where slug = 'ntv-futebol'
    and (downloader_code is null or trim(downloader_code) = '')
    and (download_url is null or trim(download_url) = '');

update public.iptv_apps set downloader_code = '5079999', download_url = 'https://is.gd/8qMsM8'
  where slug = 'cinemax-tv'
    and (downloader_code is null or trim(downloadloader_code) = '')
    and (download_url is null or trim(download_url) = '');

update public.iptv_apps set downloader_code = '1310428', download_url = 'https://is.gd/Jg8kL4'
  where slug = 'ibo'
    and (downloader_code is null or trim(downloader_code) = '')
    and (download_url is null or trim(download_url) = '');

update public.iptv_apps set downloader_code = '3200612', download_url = 'https://is.gd/qkdcxZ'
  where slug = 'smart-player'
    and (downloader_code is null or trim(downloader_code) = '')
    and (download_url is null or trim(download_url) = '');

-- =====================================================================
-- 3) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, name, downloader_code, download_url
  from public.iptv_apps
  order by slug, created_at;
select column_name, data_type from information_schema.columns
  where table_schema = 'public' and table_name = 'iptv_apps'
    and column_name in ('download_url', 'downloader_code')
  order by column_name;
