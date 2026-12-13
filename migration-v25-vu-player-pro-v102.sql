-- Migracao v25: VU Player Pro v1.0.2 (Concluir do teclado nao dispara login).
update public.iptv_apps set download_url = 'https://is.gd/C8LoCp' where slug = 'vu-player-pro';
