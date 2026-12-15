-- ===== migration-v18-norte-player-whatsapp.sql =====
-- Migração v18: painel IPTV — Norte Player (universal) + WhatsApp do
-- revendedor por aplicativo.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro. Requer v5/v6/v7/v8.
--
-- REGRAS (Norte TV, 2026-12-12):
-- - Norte Player é UNIVERSAL: cliente digita usuário, senha e DNS no
--   app, sem login no painel. Ele entra no painel só para o revendedor
--   configurar o WhatsApp dele.
-- - Na tela inicial do app aparece "Contate o revendedor para obter
--   seu acesso" com o WhatsApp configurado NESTE aplicativo.
-- - App do revendedor mostra só o número DELE. Se ele ainda não
--   configurou, o app mostra só o texto, sem número — nunca o número
--   do dono no lugar. O número do dono aparece só no app do dono
--   (modelo 'norte-player', linha do administrador).
-- - NÃO mexe em iptv_resolve_login, créditos/planos; sem limite de
--   cliente final continua valendo.

-- =====================================================================
-- 1) Colunas novas em iptv_apps: whatsapp do revendedor neste app e
--    model_slug (de qual modelo o aplicativo vendido foi montado).
-- =====================================================================
alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

-- =====================================================================
-- 2) Norte Player na lista de aplicativos modelo (uma linha por
--    revendedor, como os outros modelos). Downloader/link da v1.0.0
--    entram só onde estiver vazio.
-- =====================================================================
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player', 'Norte Player', '#0a1c56', false, '', 'https://is.gd/vb6JdX'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps
set downloader_code = coalesce(nullif(trim(downloader_code), ''), ''),
    download_url = coalesce(nullif(trim(download_url), ''), 'https://is.gd/vb6JdX')
where slug = 'norte-player';

-- =====================================================================
-- 3) Leitura pública do WhatsApp pelo código gravado no app.
--    - Código de aplicativo vendido (único): devolve o WhatsApp
--      configurado na linha dele (null se não configurou).
--    - Código do modelo 'norte-player': devolve só a linha do
--      administrador (app do próprio dono), nunca a de um revendedor.
--    Só devolve o número; nenhum outro dado do painel vaza.
-- =====================================================================
create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql
security definer
set search_path = public
as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) <> 'norte-player'
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- =====================================================================
-- 4) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug = 'norte-player'
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select column_name, data_type from information_schema.columns
  where table_schema = 'public' and table_name = 'iptv_apps'
    and column_name in ('whatsapp', 'model_slug')
  order by column_name;
select * from public.iptv_app_whatsapp('norte-player');

-- ===== migration-v19-whatsapp-todos-apps.sql =====
-- Migração v19: painel IPTV — WhatsApp na tela de login de TODOS os
-- aplicativos (Norte TV, NTv Futebol, IBO, Norte Player e demais
-- modelos/vendidos) + links/Downloader novos do Norte TV v1.2.6,
-- NTv Futebol v1.0.3 e IBO v1.0.1.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no
-- SQL Editor. Idempotente: pode rodar mais de uma vez sem erro.
-- Inclui a v18 (colunas whatsapp/model_slug + RPC), que ainda não
-- tinha sido aplicada no servidor — rodar só esta v19 resolve as duas.
--
-- REGRAS (dono, 2026-12-12):
-- - Na tela de login de cada app aparece o botão verde "Contate o
--   revendedor para obter seu acesso" com o WhatsApp configurado
--   NESTE aplicativo no painel.
-- - Admin edita o dele e o de qualquer aplicativo; revendedor edita
--   só os aplicativos dele (lista dele no painel + RLS da v7).
-- - App do dono (código do modelo): mostra o número configurado na
--   linha do administrador; sem configuração, o app usa o número do
--   dono embutido.
-- - App vendido (código único): mostra só o número do revendedor
--   configurado; sem configuração, só o texto, sem número — nunca o
--   número do dono.
-- - NÃO mexe em iptv_resolve_login, créditos/planos nem DNS.

-- =====================================================================
-- 1) Colunas (v18): whatsapp do revendedor neste app e model_slug.
-- =====================================================================
alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

-- =====================================================================
-- 2) Norte Player na lista de modelos (v18), se ainda não existir.
-- =====================================================================
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player', 'Norte Player', '#0a1c56', false, '', 'https://is.gd/f65Jyp'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

-- =====================================================================
-- 3) Leitura pública do WhatsApp pelo código gravado no app.
--    - Código de modelo (app do dono): devolve só a linha do
--      administrador, nunca a de um revendedor.
--    - Código de aplicativo vendido (único): devolve o WhatsApp da
--      linha dele (null se o revendedor não configurou).
--    Só devolve o número; nenhum outro dado do painel vaza.
-- =====================================================================
create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql
security definer
set search_path = public
as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- =====================================================================
-- 4) Links/Downloader novos (preenchidos na publicação dos APKs).
-- =====================================================================
-- Links novos conferidos abrindo sem login (2026-12-12). Os códigos
-- Downloader novos dependem do captcha do go.aftvnews.com (gerar no
-- navegador e trocar aqui/no painel): por enquanto os códigos
-- antigos continuam registrados.
update public.iptv_apps set download_url = 'https://is.gd/JFVq7C' where slug = 'norte-tv';
update public.iptv_apps set download_url = 'https://is.gd/qxGWQ7' where slug = 'ntv-futebol';
update public.iptv_apps set download_url = 'https://is.gd/YUc7fm' where slug = 'ibo';

-- =====================================================================
-- 5) Conferência (rodar e olhar o resultado).
-- =====================================================================
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug in ('norte-tv', 'ntv-futebol', 'ibo', 'norte-player')
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select column_name, data_type from information_schema.columns
  where table_schema = 'public' and table_name = 'iptv_apps'
    and column_name in ('whatsapp', 'model_slug')
  order by column_name;
select * from public.iptv_app_whatsapp('norte-tv');
select * from public.iptv_app_whatsapp('ntv-futebol');
select * from public.iptv_app_whatsapp('ibo');

-- ===== migration-v21-norte-player-painel.sql =====
-- Migração v21: painel IPTV — Norte Player VIA PAINEL.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no
-- SQL Editor. Idempotente. Inclui as colunas da v18/v19 (whatsapp,
-- model_slug) caso ainda não tenham sido aplicadas.
--
-- REGRAS (dono, 2026-12-13): "Faça ele via painel" — Norte Player
-- igual aos outros aplicativos: cliente final entra só com usuário
-- e senha; a DNS vem do painel pelo código do aplicativo + login;
-- logo, cor e WhatsApp editáveis no painel pelo Admin/revendedor.
-- A senha NÃO vem do painel: é validada ao vivo contra o Xtream.
-- NÃO mexe em iptv_resolve_login (apps antigos continuam iguais),
-- créditos/planos; sem limite de cliente final continua valendo.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

-- Norte Player na lista de modelos, com banner de Jogos do Dia ligado.
insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player', 'Norte Player', '#0a1c56', true, '', ''
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set banner_enabled = true, download_url = 'https://is.gd/dnVJVP' where slug = 'norte-player';

-- =====================================================================
-- 1) iptv_app_config(p_code): marca do aplicativo pelo código gravado
--    nele (nome, logo, cor, banner, WhatsApp) para a tela de login.
--    Código de modelo: só a linha do administrador. Código vendido
--    (único): a linha dele. Nenhum dado de cliente/DNS vaza aqui.
-- =====================================================================
create or replace function public.iptv_app_config(p_code text)
returns table (
  app_name text, logo_url text, color text,
  banner_enabled boolean, whatsapp text
)
language sql
security definer
stable
set search_path = public
as $$
  select a.name, a.logo_url, a.color, a.banner_enabled,
         nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

-- =====================================================================
-- 2) iptv_resolve_app_login(p_code, p_login): resolve o login do
--    cliente NESTE aplicativo. DNS: a do cliente (dns_id); senão a
--    primeira DNS marcada no aplicativo (dns_ids); senão a DNS
--    padrão do revendedor. Marca: nome/logo/cor/banner/WhatsApp da
--    linha do aplicativo (modelo do revendedor ou vendido dele);
--    sem linha do app, cai para a marca do revendedor.
--    App vendido de outro revendedor não resolve login alheio.
-- =====================================================================
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (
  found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean
)
language sql
security definer
stable
set search_path = public
as $$
  select
    true,
    r.user_id,
    c.name,
    coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name),
    coalesce(a.logo_url, r.logo_url),
    a.color,
    coalesce(a.banner_enabled, true),
    nullif(trim(coalesce(a.whatsapp, '')), ''),
    r.theme_id,
    r.theme_colors,
    (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a
    on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code, '')))
  left join lateral (
    select dd.dns
    from public.iptv_dns dd
    where dd.reseller_id = r.user_id
      and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0)
    limit 1
  ) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login, '')))
    and (
      -- modelo: qualquer revendedor com esse modelo liberado resolve
      lower(trim(coalesce(p_code, ''))) in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      -- vendido: só resolve se o aplicativo é do revendedor do cliente
      or a.id is not null
    )
  limit 1;
$$;

revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

-- WhatsApp pelo código (v18/v19), garantido aqui também.
create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql
security definer
stable
set search_path = public
as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (
      lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv', 'ntv-futebol', 'ibo', 'smart-player', 'vu-player-pro',
        'xciptv', 'color-play', 'nova-play', 'kids-player', 'norte-player'
      )
      or lower(coalesce(r.email, '')) = 'mozervasconcelos6968@gmail.com'
    )
  limit 1;
$$;

revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Conferência.
select slug, name, banner_enabled, count(*) as linhas
  from public.iptv_apps where slug = 'norte-player'
  group by slug, name, banner_enabled;
select proname from pg_proc
  where proname in ('iptv_app_config', 'iptv_resolve_app_login', 'iptv_app_whatsapp');
select * from public.iptv_app_config('norte-player');

-- ===== migration-v22-color-nova-kids.sql =====
-- Migração v22: painel IPTV — Color Play v1.0.1, Nova Play v1.0.1
-- e Kids Player v1.0.4 (links de download novos).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor depois da v19
-- (WhatsApp de todos os aplicativos). Idempotente.
--
-- Links novos conferidos (2026-12-13), APKs publicados. Os códigos
-- Downloader novos ainda não foram gerados (captcha): os códigos
-- antigos continuam registrados no painel, mas apontam para as
-- versões anteriores (Color Play 4331254 → v1.0.0; Nova Play
-- 1126373 → versão anterior; Kids Player 9070017 → v1.0.3).
-- Gerar os códigos novos no navegador e trocar aqui/no painel.
update public.iptv_apps set download_url = 'https://is.gd/VwYePA' where slug = 'color-play';
update public.iptv_apps set download_url = 'https://is.gd/60Btw1' where slug = 'nova-play';
update public.iptv_apps set download_url = 'https://is.gd/5O1SWe' where slug = 'kids-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url, count(*) as linhas
  from public.iptv_apps
  where slug in ('color-play', 'nova-play', 'kids-player')
  group by slug, name, banner_enabled, downloader_code, download_url
  order by slug;
select * from public.iptv_app_whatsapp('color-play');
select * from public.iptv_app_whatsapp('nova-play');
select * from public.iptv_app_whatsapp('kids-player');

-- ===== migration-v23-smart-player-v102.sql =====
-- Migração v23: painel IPTV — Smart Player v1.0.2 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.2 corrige o login que travava depois de digitar a senha e
-- apertar ENTRAR (limite de tempo, etapas na tela, erro amigável).
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 3200612 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/pbQ0jg' where slug = 'smart-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'smart-player';

-- ===== migration-v24-nova-play-v102.sql =====
-- Migracao v24: Nova Play v1.0.2 (Concluir do teclado nao dispara login).
update public.iptv_apps set download_url = 'https://is.gd/c7QWi5' where slug = 'nova-play';

-- ===== migration-v25-vu-player-pro-v102.sql =====
-- Migracao v25: VU Player Pro v1.0.2 (Concluir do teclado nao dispara login).
update public.iptv_apps set download_url = 'https://is.gd/C8LoCp' where slug = 'vu-player-pro';

-- ===== migration-v26-smart-player-v103.sql =====
-- Migração v26: painel IPTV — Smart Player v1.0.3 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.3 corrige o crash ao abrir Canais/Filmes/Séries (HeaderBar sem
-- styles) e o CONCLUÍDO do teclado disparando o login.
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 3200612 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/KQMWtt' where slug = 'smart-player';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'smart-player';

-- ===== migration-v27-nova-play-v103.sql =====
-- Migração v27: painel IPTV — Nova Play v1.0.3 (link de download novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- v1.0.3: visual novo "cinema pôr-do-sol" (diferente do VU Player Pro)
-- e correção do crash ao abrir Canais/Filmes/Séries.
-- Código Downloader novo ainda não gerado (captcha): o antigo
-- 1126373 continua registrado, apontando para a versão anterior.
update public.iptv_apps set download_url = 'https://is.gd/pQhRMW', color = '#ff7a45' where slug = 'nova-play';

-- Conferência.
select slug, name, banner_enabled, downloader_code, download_url
  from public.iptv_apps
  where slug = 'nova-play';

-- ===== migration-v28-modelos-varios-apps.sql =====
-- Migração v28: todos os modelos no painel, incluindo Norte Player PC,
-- e vários aplicativos vendidos para o mesmo revendedor (cada um com
-- código/logo/DNS/WhatsApp próprios — a estrutura já permitia; esta
-- migração registra o modelo PC e atualiza as funções de marca/login).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- Inclui colunas v18/v19 caso ainda não aplicadas.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-player-pc', 'Norte Player PC', '#0a1c56', true, '', 'https://is.gd/SiWApL'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set download_url = 'https://is.gd/SiWApL' where slug = 'norte-player-pc';
update public.iptv_apps set download_url = 'https://is.gd/qGTe5s' where slug = 'vu-player-pro';
update public.iptv_apps set download_url = 'https://is.gd/TgkoRT' where slug = 'color-play';
update public.iptv_apps set download_url = 'https://is.gd/KQMWtt' where slug = 'smart-player';
update public.iptv_apps set download_url = 'https://is.gd/pQhRMW' where slug = 'nova-play';

-- Marca pelo código (modelo: só linha do admin; vendido: linha dele).
create or replace function public.iptv_app_config(p_code text)
returns table (app_name text, logo_url text, color text, banner_enabled boolean, whatsapp text)
language sql security definer stable set search_path = public as $$
  select a.name, a.logo_url, a.color, a.banner_enabled, nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql security definer stable set search_path = public as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Login pelo código do aplicativo (modelo liberado ou vendido do dono).
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean)
language sql security definer stable set search_path = public as $$
  select true, r.user_id, c.name, coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name), coalesce(a.logo_url, r.logo_url), a.color,
    coalesce(a.banner_enabled, true), nullif(trim(coalesce(a.whatsapp,'')),''),
    r.theme_id, r.theme_colors, (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code,'')))
  left join lateral (
    select dd.dns from public.iptv_dns dd
    where dd.reseller_id = r.user_id and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0) limit 1) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login,'')))
    and (lower(trim(coalesce(p_code,''))) in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc')
      or a.id is not null)
  limit 1;
$$;
revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

select slug, name, count(*) as linhas from public.iptv_apps
 where slug in ('norte-player','norte-player-pc') group by slug, name;

-- ===== migration-v29-xciptv-v103.sql =====
-- Migração v29: link do XCIPTV v1.0.3 no painel.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/GhThet' where slug = 'xciptv';

-- ===== migration-v30-color-play-v103.sql =====
-- Migração v30: link do Color Play v1.0.3 no painel.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/okRPgk' where slug = 'color-play';

-- ===== migration-v31-norte-player-v120.sql =====
-- Migração v31: Norte Player v1.2.0 (interface igual ao PC) no painel.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/BLcggu' where slug = 'norte-player';

-- ===== migration-v32-anime-play.sql =====
-- Migração v32: modelo Anime Play v1.0.0 no painel (banner automático
-- de animes, link https://is.gd/RzZ4W2) e funções de marca/login
-- incluindo 'anime-play' na lista de modelos.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- Inclui colunas v18/v19 caso ainda não aplicadas.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'anime-play', 'Anime Play', '#a855f7', true, '', 'https://is.gd/RzZ4W2'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set download_url = 'https://is.gd/RzZ4W2', banner_enabled = true where slug = 'anime-play';

-- Marca pelo código (modelo: só linha do admin; vendido: linha dele).
create or replace function public.iptv_app_config(p_code text)
returns table (app_name text, logo_url text, color text, banner_enabled boolean, whatsapp text)
language sql security definer stable set search_path = public as $$
  select a.name, a.logo_url, a.color, a.banner_enabled, nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc','anime-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql security definer stable set search_path = public as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc','anime-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Login pelo código do aplicativo (modelo liberado ou vendido do dono).
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean)
language sql security definer stable set search_path = public as $$
  select true, r.user_id, c.name, coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name), coalesce(a.logo_url, r.logo_url), a.color,
    coalesce(a.banner_enabled, true), nullif(trim(coalesce(a.whatsapp,'')),''),
    r.theme_id, r.theme_colors, (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code,'')))
  left join lateral (
    select dd.dns from public.iptv_dns dd
    where dd.reseller_id = r.user_id and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0) limit 1) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login,'')))
    and (lower(trim(coalesce(p_code,''))) in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-player-pc','anime-play')
      or a.id is not null)
  limit 1;
$$;
revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

select slug, name, count(*) as linhas from public.iptv_apps
 where slug = 'anime-play' group by slug, name;

-- ===== migration-v33-atualizacao-automatica.sql =====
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

-- ===== migration-v34-norte-player-v122.sql =====
-- Migracao v34: Norte Player v1.2.2 (corrige crash ao sair e entrar de novo).
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/Qf6CRk' where slug = 'norte-player';

-- ===== migration-v35-norte-play.sql =====
-- Migração v35: modelo Norte Play v1.0.0 no painel (interface igual à do
-- PC no celular, pacote com.nortetv.norteplay, link https://is.gd/VcaOZj),
-- Norte Player volta à versão antiga v1.1.0 (link https://is.gd/dnVJVP) e
-- funções de marca/login incluindo 'norte-play' na lista de modelos.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- Inclui colunas v18/v19 caso ainda não aplicadas.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'norte-play', 'Norte Play', '#0a1c56', true, '', 'https://is.gd/VcaOZj'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set download_url = 'https://is.gd/VcaOZj', banner_enabled = true where slug = 'norte-play';
update public.iptv_apps set download_url = 'https://is.gd/dnVJVP' where slug = 'norte-player';

-- Marca pelo código (modelo: só linha do admin; vendido: linha dele).
create or replace function public.iptv_app_config(p_code text)
returns table (app_name text, logo_url text, color text, banner_enabled boolean, whatsapp text)
language sql security definer stable set search_path = public as $$
  select a.name, a.logo_url, a.color, a.banner_enabled, nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql security definer stable set search_path = public as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Login pelo código do aplicativo (modelo liberado ou vendido do dono).
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean)
language sql security definer stable set search_path = public as $$
  select true, r.user_id, c.name, coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name), coalesce(a.logo_url, r.logo_url), a.color,
    coalesce(a.banner_enabled, true), nullif(trim(coalesce(a.whatsapp,'')),''),
    r.theme_id, r.theme_colors, (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code,'')))
  left join lateral (
    select dd.dns from public.iptv_dns dd
    where dd.reseller_id = r.user_id and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0) limit 1) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login,'')))
    and (lower(trim(coalesce(p_code,''))) in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play')
      or a.id is not null)
  limit 1;
$$;
revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

select slug, name, count(*) as linhas from public.iptv_apps
 where slug in ('norte-play','norte-player') group by slug, name;

-- ===== migration-v36-ibo-v103.sql =====
-- Migracao v36: IBO v1.0.3 (nome exibido e icone IBO, sem marca Norte TV,
-- link https://is.gd/qBG7XB). Projeto Supabase norte-tv-iptv.
-- Rodar no SQL Editor. Idempotente.
update public.iptv_apps set download_url = 'https://is.gd/qBG7XB', name = 'IBO' where slug = 'ibo';
select slug, name, download_url from public.iptv_apps where slug = 'ibo';

-- ===== migration-v37-future-play.sql =====
-- Migração v37: modelo Future Play v1.0.0 no painel (interface futurista
-- HUD neon, pacote com.nortetech.futureplay, link https://is.gd/N9ni7S) e
-- funções de marca/login incluindo 'future-play' na lista de modelos.
-- Projeto Supabase norte-tv-iptv. Rodar no SQL Editor. Idempotente.
-- Inclui colunas v18/v19 caso ainda não aplicadas.

alter table public.iptv_apps
  add column if not exists whatsapp text,
  add column if not exists model_slug text;

insert into public.iptv_apps (owner_id, slug, name, color, banner_enabled, downloader_code, download_url)
select r.user_id, 'future-play', 'Future Play', '#22d3ee', true, '', 'https://is.gd/N9ni7S'
from public.iptv_resellers r
on conflict (owner_id, slug) do nothing;

update public.iptv_apps set download_url = 'https://is.gd/N9ni7S', banner_enabled = true where slug = 'future-play';

-- Marca pelo código (modelo: só linha do admin; vendido: linha dele).
create or replace function public.iptv_app_config(p_code text)
returns table (app_name text, logo_url text, color text, banner_enabled boolean, whatsapp text)
language sql security definer stable set search_path = public as $$
  select a.name, a.logo_url, a.color, a.banner_enabled, nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play','future-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_config(text) from public;
grant execute on function public.iptv_app_config(text) to anon, authenticated;

create or replace function public.iptv_app_whatsapp(p_code text)
returns table (whatsapp text)
language sql security definer stable set search_path = public as $$
  select nullif(trim(a.whatsapp), '')
  from public.iptv_apps a
  join public.iptv_resellers r on r.user_id = a.owner_id
  where a.slug = lower(trim(coalesce(p_code, '')))
    and (lower(trim(coalesce(p_code, ''))) not in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play','future-play')
      or lower(coalesce(r.email,'')) = 'mozervasconcelos6968@gmail.com')
  limit 1;
$$;
revoke all on function public.iptv_app_whatsapp(text) from public;
grant execute on function public.iptv_app_whatsapp(text) to anon, authenticated;

-- Login pelo código do aplicativo (modelo liberado ou vendido do dono).
create or replace function public.iptv_resolve_app_login(p_code text, p_login text)
returns table (found boolean, reseller_id uuid, client_name text, dns text,
  app_name text, logo_url text, color text, banner_enabled boolean,
  whatsapp text, theme_id text, theme_colors jsonb, blocked boolean)
language sql security definer stable set search_path = public as $$
  select true, r.user_id, c.name, coalesce(d.dns, ad.dns, r.dns),
    coalesce(a.name, r.app_name), coalesce(a.logo_url, r.logo_url), a.color,
    coalesce(a.banner_enabled, true), nullif(trim(coalesce(a.whatsapp,'')),''),
    r.theme_id, r.theme_colors, (r.blocked or c.blocked)
  from public.iptv_clients c
  join public.iptv_resellers r on r.user_id = c.reseller_id
  left join public.iptv_dns d on d.id = c.dns_id
  left join public.iptv_apps a on a.owner_id = r.user_id
   and a.slug = lower(trim(coalesce(p_code,'')))
  left join lateral (
    select dd.dns from public.iptv_dns dd
    where dd.reseller_id = r.user_id and a.dns_ids is not null
      and dd.id::text = (a.dns_ids ->> 0) limit 1) ad on true
  where lower(c.login) = lower(trim(coalesce(p_login,'')))
    and (lower(trim(coalesce(p_code,''))) in (
        'norte-tv','ntv-futebol','ibo','smart-player','vu-player-pro',
        'xciptv','color-play','nova-play','kids-player','norte-player','norte-play','norte-player-pc','anime-play','future-play')
      or a.id is not null)
  limit 1;
$$;
revoke all on function public.iptv_resolve_app_login(text, text) from public;
grant execute on function public.iptv_resolve_app_login(text, text) to anon, authenticated;

select slug, name, count(*) as linhas from public.iptv_apps
 where slug in ('future-play') group by slug, name;

