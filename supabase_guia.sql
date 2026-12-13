-- Kuroshio App: texto "Como funciona" guardado no Supabase e entregue só ao código de dono. Corre depois de supabase_modulos.sql.
create table if not exists public.app_private (key text primary key, html text not null, updated_at timestamptz not null default now());
alter table public.app_private enable row level security;
revoke all on public.app_private from anon, authenticated;
insert into public.app_private (key, html) values ('guia', $guia$(texto privado: não fica no repositório público; ver docs/Kuroshio_explicacao_v4.50.md)$guia$)
on conflict (key) do update set html = excluded.html, updated_at = now();

create or replace function public.get_dashboard(p_code text, p_bot text, p_days int default 7) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_hash text := encode(sha256(convert_to(upper(trim(coalesce(p_code, ''))), 'UTF8')), 'hex'); v_days int := least(greatest(coalesce(p_days, 7), 1), 400); v_step interval; v_status record; v_hist jsonb; v_owner boolean; v_data jsonb; v_min jsonb; v_deals jsonb; v_guide text;
begin
update public.app_codes set last_used = now() where code_hash = v_hash and not revoked returning is_owner into v_owner;
if not found then raise exception 'codigo invalido' using errcode = '28000'; end if;
v_step := case when v_days <= 7 then interval '5 minutes' when v_days <= 31 then interval '1 hour' else interval '6 hours' end;
select updated_at, data into v_status from public.bot_status where bot_id = p_bot;
v_data := v_status.data;
if not v_owner and v_data is not null then v_data := v_data #- '{account,login}'; end if;
select coalesce(jsonb_agg(jsonb_build_object('ts', b, 'equity', e) order by b), '[]'::jsonb) into v_hist from (select date_bin(v_step, ts, timestamptz '2000-01-01') b, (array_agg(equity order by ts desc))[1] e from public.bot_history where bot_id = p_bot and ts >= now() - make_interval(days => v_days) group by 1) h;
select jsonb_build_object('equity', equity, 'ts', ts) into v_min from public.bot_history where bot_id = p_bot and equity is not null and login = v_status.data #>> '{account,login}' order by equity asc, ts asc limit 1;
select coalesce(jsonb_agg(jsonb_build_object('time', time, 'sym', sym, 'side', side, 'volume', volume, 'entry', entry, 'price', price, 'net', net, 'swap', swap, 'reason', reason, 'bot', bot_name, 'version', bot_version, 'module', module, 'magic', magic) order by time desc), '[]'::jsonb) into v_deals from (select * from public.bot_deals where bot_id = p_bot order by time desc limit 50) z;
if v_owner then select html into v_guide from public.app_private where key = 'guia'; end if;
return jsonb_build_object('now', now(), 'updated_at', v_status.updated_at, 'data', v_data, 'history', v_hist, 'owner', v_owner, 'hist_min', v_min, 'deals_log', v_deals, 'guide', v_guide);
end;
$$;
revoke all on function public.get_dashboard(text, text, int) from public;
grant execute on function public.get_dashboard(text, text, int) to anon, authenticated;
select 'pronto' as resultado;
