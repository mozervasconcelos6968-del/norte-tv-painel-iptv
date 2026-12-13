-- Migração v27: painel IPTV — Nova Play v1.0.3 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.3: visual novo "cinema pôr-do-sol" (diferente do VU Player Pro)
-- e correção do crash ao abrir Canais/Filmes/Séries.
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 1126373 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/pQhRMW', color = '#ff7a45' where slug = 'nova-play';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'nova-play';
