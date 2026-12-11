-- Migração v7: painel IPTV — IBO e SMART PLAYER na lista de aplicativos
-- + cadastro de APLICATIVO VENDIDO pelo admin (código de identificação).
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5 e v6 aplicadas.
--
-- REGRAS (Norte TV, 2026-12-11):
-- - No painel só entram aplicativos NÃO universais.
-- - Cada venda é um aplicativo próprio no painel, com código de
--   identificação (slug, ex.: ibo-joao) gerado do nome, gravado dentro
--   do app montado; o painel reconhece aplicativo/logo/DNS pelo código.
-- - Ordem: cria o revendedor -> cadastra o aplicativo vendido (nasce o
--   código, já liberado para ele) -> monta o app com o código ->
--   revendedor troca a logo e cadastra as DNS dele.
-- - IBO e Smart Player entram como modelos padrão, SEM banner automático.
-- - Revendedor continua vendo só os aplicativos liberados para ele.
-- - SEM LIMITE de cliente final; créditos/planos intactos.
-- - NÃO mexe em iptv_resolve_login nem nos clientes finais.

-- =====================================================================
-- 1) Normaliza apps_liberados preservando códigos de aplicativos
--    vendidos (slugs próprios, ex.: ibo-joao) e mapeando nomes antigos.
-- =====================================================================
update public.iptv_resellers r
set apps_liberados = coalesce((
  select jsonb_agg(distinct slug)
  from (
    select case lower(trim(v))
             when 'norte tv' then 'norte-tv'
             when 'ntv futebol' then 'ntv-futebol'
             when 'ntv futebol — jogos de hoje' then 'ntv-futebol'
             when 'cinemax tv' then 'cinemax-tv'
             when 'smart player' then 'smart-player'
             else case
                    when lower(trim(v)) ~ '^[a-z0-9]+(-[a-z0-9]+)*$'
                      then lower(trim(v))
                    else null
                  end
           end as slug
    from jsonb_array_elements_text(coalesce(r.apps_liberados, '[]'::jsonb)) as v
  ) t
  where slug is not null
), '[]'::jsonb)
where jsonb_typeof(coalesce(r.apps_liberados, '[]'::jsonb)) = 'array';

-- =====================================================================
-- 2) Modelos padrão novos para quem já é revendedor (só cria se não
--    existir; a linha só fica visível quando o admin liberar o app,
--    pela RLS da v6/v7). Sem banner automático nos dois.
-- =====================================================================
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled)
select r.user_id, 'ibo', 'IBO', '#e50914', false
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled)
select r.user_id, 'smart-player', 'Smart Player', '#2563eb', false
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

-- =====================================================================
-- 3) RLS de iptv_apps: admin geral gerencia aplicativos de QUALQUER
--    revendedor (para cadastrar o aplicativo vendido já no dono certo);
--    revendedor comum continua só nos próprios aplicativos liberados.
--    Substitui as políticas da v6 mantendo os mesmos nomes.
-- =====================================================================
drop policy if exists "dono gerencia os proprios aplicativos" on public.iptv_apps;
drop policy if exists "ve aplicativos liberados" on public.iptv_apps;
drop policy if exists "cria aplicativos liberados" on public.iptv_apps;
drop policy if exists "edita aplicativos liberados" on public.iptv_apps;
drop policy if exists "exclui aplicativos liberados" on public.iptv_apps;

create policy "ve aplicativos liberados" on public.iptv_apps for select
  using (
    lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
    or (
      auth.uid() = owner_id
      and public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "cria aplicativos liberados" on public.iptv_apps for insert
  with check (
    lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
    or (
      auth.uid() = owner_id
      and public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "edita aplicativos liberados" on public.iptv_apps for update
  using (
    lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
    or (
      auth.uid() = owner_id
      and public.iptv_app_liberado(owner_id, slug)
    )
  )
  with check (
    lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
    or (
      auth.uid() = owner_id
      and public.iptv_app_liberado(owner_id, slug)
    )
  );

create policy "exclui aplicativos liberados" on public.iptv_apps for delete
  using (
    lower(auth.jwt() ->> 'email') = 'mozervasconcelos6968@gmail.com'
    or (
      auth.uid() = owner_id
      and public.iptv_app_liberado(owner_id, slug)
    )
  );

-- =====================================================================
-- 4) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, count(*) as linhas from public.iptv_apps
  group by slug order by slug;
select policyname, cmd from pg_policies
  where tablename = 'iptv_apps'
  order by policyname;
select count(*) as revendedores,
       count(*) filter (where jsonb_array_length(coalesce(apps_liberados, '[]'::jsonb)) > 0) as com_apps_liberados
  from public.iptv_resellers;
