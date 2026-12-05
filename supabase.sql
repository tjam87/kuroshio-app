-- Kuroshio App: base de dados no Supabase (SQL Editor > New query > colar > Run).
-- Não tem nada para mudar: o token do bot é gerado aqui e fica na tabela bot_ingest.
create table if not exists public.bot_status (bot_id text primary key, updated_at timestamptz not null default now(), data jsonb not null);
create table if not exists public.bot_history (id bigserial primary key, bot_id text not null, ts timestamptz not null default now(), balance numeric, equity numeric, dd numeric, positions int);
create index if not exists bot_history_bot_ts on public.bot_history (bot_id, ts desc);
create table if not exists public.bot_ingest (bot_id text primary key, token text not null);
alter table public.bot_status enable row level security;
alter table public.bot_history enable row level security;
alter table public.bot_ingest enable row level security;
drop policy if exists "auth read status" on public.bot_status;
create policy "auth read status" on public.bot_status for select to authenticated using (true);
drop policy if exists "auth read history" on public.bot_history;
create policy "auth read history" on public.bot_history for select to authenticated using (true);
revoke all on public.bot_ingest from anon, authenticated;
create or replace function public.push_status(p_bot text, p_token text, p_data jsonb, p_hist boolean default false) returns text language plpgsql security definer set search_path = public as $$
declare v_token text;
begin
select token into v_token from public.bot_ingest where bot_id = p_bot;
if v_token is null or p_token is null or v_token <> p_token then raise exception 'token invalido' using errcode = '28000'; end if;
if length(p_data::text) > 500000 then raise exception 'estado demasiado grande'; end if;
insert into public.bot_status (bot_id, updated_at, data) values (p_bot, now(), p_data) on conflict (bot_id) do update set updated_at = excluded.updated_at, data = excluded.data;
if p_hist then
insert into public.bot_history (bot_id, balance, equity, dd, positions) values (p_bot, nullif(p_data #>> '{account,balance}', '')::numeric, nullif(p_data #>> '{account,equity}', '')::numeric, nullif(p_data #>> '{account,dd}', '')::numeric, nullif(p_data #>> '{risk,bot_positions}', '')::int);
delete from public.bot_history where bot_id = p_bot and ts < now() - interval '400 days';
end if;
return 'ok';
end;
$$;
revoke all on function public.push_status(text, text, jsonb, boolean) from public;
grant execute on function public.push_status(text, text, jsonb, boolean) to anon, authenticated;
insert into public.bot_ingest (bot_id, token) values ('Kuroshio', replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '')) on conflict (bot_id) do nothing;
select 'pronto' as resultado;
