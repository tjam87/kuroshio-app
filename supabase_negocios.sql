-- Kuroshio App: registo permanente dos negócios fechados, com o bot e a versão que estavam a correr quando o negócio apareceu.
-- Corre depois de supabase_minimo.sql. A gravação nunca faz falhar o envio do bot.
create table if not exists public.bot_deals (
  bot_id text not null, deal_key text not null, time text not null, sym text, side text, volume numeric,
  entry numeric, price numeric, net numeric, swap numeric, reason text, pos bigint,
  bot_name text, bot_version text, first_seen timestamptz not null default now(),
  primary key (bot_id, deal_key));
create index if not exists bot_deals_bot_time on public.bot_deals (bot_id, time desc);
alter table public.bot_deals enable row level security;
revoke all on public.bot_deals from anon, authenticated;
-- O histórico passa a guardar o nº de conta, para o mínimo não misturar contas diferentes.
alter table public.bot_history add column if not exists login text;

create or replace function public.push_status(p_bot text, p_token text, p_data jsonb, p_hist boolean default false) returns text language plpgsql security definer set search_path = public as $$
declare v_token text;
begin
select token into v_token from public.bot_ingest where bot_id = p_bot;
if v_token is null or p_token is null or v_token <> p_token then raise exception 'token invalido' using errcode = '28000'; end if;
if length(p_data::text) > 500000 then raise exception 'estado demasiado grande'; end if;
insert into public.bot_status (bot_id, updated_at, data) values (p_bot, now(), p_data) on conflict (bot_id) do update set updated_at = excluded.updated_at, data = excluded.data;
if p_hist then
insert into public.bot_history (bot_id, login, balance, equity, dd, positions) values (p_bot, p_data #>> '{account,login}', nullif(p_data #>> '{account,balance}', '')::numeric, nullif(p_data #>> '{account,equity}', '')::numeric, nullif(p_data #>> '{account,dd}', '')::numeric, nullif(p_data #>> '{risk,bot_positions}', '')::int);
delete from public.bot_history where bot_id = p_bot and ts < now() - interval '400 days';
end if;
begin
  insert into public.bot_deals (bot_id, deal_key, time, sym, side, volume, entry, price, net, swap, reason, pos, bot_name, bot_version)
  select p_bot, concat_ws('|', x->>'time', x->>'sym', x->>'side', x->>'volume', x->>'price'), x->>'time', x->>'sym', x->>'side',
         nullif(x->>'volume','')::numeric, nullif(x->>'entry','')::numeric, nullif(x->>'price','')::numeric, nullif(x->>'net','')::numeric,
         nullif(x->>'swap','')::numeric, x->>'reason', nullif(x->>'pos','')::bigint, coalesce(p_data->>'bot', p_bot), p_data->>'version'
  from jsonb_array_elements(case when jsonb_typeof(p_data->'deals') = 'array' then p_data->'deals' else '[]'::jsonb end) x
  where x->>'time' is not null
  on conflict (bot_id, deal_key) do update set entry = coalesce(bot_deals.entry, excluded.entry), pos = coalesce(bot_deals.pos, excluded.pos);
exception when others then null;
end;
return 'ok';
end;
$$;
revoke all on function public.push_status(text, text, jsonb, boolean) from public;
grant execute on function public.push_status(text, text, jsonb, boolean) to anon, authenticated;

create or replace function public.get_dashboard(p_code text, p_bot text, p_days int default 7) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_hash text := encode(sha256(convert_to(upper(trim(coalesce(p_code, ''))), 'UTF8')), 'hex'); v_days int := least(greatest(coalesce(p_days, 7), 1), 400); v_step interval; v_status record; v_hist jsonb; v_owner boolean; v_data jsonb; v_min jsonb; v_deals jsonb;
begin
update public.app_codes set last_used = now() where code_hash = v_hash and not revoked returning is_owner into v_owner;
if not found then raise exception 'codigo invalido' using errcode = '28000'; end if;
v_step := case when v_days <= 7 then interval '5 minutes' when v_days <= 31 then interval '1 hour' else interval '6 hours' end;
select updated_at, data into v_status from public.bot_status where bot_id = p_bot;
v_data := v_status.data;
if not v_owner and v_data is not null then v_data := v_data #- '{account,login}'; end if;
select coalesce(jsonb_agg(jsonb_build_object('ts', b, 'equity', e) order by b), '[]'::jsonb) into v_hist from (select date_bin(v_step, ts, timestamptz '2000-01-01') b, (array_agg(equity order by ts desc))[1] e from public.bot_history where bot_id = p_bot and ts >= now() - make_interval(days => v_days) group by 1) h;
select jsonb_build_object('equity', equity, 'ts', ts) into v_min from public.bot_history where bot_id = p_bot and equity is not null and login = v_status.data #>> '{account,login}' order by equity asc, ts asc limit 1;
select coalesce(jsonb_agg(jsonb_build_object('time', time, 'sym', sym, 'side', side, 'volume', volume, 'entry', entry, 'price', price, 'net', net, 'swap', swap, 'reason', reason, 'bot', bot_name, 'version', bot_version) order by time desc), '[]'::jsonb) into v_deals from (select * from public.bot_deals where bot_id = p_bot order by time desc limit 50) z;
return jsonb_build_object('now', now(), 'updated_at', v_status.updated_at, 'data', v_data, 'history', v_hist, 'owner', v_owner, 'hist_min', v_min, 'deals_log', v_deals);
end;
$$;
revoke all on function public.get_dashboard(text, text, int) from public;
grant execute on function public.get_dashboard(text, text, int) to anon, authenticated;
select 'pronto' as resultado;
