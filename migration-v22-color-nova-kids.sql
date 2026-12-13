-- Migração v22: painel IPTV — Color Play v1.0.1, Nova Play v1.0.1
-- e Kids Player v1.0.4 (links de download novos).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor depois da v19
-- (WhatsApp de todos os aplicativos). Idempotente.
--
-- Links novos conferidos (2026-12-13), APKs publicados. Os códigos
-- Downloader novos ainda não foram gerados (captcha): os códigos
-- antigos continuam registrados no painel, mas apontam para as
-- versões anteriores (Color Play 4331254 → v1.0.0; Nova Play
-- 1126373 → versão anterior; Kids Player 9070017 → v1.0.3).
-- Gerar os códigos novos no navegador e trocar aqui/no painel.
update public.iptv_apps set download_url = 'https://is.gd/VwYePA' where slug = 'color-play';
update public.iptv_apps set download_url = 'https://is.gd/60Btw1' where slug = 'nova-play';
update public.iptv_apps set download_url = 'https://is.gd/5O1SWe' where slug = 'kids-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug in ('color-play', 'nova-play', 'kids-player')
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select * from public.iptv_app_whatsapp('color-play');
select * from public.iptv_app_whatsapp('nova-play');
select * from public.iptv_app_whatsapp('kids-player');
