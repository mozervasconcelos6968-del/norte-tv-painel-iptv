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
