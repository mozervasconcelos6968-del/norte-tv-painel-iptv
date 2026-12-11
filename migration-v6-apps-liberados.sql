-- Migração v6: painel IPTV — REVENDEDOR SÓ ACESSA OS APLICATIVOS LIBERADOS.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer a migração v5 aplicada.
--
-- REGRA (Norte TV, 2026-12-11):
-- "os revendas só vão ter acesso aos aplicativos que eles compraram ou eu
--  liberar naquela parte de app"
-- - Revendedor comum só vê/usa (select/insert/update/delete em iptv_apps)
--   os aplicativos cujo slug está em iptv_resellers.apps_liberados dele.
-- - O admin geral vê e gerencia todos os aplicativos (inclusive os dele,
--   mesmo com apps_liberados vazio na própria linha).
-- - Quem libera/revoga é só o admin (a v5 já impede o revendedor de mudar
--   o próprio apps_liberados).
-- - SEM LIMITE de cliente final continua valendo; plano vitalício continua.
-- - NÃO mexe em iptv_resolve_login nem nos clientes finais: o login no app
--   continua igual.

-- =====================================================================
-- 1) Normaliza apps_liberados: nomes antigos ("Norte TV") viram slugs
--    ("norte-tv"). Valores desconhecidos são descartados.
-- =====================================================================
update public.iptv_resellers r
set apps_liberados = coalesce((
  select jsonb_agg(distinct slug)
  from (
    select case lower(trim(v))
             when 'norte-tv' then 'norte-tv'
             when 'norte tv' then 'norte-tv'
             when 'ntv-futebol' then 'ntv-futebol'
             when 'ntv futebol' then 'ntv-futebol'
             when 'ntv futebol — jogos de hoje' then 'ntv-futebol'
             when 'cinemax-tv' then 'cinemax-tv'
             when 'cinemax tv' then 'cinemax-tv'
             else null
           end as slug
    from jsonb_array_elements_text(coalesce(r.apps_liberados, '[]'::jsonb)) as v
  ) t
  where slug is not null
), '[]'::jsonb)
where jsonb_typeof(coalesce(r.apps_liberados, '[]'::jsonb)) = 'array';

-- =====================================================================
-- 2) Função de conferência (security definer para não cair em recursão
--    de RLS ao ler iptv_resellers dentro das políticas de iptv_apps).
-- =====================================================================
create or replace function public.iptv_app_liberado(p_owner uuid, p_slug text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.iptv_resellers r
    where r.user_id = p_owner
      and coalesce(r.apps_liberados, '[]'::jsonb) ? p_slug
  );
$$;

revoke all on function public.iptv_app_liberado(uuid, text) from public;
grant execute on function public.iptv_app_liberado(uuid, text) to authenticated;

-- =====================================================================
-- 3) RLS de iptv_apps: dono + aplicativo liberado (admin passa sempre).
--    Substitui a política única da v5 ("dono gerencia os proprios
--    aplicativos") por políticas separadas por operação, todas com a
--    mesma regra. O WITH CHECK também exige o slug liberado, então o
--    revendedor não consegue trocar o slug de um app liberado por um
--    não liberado, nem criar linha de aplicativo que não comprou.
--    Linhas de aplicativos não liberados continuam existindo (logo
--    guardada), só ficam invisíveis/inacessíveis até o admin liberar.
-- =====================================================================
drop policy if exists "dono gerencia os proprios aplicativos" on public.iptv_apps;
drop policy if exists "ve aplicativos liberados" on public.iptv_apps;
drop policy if exists "cria aplicativos liberados" on public.iptv_apps;
drop policy if exists "edita aplicativos liberados" on public.iptv_apps;
drop policy if exists "exclui aplicativos liberados" on public.iptv_apps;

create policy "ve aplicativos liberados" on public.iptv_apps for select
  using (
    auth.uid() = owner_id
    and (
      lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
      or public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "cria aplicativos liberados" on public.iptv_apps for insert
  with check (
    auth.uid() = owner_id
    and (
      lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
      or public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "edita aplicativos liberados" on public.iptv_apps for update
  using (
    auth.uid() = owner_id
    and (
      lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
      or public.iptv_app_liberado(owner_id, slug)
    )
  )
  with check (
    auth.uid() = owner_id
    and (
      lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
      or public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "exclui aplicativos liberados" on public.iptv_apps for delete
  using (
    auth.uid() = owner_id
    and (
      lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
      or public.iptv_app_liberado(owner_id, slug)
    )
  );

-- =====================================================================
-- 4) Conferência (rodar e olhar o resultado).
-- =====================================================================
select policyname, cmd from pg_policies
  where tablename = 'iptv_apps'
  order by policyname;
select count(*) as revendedores,
       count(*) filter (where jsonb_array_length(coalesce(apps_liberados, '[]'::jsonb)) > 0) as com_apps_liberados
  from public.iptv_resellers;
select count(*) as total_iptv_apps from public.iptv_apps;
