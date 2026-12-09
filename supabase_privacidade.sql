-- Kuroshio App: esconder o nº de conta a quem não é o dono. Corre depois de supabase_codigos.sql.
-- O número é retirado no servidor: os convidados nunca o recebem.
alter table public.app_codes add column if not exists is_owner boolean not null default false;

create or replace function public.get_dashboard(p_code text, p_bot text, p_days int default 7) returns jsonb language plpgsql security definer set search_path = public as $$
declare v_hash text := encode(sha256(convert_to(upper(trim(coalesce(p_code, ''))), 'UTF8')), 'hex'); v_days int := least(greatest(coalesce(p_days, 7), 1), 400); v_step interval; v_status record; v_hist jsonb; v_owner boolean; v_data jsonb;
begin
update public.app_codes set last_used = now() where code_hash = v_hash and not revoked returning is_owner into v_owner;
if not found then raise exception 'codigo invalido' using errcode = '28000'; end if;
v_step := case when v_days <= 7 then interval '5 minutes' when v_days <= 31 then interval '1 hour' else interval '6 hours' end;
select updated_at, data into v_status from public.bot_status where bot_id = p_bot;
v_data := v_status.data;
if not v_owner and v_data is not null then v_data := v_data #- '{account,login}'; end if;
select coalesce(jsonb_agg(jsonb_build_object('ts', b, 'equity', e) order by b), '[]'::jsonb) into v_hist from (select date_bin(v_step, ts, timestamptz '2000-01-01') b, (array_agg(equity order by ts desc))[1] e from public.bot_history where bot_id = p_bot and ts >= now() - make_interval(days => v_days) group by 1) h;
return jsonb_build_object('now', now(), 'updated_at', v_status.updated_at, 'data', v_data, 'history', v_hist, 'owner', v_owner);
end;
$$;
revoke all on function public.get_dashboard(text, text, int) from public;
grant execute on function public.get_dashboard(text, text, int) to anon, authenticated;

-- Marcar o TEU código como dono (troca pelo nome que usaste em new_code):
--   update public.app_codes set is_owner = true where label = 'O teu nome';
-- Ver quem é dono:
--   select label, is_owner, revoked from public.app_codes order by created_at;
select 'pronto' as resultado;
