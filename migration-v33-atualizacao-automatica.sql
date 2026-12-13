-- Migracao v33: links novos com atualizacao automatica (aviso de versao
-- nova ao abrir) em todos os modelos. Projeto Supabase norte-tv-iptv.
-- Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/ySTzf7' where slug = 'norte-tv';
update public.iptv_apps set download_url = 'https://is.gd/Pd1NO1' where slug = 'ntv-futebol';
update public.iptv_apps set download_url = 'https://is.gd/AlkkSF' where slug = 'ibo';
update public.iptv_apps set download_url = 'https://is.gd/GA47ox' where slug = 'smart-player';
update public.iptv_apps set download_url = 'https://is.gd/iP7e3V' where slug = 'vu-player-pro';
update public.iptv_apps set download_url = 'https://is.gd/BUw4kt' where slug = 'xciptv';
update public.iptv_apps set download_url = 'https://is.gd/7Oj7ww' where slug = 'color-play';
update public.iptv_apps set download_url = 'https://is.gd/SgVjf8' where slug = 'nova-play';
update public.iptv_apps set download_url = 'https://is.gd/9dR7Ux' where slug = 'kids-player';
update public.iptv_apps set download_url = 'https://is.gd/LT3vy6' where slug = 'norte-player';
update public.iptv_apps set download_url = 'https://is.gd/k2N3aW' where slug = 'anime-play';
