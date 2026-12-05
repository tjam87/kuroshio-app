-- Kuroshio App: base de dados no Supabase.
-- Corre este ficheiro UMA vez no Supabase: SQL Editor > New query > cola tudo > Run.
-- Antes de correr, troca as duas linhas marcadas com  <<< MUDA AQUI.

-- Último estado de cada bot (uma linha por bot).
create table if not exists public.bot_status (
  bot_id     text primary key,
  updated_at timestamptz not null default now(),
  data       jsonb not null
);

-- Pontos para o gráfico de capital.
create table if not exists public.bot_history (
  id        bigserial primary key,
  bot_id    text not null,
  ts        timestamptz not null default now(),
  balance   numeric,
  equity    numeric,
  dd        numeric,
  positions int
);
create index if not exists bot_history_bot_ts on public.bot_history (bot_id, ts desc);

-- Token secreto de cada bot (só se guarda o hash SHA-256, nunca o token).
create table if not exists public.bot_ingest (
  bot_id     text primary key,
  token_hash text not null
);

-- Emails que podem ler os dados na app.
create table if not exists public.app_readers (
  email text primary key
);

alter table public.bot_status  enable row level security;
alter table public.bot_history enable row level security;
alter table public.bot_ingest  enable row level security;
alter table public.app_readers enable row level security;

-- Só utilizadores com sessão iniciada E cujo email está em app_readers podem ler.
drop policy if exists "readers read status" on public.bot_status;
create policy "readers read status" on public.bot_status for select to authenticated
  using (exists (select 1 from public.app_readers r where lower(r.email) = lower(auth.jwt() ->> 'email')));
drop policy if exists "readers read history" on public.bot_history;
create policy "readers read history" on public.bot_history for select to authenticated
  using (exists (select 1 from public.app_readers r where lower(r.email) = lower(auth.jwt() ->> 'email')));
-- bot_ingest e app_readers não têm políticas: ninguém os lê pela API.

-- O bot chama esta função para enviar o estado. Só aceita se o token estiver certo.
create or replace function public.push_status(p_bot text, p_token text, p_data jsonb, p_hist boolean default false)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hash text;
begin
  select token_hash into v_hash from public.bot_ingest where bot_id = p_bot;
  if v_hash is null or v_hash <> encode(sha256(convert_to(p_token, 'UTF8')), 'hex') then
    raise exception 'token inválido' using errcode = '28000';
  end if;
  if length(p_data::text) > 500000 then
    raise exception 'estado demasiado grande';
  end if;
  insert into public.bot_status (bot_id, updated_at, data) values (p_bot, now(), p_data)
  on conflict (bot_id) do update set updated_at = excluded.updated_at, data = excluded.data;
  if p_hist then
    insert into public.bot_history (bot_id, balance, equity, dd, positions)
    values (p_bot,
            nullif(p_data #>> '{account,balance}', '')::numeric,
            nullif(p_data #>> '{account,equity}', '')::numeric,
            nullif(p_data #>> '{account,dd}', '')::numeric,
            nullif(p_data #>> '{risk,bot_positions}', '')::int);
    delete from public.bot_history where bot_id = p_bot and ts < now() - interval '400 days';
  end if;
  return 'ok';
end;
$$;
revoke all on function public.push_status(text, text, jsonb, boolean) from public;
grant execute on function public.push_status(text, text, jsonb, boolean) to anon, authenticated;

-- ===== Configuração: MUDA AS DUAS LINHAS ABAIXO =====
-- 1) O teu email (o mesmo com que vais entrar na app).
insert into public.app_readers (email) values ('o-teu-email@exemplo.com')          -- <<< MUDA AQUI
on conflict do nothing;
-- 2) O token do bot: inventa uma frase longa e secreta (mín. 20 caracteres) e põe-na
--    aqui E no parâmetro InpAppToken do bot. Não a partilhes.
insert into public.bot_ingest (bot_id, token_hash)
values ('Kuroshio', encode(sha256(convert_to('MUDA-ESTE-TOKEN-SECRETO', 'UTF8')), 'hex'))  -- <<< MUDA AQUI
on conflict (bot_id) do update set token_hash = excluded.token_hash;
