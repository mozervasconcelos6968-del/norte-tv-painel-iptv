-- Migração v9: painel IPTV — remover o CINEMAX TV da lista de aplicativos.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro.
--
-- REGRA (Norte TV, 2026-12-11): "E lá app remova o Cinemax".
-- - Apaga as linhas slug='cinemax-tv' de iptv_apps.
-- - Remove 'cinemax-tv' (e o nome antigo 'Cinemax TV') de apps_liberados.
-- - NÃO mexe em iptv_resolve_login, outros aplicativos, créditos/planos;
--   sem limite de cliente final continua valendo.

-- 1) Tira o Cinemax das liberações dos revendedores.
update public.iptv_resellers r
set apps_liberados = coalesce((
  select jsonb_agg(v)
  from jsonb_array_elements_text(coalesce(r.apps_liberados, '[]'::jsonb)) as v
  where lower(trim(v)) not in ('cinemax-tv', 'cinemax tv')
), '[]'::jsonb)
where jsonb_typeof(coalesce(r.apps_liberados, '[]'::jsonb)) = 'array'
  and exists (
    select 1
    from jsonb_array_elements_text(coalesce(r.apps_liberados, '[]'::jsonb)) as v
    where lower(trim(v)) in ('cinemax-tv', 'cinemax tv')
  );

-- 2) Apaga o aplicativo Cinemax TV cadastrado.
delete from public.iptv_apps
where slug = 'cinemax-tv';

-- 3) Conferência (rodar e olhar o resultado): os dois têm que dar 0.
select count(*) as linhas_cinemax_em_iptv_apps
  from public.iptv_apps
  where slug = 'cinemax-tv';
select count(*) as revendedores_com_cinemax_liberado
  from public.iptv_resellers r
  where exists (
    select 1
    from jsonb_array_elements_text(coalesce(r.apps_liberados, '[]'::jsonb)) as v
    where lower(trim(v)) in ('cinemax-tv', 'cinemax tv')
  );
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
