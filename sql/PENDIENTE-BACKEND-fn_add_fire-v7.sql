-- ═══════════════════════════════════════════════════════════════════
-- FUEGO v16.2.1 · F4.1 §4 — fn_add_fire IDEMPOTENTE (CONTRATO v7)
-- Archivo: sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql
-- ─────────────────────────────────────────────────────────────────────
-- ⚠️ ESTADO: PENDIENTE DE DESPLIEGUE — NO ESTÁ EN PRODUCCIÓN.
--
-- POR QUÉ EXISTE ESTE ARCHIVO:
--   El cliente (lib/ligareal/net/supabase_league.dart) llama a la RPC
--   `fn_add_fire` desde la v15.x, pero NINGUNA función de suma de
--   fuego existe en el SQL del repositorio (v5 ni v6) — cada
--   reportFire fallaba (404 → null) y la cola offline retenía el
--   fuego hasta morir a los 7 días: PÉRDIDA TOTAL SILENCIOSA del
--   fuego remoto (defecto Q-1 de la auditoría F4.1).
--   Además la entrega es at-least-once (timeout tras un éxito real
--   → reenvío) y SIN clave de idempotencia un reintento SUMABA DOS
--   VECES (defecto Q-2).
--
-- QUÉ HACE EL CLIENTE v16.2.1 (ya en la fuente, sin depender de esto):
--   · Cada operación lógica nace con un id único (`op`) que viaja en
--     la cola persistente y en el payload RPC como `p_op_id`.
--   · El drain ya corre tras el alta (bug de orden arreglado) y las
--     pérdidas del techo 50/7d quedan registradas (no silenciosas).
--   · Si el servidor aún no tiene fn_add_fire v7, la llamada falla y
--     la cola RETIENE la entrada: sin pérdida, con reintento. La
--     incidencia §4 NO se cierra hasta desplegar y validar esto.
--
-- DESPLIEGUE (2 min): Supabase → SQL Editor → pega TODO → RUN.
--   Idempotente: re-lanzable. Retrocompatible: crea la función CON
--   p_op_id opcional (default null) — los llamadas antiguas sin
--   p_op_id siguen funcionando (cada una genera su propio uuid, es
--   decir, se comportan como at-least-once como antes: la dedupe
--   real exige el contrato v7 del cliente).
--
-- QUÉ SE GARANTIZA CON ESTO DESPLEGADO:
--   1. MISMO p_op_id → la operación se aplica UNA sola vez; el
--      reintento recibe los totales actuales (today/week_fire) sin
--      volver a sumar. La confirmación queda relacionada con la
--      operación original (tabla league_fire_ops).
--   2. Tope diario del servidor: today ≤ 100 (la misma ley del canon
--      local). El rollover del día lo hace el servidor, no el reloj
--      del cliente.
--   3. Registro auditable de operaciones aplicadas (quién, cuánto,
--      cuándo) para diagnosticar colas pendientes y dobles sumas.
--
-- LIMITACIONES HONESTAS:
--   · Este SQL NO se ha ejecutado ni validado aquí (no hay base de
--     datos en el entorno de la fase): queda como CONTRATO listo
--     para desplegar y validar en Android/backend real.
--   · El orden de la cola se conserva en el cliente (FIFO); en el
--     servidor las operaciones son conmutativas (sumas con tope
--     diario) — el orden solo importa para el tope, y el tope lo
--     aplica el UPDATE de forma atómica por operación.
--   · Limpieza de league_fire_ops: la línea final poda > 30 días de
--     forma oportunista (sin cron); para volúmenes altos, un job
--     programado sería mejor (decisión del dueño del backend).
-- ═══════════════════════════════════════════════════════════════════

-- ── 1 · EL LEDGER DE OPERACIONES (la dedupe vive aquí) ────────────
create table if not exists public.league_fire_ops (
  op_id      text        primary key,          -- id de operación del cliente
  player_id  uuid        not null,
  amount     int         not null check (amount > 0 and amount <= 100),
  applied_at timestamptz not null default now()
);
create index if not exists league_fire_ops_player_idx
  on public.league_fire_ops (player_id, applied_at desc);

-- ── 2 · fn_add_fire v7 — idempotente por p_op_id ──────────────────
-- Devuelve {today, week_fire} (el contrato de AddFireResult en Dart).
create or replace function public.fn_add_fire(
  p_id uuid, p_amount int, p_op_id text default null
)
returns table (today int, week_fire int)
language plpgsql security definer set search_path = public as $$
declare
  v_op text;
  aplicada boolean;
  me league_players;
begin
  if p_id is null or p_amount is null or p_amount <= 0 then
    return; -- contrato roto: sin respuesta, el cliente reintenta (at-least-once)
  end if;
  v_op := coalesce(nullif(trim(p_op_id), ''), gen_random_uuid()::text);

  -- LA DEDUPE: insertar la operación; conflicto = YA aplicada antes.
  insert into public.league_fire_ops (op_id, player_id, amount)
  values (v_op, p_id, p_amount)
  on conflict (op_id) do nothing
  returning true into aplicada;

  if aplicada then
    -- Primera vez que ESTA operación llega: aplicar la suma con el
    -- rollover del día y el tope diario del servidor (100, canon).
    update public.league_players p
       set today      = case
                          when p.today_date = current_date
                          then least(p.today + p_amount, 100)
                          else least(p_amount, 100)
                        end,
           today_date = current_date,
           week_fire  = p.week_fire + p_amount
     where p.id = p_id
     returning * into me;
  else
    -- Ya aplicada (reintento): devolver los totales SIN sumar.
    select * into me
      from public.league_players p
     where p.id = p_id
       and p.today_date = current_date;
  end if;

  if me.id is null then
    select * into me from public.league_players p where p.id = p_id;
  end if;
  -- v16.2.2 · F4.2: sin la poda DENTRO de la función (seq scan del
  -- ledger en CADA llamada — moved to maintenance abajo) y con el
  -- rollover honesto: un reintento tras medianoche ya no devuelve el
  -- «today» de AYER.
  return query select
    case when me.today_date = current_date then coalesce(me.today, 0)
         else 0 end,
    coalesce(me.week_fire, 0);
end $$;

-- ── MANTENIMIENTO (fuera del hot path — job programado o manual) ──
-- delete from public.league_fire_ops
--  where applied_at < now() - interval '30 days';
-- (v16.2.2: ejecutarlo en cada RPC era un seq scan por llamada; además
--  si la poda fallaba, arrastraba a rollback toda la contabilidad.)

-- Nota final: league_players y su RLS viven en the SQL maestro de la
-- Liga (no incluido en el repositorio); esta función es security
-- definer como el resto de fn_* del canon v5/v6.
--
-- ⚠️ v16.2.2 · F4.2 (D-5, PROPIEDAD — DECISIÓN PENDIENTE DEL DUEÑO):
-- security definer BYPASEA el RLS de league_players y la función acepta
-- p_id como parámetro SIN comprobar p_id = auth.uid() ni revocar
-- EXECUTE a roles públicos: tal cual, cualquier rol con EXECUTE podría
-- sumar fuego a cualquier jugador. ANTES DE DESPLEGAR, elegir según el
-- modelo de autenticación real del backend:
--   (a) Con Supabase Auth (recomendado): añadir al inicio de la función
--       `if p_id is distinct from auth.uid() then
--          raise exception 'solo el propio jugador'; end if;`
--       y `revoke execute on function public.fn_add_fire(uuid,int,text)
--       from anon, public;` (+ grant a authenticated).
--   (b) Con servicio anónimo por dispositivo (sin Auth): la comprobación
--       no puede vivir en la función — exigir el p_op_id (obligatorio,
--       no opcional) y valorar rate-limit por player_id.
-- El contrato de propiedad NO está cerrado sin esto (incidencia ABIERTA).
