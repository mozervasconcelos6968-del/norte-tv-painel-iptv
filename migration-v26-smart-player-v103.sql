-- Migração v26: painel IPTV — Smart Player v1.0.3 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.3 corrige o crash ao abrir Canais/Filmes/Séries (HeaderBar sem
-- styles) e o CONCLUÍDO do teclado disparando o login.
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 3200612 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/KQMWtt' where slug = 'smart-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'smart-player';
