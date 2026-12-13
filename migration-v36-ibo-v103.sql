-- Migracao v36: IBO v1.0.3 (nome exibido e icone IBO, sem marca Norte TV,
-- link https://is.gd/qBG7XB). Projeto Supabase norte-tv-iptv.
-- Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/qBG7XB', name = 'IBO' where slug = 'ibo';
select slug, name, download_url from public.iptv_apps where slug = 'ibo';
