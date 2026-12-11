-- ============================================================================
-- Clínica-Escola — Bloqueios de agenda e histórico de alterações
-- Arquivo: supabase/migrations/20261211_bloqueios_historico.sql
-- Mesmos nomes de campo do JavaScript, coluna "extra" jsonb e RLS aberto
-- (anon + authenticated), igual ao schema base 20261027_clinica_schema.sql.
-- ============================================================================

create table if not exists public."bloqueios" (
  "id"           text primary key,
  "tipo"         text,            -- geral | terapeuta | sala
  "terapeutaId"  text,
  "salaId"       text,
  "dataInicio"   text,            -- YYYY-MM-DD
  "dataFim"      text,
  "horaInicio"   text,             -- HH:mm (opcional)
  "horaFim"      text,
  "motivo"       text,
  "extra"        jsonb not null default '{}'::jsonb,
  "criadoEm"     timestamptz not null default now(),
  "atualizadoEm" timestamptz not null default now()
);

create table if not exists public."historico" (
  "id"            text primary key,
  "agendamentoId" text,
  "pacienteId"    text,
  "acao"          text,
  "ator"          text,
  "dataHora"      text,
  "detalhes"      text,
  "extra"         jsonb not null default '{}'::jsonb,
  "criadoEm"      timestamptz not null default now(),
  "atualizadoEm"  timestamptz not null default now()
);

create index if not exists "idx_bloqueios_data" on public."bloqueios" ("dataInicio");
create index if not exists "idx_historico_paciente" on public."historico" ("pacienteId");
create index if not exists "idx_historico_agendamento" on public."historico" ("agendamentoId");

alter table public."bloqueios" enable row level security;
alter table public."historico" enable row level security;

grant select, insert, update, delete on public."bloqueios" to anon, authenticated;
grant select, insert, update, delete on public."historico" to anon, authenticated;

drop policy if exists "pol_bloqueios_select" on public."bloqueios";
drop policy if exists "pol_bloqueios_insert" on public."bloqueios";
drop policy if exists "pol_bloqueios_update" on public."bloqueios";
drop policy if exists "pol_bloqueios_delete" on public."bloqueios";
create policy "pol_bloqueios_select" on public."bloqueios" for select to anon, authenticated using (true);
create policy "pol_bloqueios_insert" on public."bloqueios" for insert to anon, authenticated with check (true);
create policy "pol_bloqueios_update" on public."bloqueios" for update to anon, authenticated using (true) with check (true);
create policy "pol_bloqueios_delete" on public."bloqueios" for delete to anon, authenticated using (true);

drop policy if exists "pol_historico_select" on public."historico";
drop policy if exists "pol_historico_insert" on public."historico";
drop policy if exists "pol_historico_update" on public."historico";
drop policy if exists "pol_historico_delete" on public."historico";
create policy "pol_historico_select" on public."historico" for select to anon, authenticated using (true);
create policy "pol_historico_insert" on public."historico" for insert to anon, authenticated with check (true);
create policy "pol_historico_update" on public."historico" for update to anon, authenticated using (true) with check (true);
create policy "pol_historico_delete" on public."historico" for delete to anon, authenticated using (true);

do $$
declare
  t text;
  lista text[] := array['bloqueios','historico']::text[];
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array lista loop
      if not exists (
        select 1 from pg_publication_tables
        where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
      ) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end $$;

notify pgrst, 'reload schema';
