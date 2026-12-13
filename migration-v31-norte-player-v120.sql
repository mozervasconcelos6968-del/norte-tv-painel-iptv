-- Migração v31: Norte Player v1.2.0 (interface igual ao PC) no painel.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/BLcggu' where slug = 'norte-player';
