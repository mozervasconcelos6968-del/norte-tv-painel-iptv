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
