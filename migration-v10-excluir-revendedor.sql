-- Migração v10: painel IPTV — EXCLUIR REVENDEDOR apaga TUDO dele.
-- Projeto Supabase norte-tv-iptv (ref pqmozmtdzljyqgupyevn). Rodar no SQL Editor.
-- Idempotente: pode rodar mais de uma vez sem erro.
--
-- REGRA (Norte TV, 2026-12-11): "quando excluir o revender deve deletar
-- tudo dele" — clientes finais, MACs, DNS, aplicativos, pedido e o
-- registro de revendedor somem juntos, sem volta.
--
-- Por que função: iptv_clients/iptv_macs apontam para auth.users (não
-- para iptv_resellers), então apagar só a linha do revendedor NÃO apagava
-- os clientes dele; e o admin não tem política de leitura/exclusão nessas
-- tabelas (privacidade). A função abaixo é SECURITY DEFINER, só roda para
-- o e-mail admin e recusa excluir o próprio admin.
-- A conta de login (auth.users) NÃO é apagada aqui: sem registro de
-- revendedor nem pedido, ela não entra em nada no painel.
-- NÃO mexe em iptv_resolve_login nem nos dados dos outros revendedores.

create or replace function public.iptv_admin_delete_reseller(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  v_target_email text;
  n_clients int := 0;
  n_macs int := 0;
  n_dns int := 0;
  n_apps int := 0;
  n_pedidos int := 0;
  n_reseller int := 0;
begin
  if v_email <> 'mozervasconcelos6968@gmail.com' then
    raise exception 'Só o administrador pode excluir revendedor.';
  end if;
  if p_user_id is null or p_user_id = auth.uid() then
    raise exception 'Você não pode excluir a si mesmo.';
  end if;

  select lower(coalesce(email, '')) into v_target_email
    from public.iptv_resellers where user_id = p_user_id;
  if v_target_email = 'mozervasconcelos6968@gmail.com' then
    raise exception 'O administrador não pode ser excluído.';
  end if;

  -- Ordem segura: filhos primeiro, registro do revendedor por último.
  delete from public.iptv_clients where reseller_id = p_user_id;
  get diagnostics n_clients = row_count;

  delete from public.iptv_macs where reseller_id = p_user_id;
  get diagnostics n_macs = row_count;

  delete from public.iptv_dns where reseller_id = p_user_id;
  get diagnostics n_dns = row_count;

  delete from public.iptv_apps where owner_id = p_user_id;
  get diagnostics n_apps = row_count;

  delete from public.iptv_pedidos where user_id = p_user_id;
  get diagnostics n_pedidos = row_count;

  -- Logos enviadas por ele (bucket iptv-logos, pasta <user_id>/...).
  -- Se o storage não deixar por SQL, não trava a exclusão do resto.
  begin
    delete from storage.objects
     where bucket_id = 'iptv-logos'
       and name like p_user_id::text || '/%';
  exception when others then
    null;
  end;

  delete from public.iptv_resellers where user_id = p_user_id;
  get diagnostics n_reseller = row_count;

  return jsonb_build_object(
    'clientes', n_clients,
    'macs', n_macs,
    'dns', n_dns,
    'aplicativos', n_apps,
    'pedidos', n_pedidos,
    'revendedor', n_reseller
  );
end;
$$;

revoke all on function public.iptv_admin_delete_reseller(uuid) from public;
revoke all on function public.iptv_admin_delete_reseller(uuid) from anon;
grant execute on function public.iptv_admin_delete_reseller(uuid) to authenticated;

-- Conferência: a função existe e só authenticated pode executar.
select p.proname, p.prosecdef as security_definer
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public'
   and p.proname = 'iptv_admin_delete_reseller';
