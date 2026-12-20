-- ═══════════════════════════════════════════════════════════════════
-- FUEGO v15.15.0 · TU ESTILO EN LA BASE DE DATOS — LIGA-BD-SCHEMA-v6.sql
-- ─────────────────────────────────────────────────────────────────────
-- AÑADE sobre la v5 (sin tocar nada de v4/v5):
--   · league_players.style (jsonb) — el estilo de CADA jugador.
--   · fn_set_style — guarda TU estilo (corona/borde/sello/medalla/
--     nudo del duelo + firma). Solo el dueño toca su fila.
--   · fn_board / fn_me / fn_join — DEVUELVEN el estilo de cada fila
--     (cómo te ven LOS DEMÁS: el estilo vive en la BD, no en el
--     dispositivo — orden del Director).
--   · fn_tribe_set_role / tribe_members.role — LOS RANGOS de la
--     tribu: el FUNDADOR (líder) asigna rangos a sus miembros y
--     CADA MIEMBRO VE SU RANGO (viaja en fn_tribe_mine).
--
-- CONTRATO DEL ESTILO (jsonb):
--   {"crown":"real|flame|halo|...", "border":"classic|...",
--    "tick":true, "medal":true, "knot":"brasa|rombo",
--    "firma":"..."} — claves OPCIONALES; lo que falta usa el
--    default de la casa (classic/real/brasa). La app pinta el
--    estilo de cada jugador del tablón DESDE ESTA COLUMNA.
--
-- DESPLIEGUE (2 min): Supabase → SQL Editor → pega TODO → RUN.
-- Idempotente: re-lanzable. Compatible: sin este SQL, la app
-- degrada (cada uno ve su estilo local como siempre).
-- ═══════════════════════════════════════════════════════════════════

-- ── 1 · LA COLUMNA DEL ESTILO ──────────────────────────────────────
alter table public.league_players
  add column if not exists style jsonb not null default '{}'::jsonb;

-- ── 2 · fn_set_style — el estilo de TU fila (solo el dueño) ───────
create or replace function public.fn_set_style(
  p_id uuid, p_style jsonb
)
returns boolean language plpgsql security definer
set search_path = public as $$
begin
  if p_id is null or p_style is null or jsonb_typeof(p_style) <> 'object' then
    return false;
  end if;
  -- Saneado: SOLO las claves de la casa, tamaños acotados (anti-basura).
  declare clean jsonb := '{}'::jsonb; k text; v jsonb;
  begin
    for k, v in select * from jsonb_each(p_style) loop
      if k in ('crown','border','knot','firma') and jsonb_typeof(v) = 'string'
         and length(v #>> '{}') <= 24 then
        clean := clean || jsonb_build_object(k, v);
      elsif k in ('tick','medal') and jsonb_typeof(v) = 'boolean' then
        clean := clean || jsonb_build_object(k, v);
      end if;
    end loop;
  end;
  update league_players set style = clean
   where id = p_id;
  return found;
end $$;

-- ── 3 · LOS SELECTORES DEVUELVEN EL ESTILO ─────────────────────────
-- fn_me: la fila propia CON estilo (para reconciliar).
create or replace function public.fn_me(p_id uuid)
returns table (
  id uuid, name text, week_fire int, today int, yday int,
  streak int, legacy int, league int, is_bot boolean,
  joined_at timestamptz, style jsonb
)
language sql security definer set search_path = public stable as $$
  select p.id, p.name, p.week_fire, p.today, p.yday,
         p.streak, p.legacy, p.league, p.is_bot,
         p.joined_at, p.style
  from league_players p
  where p.id = p_id
     and p.today_date = current_date;
$$;

-- fn_board: el tablón CON el estilo de cada jugador (cómo te ven).
create or replace function public.fn_board(p_league int, p_limit int default 60)
returns table (
  id uuid, name text, week_fire int, today int, yday int,
  streak int, legacy int, is_bot boolean, style jsonb
)
language sql security definer set search_path = public stable as $$
  select p.id, p.name, p.week_fire, p.today, p.yday,
         p.streak, p.legacy, p.is_bot, p.style
  from league_players p
  where p.league = p_league
    and p.today_date = current_date
    and p.week_fire > 0
  order by p.week_fire desc, p.joined_at asc
  limit greatest(1, least(p_limit, 60));
$$;

-- fn_join: el alta devuelve estilo también ({} al nacer).
create or replace function public.fn_join(p_id uuid, p_name text)
returns table (
  id uuid, name text, week_fire int, today int, yday int,
  streak int, legacy int, league int, is_bot boolean,
  joined_at timestamptz, style jsonb
)
language plpgsql security definer set search_path = public as $$
declare me league_players; v_name text;
begin
  select * into me from league_players where id = p_id;
  if found then
    -- re-alta: refresca nombre/fecha de vida (contrato v4 intacto).
    update league_players
       set name = coalesce(nullif(public.fn_clean_name(p_name), ''), me.name),
           today_date = current_date,
           today = case when today_date = current_date then today else 0 end,
           yday = case when today_date = current_date then yday else today end
     where id = p_id
     returning * into me;
  else
    v_name := coalesce(public.fn_clean_name(p_name), 'JUGADOR');
    insert into league_players (id, name, league, style)
    values (p_id, v_name, public.fn_league_now(), '{}'::jsonb)
    returning * into me;
    perform public.fn_seed_bots(me.league);
  end if;
  return query select me.id, me.name, me.week_fire, me.today, me.yday,
                      me.streak, me.legacy, me.league, me.is_bot,
                      me.joined_at, me.style;
end $$;

-- ── 4 · LOS RANGOS DE LA TRIBU ────────────────────────────────────
-- El FUNDADOR (líder) asigna el rango de un miembro. Los rangos
-- viven en tribe_members.role (text, libre dentro de 24 chars) y
-- CADA MIEMBRO VE EL SUYO en fn_tribe_mine ('role' por miembro +
-- is_founder para el líder). v5 creó role como founder|member con
-- check — LO AMPLIAMOS a rango libre del fundador (check out):
do $$
begin
  if exists (
    select 1 from pg_constraint
     where conname = 'tribe_members_role_check'
       and conrelid = 'public.tribe_members'::regclass
  ) then
    alter table public.tribe_members drop constraint tribe_members_role_check;
  end if;
end $$;
alter table public.tribe_members
  alter column role set default 'member',
  add constraint tribe_members_role_len check (
    char_length(role) between 2 and 24
  ) not valid;

-- fn_tribe_set_role — solo el FUNDADOR de la tribu reparte rangos.
create or replace function public.fn_tribe_set_role(
  p_leader uuid, p_member uuid, p_role text
)
returns json language plpgsql security definer
set search_path = public as $$
declare t tribes; r text;
begin
  r := coalesce(btrim(p_role), '');
  if r = '' then return json_build_object('ok', false, 'why', 'bad-role'); end if;
  r := left(r, 24);
  select * into t from tribes where founder_id = p_leader;
  if not found then
    return json_build_object('ok', false, 'why', 'not-leader');
  end if;
  if not exists (
    select 1 from tribe_members
     where tribe_id = t.id and player_id = p_member and role <> 'founder'
  ) then
    return json_build_object('ok', false, 'why', 'not-member');
  end if;
  update tribe_members set role = r
   where tribe_id = t.id and player_id = p_member;
  return json_build_object('ok', true, 'role', r);
end $$;

-- fn_tribe_mine AHORA devuelve el RANGO de cada miembro (v6).
create or replace function public.fn_tribe_mine(p_id uuid)
returns json language sql security definer set search_path = public stable as $$
  select coalesce(json_build_object(
    'tribe', json_build_object(
      'id', t.id, 'name', t.name, 'code', t.code,
      'crest', t.crest, 'founder_id', t.founder_id),
    'members', (
      select coalesce(json_agg(m), '[]'::json) from (
        select p.id, p.name, p.week_fire, p.today, p.streak, p.is_bot,
               tm.role,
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

-- ── 5 · GRANTS ─────────────────────────────────────────────────────
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    grant execute on function public.fn_set_style(uuid, jsonb)          to anon;
    grant execute on function public.fn_tribe_set_role(uuid, uuid, text) to anon;
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    grant execute on function public.fn_set_style(uuid, jsonb)          to authenticated;
    grant execute on function public.fn_tribe_set_role(uuid, uuid, text) to authenticated;
  end if;
end $$;

-- ── VERIFICACIÓN POST-DESPLIEGUE ───────────────────────────────────
-- 1) El estilo viaja:
--    select style from league_players limit 3;        -- {} en todos
-- 2) La puerta de rangos:
--    select public.fn_tribe_set_role('NO-LIDER', 'X', 'BRASA');
--    -- → {"ok":false,"why":"not-leader"}
-- 3) fn_board con estilo:
--    select name, style from fn_board(0, 5);
