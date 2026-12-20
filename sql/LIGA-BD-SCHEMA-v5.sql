-- ═══════════════════════════════════════════════════════════════════
-- FUEGO v15.14.0 · LAS TRIBUS DE VERDAD — LIGA-BD-SCHEMA-v5.sql
-- ─────────────────────────────────────────────────────────────────────
-- AÑADE sobre la v4 (sin tocar nada de la liga de jugadores):
--   · tribes            — las tribus reales, con su fundador y escudo.
--   · tribe_members     — membresías (un jugador, una tribu; histórico).
--   · tribe_creators    — AUTORIZACIÓN DE SERVIDOR: solo los player_id
--                         aquí sembrados PUEDEN crear tribus (fn_tribe_create
--                         lo comprueba EN LA BD — ningún cliente modificado
--                         puede autoproclamarse creador).
--   · fn_tribe_create   — crea la tribu (solo creadores autorizados).
--   · fn_tribe_join     — entrar con código de invitación (idempotente).
--   · fn_tribe_leave    — salir honrado.
--   · fn_tribe_mine     — mi tribu + miembros (para pintar la vista).
--
-- DISEÑO DE SEGURIDAD (el encargo del Director):
--   La «simulación Premium» de los ajustes de desarrollador es un
--   mecanismo 100% LOCAL (SharedPreferences, sin red): enciende PRO en
--   ESE dispositivo para probar la experiencia. La creación de tribus
--   NO se fía de ese flag: fn_tribe_create solo acepta player_id
--   presentes en tribe_creators. Quién puede crear se decide EN LA
--   BASE DE DATOS — un APK modificado con premium forjado recibe un
--   rotundo 403 (la RPC devuelve null y el cliente lo degrada a demo).
--
-- DESPLIEGUE (2 min): Supabase → SQL Editor → New query → pega TODO →
-- RUN. Idempotente: re-lanzable sin perder datos. Tras el RUN, siembra
-- al Director con la consulta del final (§ SIEMBRA).
-- ═══════════════════════════════════════════════════════════════════

-- ── 1 · LA TABLA DE CREADORES (la autorización vive AQUÍ) ───────────
create table if not exists public.tribe_creators (
  player_id   uuid primary key,          -- el jugador autorizado a fundar
  note        text,                      -- quién es y por qué ('DIRECTOR')
  created_at  timestamptz not null default now()
);
alter table public.tribe_creators enable row level security;
-- (sin políticas: solo las RPC security definer tocan esta tabla)

-- ── 2 · LAS TRIBUS ──────────────────────────────────────────────────
create table if not exists public.tribes (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,                       -- 2..18, saneado en RPC
  code        text not null unique,                -- FUEGO-XXXX (invite)
  founder_id  uuid not null references public.league_players(id),
  crest       jsonb not null default '{}'::jsonb,  -- escudo forjado
  created_at  timestamptz not null default now()
);
-- El nombre de tribu único POR FUNDADOR (un fundador, una tribu viva):
create unique index if not exists tribes_founder_live_idx
  on public.tribes (founder_id);
-- Búsqueda por código: el índice único de code ya la sirve.

alter table public.tribes enable row level security;

-- ── 3 · LAS MembresÍAS ─────────────────────────────────────────────
create table if not exists public.tribe_members (
  tribe_id    uuid not null references public.tribes(id) on delete cascade,
  player_id   uuid not null references public.league_players(id),
  role        text not null default 'member'
              check (role in ('founder', 'member')),
  joined_at   timestamptz not null default now(),
  primary key (tribe_id, player_id)
);
-- UNA tribu viva por jugador (la membresía activa es la única fila):
create unique index if not exists tribe_members_player_idx
  on public.tribe_members (player_id);
-- El tablero de la tribu ordena por el fuego de la semana:
create index if not exists tribe_members_tribe_idx
  on public.tribe_members (tribe_id, joined_at);

alter table public.tribe_members enable row level security;

-- ── 4 · HELPERS ─────────────────────────────────────────────────────
-- Código de invitación legible: FUEGO- + 4 chars sin ambiguos.
create or replace function public.fn_tribe_code()
returns text language sql volatile as $$
  select 'FUEGO-' || upper(substr(
    replace(replace(replace(md5(random()::text || clock_timestamp()::text),
      '0',''), 'O',''), 'l',''), 1, 4));
$$;

-- Nombre de tribu saneado: 2..18, letras/números/espacios.
create or replace function public.fn_clean_tribe(p_name text)
returns text language sql immutable as $$
  select nullif(left(btrim(
    regexp_replace(coalesce(p_name, ''),
      '[^a-zA-Z0-9áéíóúüñÁÉÍÓÚÜÑ .-]', '', 'g')
  ), 18), '');
$$;

-- ── 5 · LAS RPC DE TRIBU ────────────────────────────────────────────
-- 5a · CREAR (solo creadores autorizados — LA PUERTA DEL SERVIDOR).
-- Devuelve json {ok, tribe:{...}} o {ok:false, why}.
create or replace function public.fn_tribe_create(
  p_id uuid, p_name text, p_crest jsonb default null
)
returns json language plpgsql security definer set search_path = public as $$
declare me league_players; v_name text; v_code text; t tribes;
begin
  if p_id is null then return json_build_object('ok', false, 'why', 'no-id'); end if;
  -- LA AUTORIZACIÓN: la tabla manda. Nada del cliente puede abrirla.
  if not exists (select 1 from tribe_creators where player_id = p_id) then
    return json_build_object('ok', false, 'why', 'no-creator');
  end if;
  v_name := public.fn_clean_tribe(p_name);
  if v_name is null or length(v_name) < 2 then
    return json_build_object('ok', false, 'why', 'bad-name');
  end if;
  select * into me from league_players where id = p_id;
  if not found then
    return json_build_object('ok', false, 'why', 'no-player');
  end if;
  -- Un fundador, una tribu viva (índice único lo garantiza; mensaje amable).
  if exists (select 1 from tribes where founder_id = p_id) then
    select * into t from tribes where founder_id = p_id;
    return json_build_object('ok', true, 'tribe', to_jsonb(t), 'already', true);
  end if;
  -- Colisión de código (1/1.6M): reintenta hasta 5 veces.
  for i in 1..5 loop
    v_code := public.fn_tribe_code();
    begin
      insert into tribes (name, code, founder_id, crest)
      values (v_name, v_code, p_id, coalesce(p_crest, '{}'::jsonb))
      returning * into t;
      exit;
    exception when unique_violation then
      t := null;
    end;
  end loop;
  if t is null then
    return json_build_object('ok', false, 'why', 'code-busy');
  end if;
  -- El fundador entra a su tribu YA (mudanza atómica: si tenía otra, la deja).
  delete from tribe_members where player_id = p_id;
  insert into tribe_members (tribe_id, player_id, role)
  values (t.id, p_id, 'founder');
  return json_build_object('ok', true, 'tribe', to_jsonb(t));
end $$;

-- 5b · ENTRAR con código (idempotente; la mudanza es atómica).
create or replace function public.fn_tribe_join(p_id uuid, p_code text)
returns json language plpgsql security definer set search_path = public as $$
declare t tribes; me league_players;
begin
  if p_id is null or p_code is null then
    return json_build_object('ok', false, 'why', 'bad-args');
  end if;
  select * into t from tribes
    where upper(btrim(p_code)) in (code, upper(code)) limit 1;
  if not found then
    return json_build_object('ok', false, 'why', 'bad-code');
  end if;
  select * into me from league_players where id = p_id;
  if not found then
    return json_build_object('ok', false, 'why', 'no-player');
  end if;
  -- El fundador no puede «entrar» a otra tribu (su tribu es suya).
  if exists (select 1 from tribes where founder_id = p_id) then
    return json_build_object('ok', false, 'why', 'is-founder');
  end if;
  delete from tribe_members where player_id = p_id;
  insert into tribe_members (tribe_id, player_id, role)
  values (t.id, p_id, 'member');
  return json_build_object('ok', true, 'tribe', to_jsonb(t));
end $$;

-- 5c · SALIR (el fundador no sale: su tribu va con él — borrar es
--     borrar tribu + membresías en cascada; aquí no lo exponemos).
create or replace function public.fn_tribe_leave(p_id uuid)
returns json language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from tribes where founder_id = p_id) then
    return json_build_object('ok', false, 'why', 'is-founder');
  end if;
  delete from tribe_members where player_id = p_id;
  return json_build_object('ok', true);
end $$;

-- 5d · MI TRIBU — la tribu + sus miembros con su fuego (para pintar).
--     Máx 60 miembros por tribu (el tablero de la casa).
create or replace function public.fn_tribe_mine(p_id uuid)
returns json language sql security definer set search_path = public as $$
  select coalesce(json_build_object(
    'tribe', json_build_object(
      'id', t.id, 'name', t.name, 'code', t.code,
      'crest', t.crest, 'founder_id', t.founder_id),
    'members', (
      select coalesce(json_agg(m), '[]'::json) from (
        select p.id, p.name, p.week_fire, p.today, p.streak, p.is_bot,
               (tm.role = 'founder') as is_founder,
               tm.joined_at
        from tribe_members tm
        join league_players p on p.id = tm.player_id
        where tm.tribe_id = t.id
        order by p.week_fire desc, tm.joined_at asc
        limit 60
      ) m
    )
  ), 'null'::json)
  from tribes t
  where t.id = (select tribe_id from tribe_members where player_id = p_id limit 1);
$$;

-- ── 6 · GRANTS (anon/authenticated — el respaldo de RLS) ───────────
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    grant execute on function public.fn_tribe_create(uuid, text, jsonb) to anon;
    grant execute on function public.fn_tribe_join(uuid, text)          to anon;
    grant execute on function public.fn_tribe_leave(uuid)               to anon;
    grant execute on function public.fn_tribe_mine(uuid)                to anon;
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    grant execute on function public.fn_tribe_create(uuid, text, jsonb) to authenticated;
    grant execute on function public.fn_tribe_join(uuid, text)          to authenticated;
    grant execute on function public.fn_tribe_leave(uuid)               to authenticated;
    grant execute on function public.fn_tribe_mine(uuid)                to authenticated;
  end if;
end $$;

-- ── SIEMBRA · autoriza al DIRECTOR (ejecutar UNA vez, aparte) ───────
-- Sustituye el UUID por el playerId real del Director (se ve en
-- Ajustes de desarrollador → consola, o en la tabla league_players,
-- la fila con is_bot = false y tu nombre). Ejemplo:
--   insert into public.tribe_creators (player_id, note)
--   values ('TU-UUID-AQUÍ', 'DIRECTOR')
--   on conflict (player_id) do nothing;
--
-- VERIFICACIÓN POST-DESPLIEGUE:
--   select count(*) from tribes;            -- 0 (aún sin fundar)
--   select count(*) from tribe_creators;    -- 1 tras la siembra
--   select public.fn_tribe_create('UUID-NO-AUTORIZADO', 'PATRAÑA');
--   -- → {"ok": false, "why": "no-creator"}  ← LA PUERTA FUNCIONA
