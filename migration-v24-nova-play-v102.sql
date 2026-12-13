-- Migracao v24: Nova Play v1.0.2 (Concluir do teclado nao dispara login).
update public.iptv_apps set download_url = 'https://is.gd/c7QWi5' where slug = 'nova-play';
