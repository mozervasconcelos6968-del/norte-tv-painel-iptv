-- Migracao v34: Norte Player v1.2.2 (corrige crash ao sair e entrar de novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/Qf6CRk' where slug = 'norte-player';
