-- Migração v30: link do Color Play v1.0.3 no painel.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/okRPgk' where slug = 'color-play';
