-- Migração v23: painel IPTV — Smart Player v1.0.2 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.2 corrige o login que travava depois de digitar a senha e
-- apertar ENTRAR (limite de tempo, etapas na tela, erro amigável).
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 3200612 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/pbQ0jg' where slug = 'smart-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'smart-player';
