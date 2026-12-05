-- Kuroshio App: acesso por código (sem emails). Corre depois de supabase.sql.
create table if not exists public.app_codes (id bigserial primary key, label text not null, code_hash text not null unique, created_at timestamptz not null default now(), last_used timestamptz, revoked boolean not null default false);
alter table public.app_codes enable row level security;
revoke all on public.app_codes from anon, authenticated;
drop policy if exists "auth read status" on public.bot_status;
drop policy if exists "auth read history" on public.bot_history;
revoke all on public.bot_status, public.bot_history, public.bot_ingest from anon, authenticated;
create or replace function public.new_code(p_label text) returns text language plpgsql security definer set search_path = public as $$
declare r text := upper(replace(gen_random_uuid()::text, '-', '')); v text;
begin
v := 'KURO-' || substr(r,1,4) || '-' || substr(r,5,4) || '-' || substr(r,9,4) || '-' || substr(r,13,4) || '-' || substr(r,17,4);
insert into public.app_codes (label, code_hash) values (p_label, encode(sha256(convert_to(v, 'UTF8')), 'hex'));
return v;
end;
$$;
create or replace function public.revoke_code(p_label text) returns int language sql security definer set search_path = public as $$
with u as (update public.app_codes set revoked = true where label = p_label and not revoked returning 1) select count(*)::int from u;
$$;
revoke all on function public.new_code(text) from public, anon, authenticated;
revoke all on function public.revoke_code(text) from public, anon, authenticated;
create or replace function public.get_dashboard(p_code text, p_bot text, p_days int default 7) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_hash text := encode(sha256(convert_to(upper(trim(coalesce(p_code, ''))), 'UTF8')), 'hex'); v_days int := least(greatest(coalesce(p_days, 7), 1), 400); v_step interval; v_status record; v_hist jsonb;
begin
update public.app_codes set last_used = now() where code_hash = v_hash and not revoked;
if not found then raise exception 'codigo invalido' using errcode = '28000'; end if;
v_step := case when v_days <= 7 then interval '5 minutes' when v_days <= 31 then interval '1 hour' else interval '6 hours' end;
select updated_at, data into v_status from public.bot_status where bot_id = p_bot;
select coalesce(jsonb_agg(jsonb_build_object('ts', b, 'equity', e) order by b), '[]'::jsonb) into v_hist from (select date_bin(v_step, ts, timestamptz '2000-01-01') b, (array_agg(equity order by ts desc))[1] e from public.bot_history where bot_id = p_bot and ts >= now() - make_interval(days => v_days) group by 1) h;
return jsonb_build_object('now', now(), 'updated_at', v_status.updated_at, 'data', v_status.data, 'history', v_hist);
end;
$$;
revoke all on function public.get_dashboard(text, text, int) from public;
grant execute on function public.get_dashboard(text, text, int) to anon, authenticated;
select 'pronto' as resultado;

-- ===== Como gerir os códigos (no SQL Editor) =====
-- Criar um código novo (aparece UMA vez; copia-o e envia-o à pessoa):
--   select public.new_code('Nome da pessoa');
-- Retirar o acesso a essa pessoa:
--   select public.revoke_code('Nome da pessoa');
-- Ver quem tem códigos e quando os usou:
--   select label, created_at, last_used, revoked from public.app_codes order by created_at;
