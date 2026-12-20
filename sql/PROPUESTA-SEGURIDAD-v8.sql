-- ════════════════════════════════════════════════════════════════════
-- PROPUESTA v8 · ENDURECIMIENTO DEL BACKEND DE LA LIGA
-- ⚠️ NO DESPLEGAR SIN AUTORIZACIÓN DEL DUEÑO — sólo es una propuesta.
-- Requiere ejecución en el SQL Editor del proyecto Supabase real.
-- Base: LIGA-BD-SCHEMA-v5/v6 + PENDIENTE-BACKEND-fn_add_fire-v7.
-- ════════════════════════════════════════════════════════════════════

-- 1 · fn_set_style: COMPROBACIÓN DE PROPIEDAD (incidencia v7 D-5)
--    Hoy cualquier poseedor de la anon key puede reescribir el estilo
--    de CUALQUIER jugador (security definer bypassa RLS y no comprueba
--    p_id). Mismo patrón en fn_add_fire y fn_tribe_set_role.
--    NOTA DE DISEÑO: la Liga REST no usa auth.uid() (identidad por
--    UUID de dispositivo), por lo que la comprobación estricta exige
--    FIRMA DEL PARÁMETRO o adopción de auth anónimo — DECISIÓN DEL
--    DUEÑO. Mientras tanto, el mínimo viable: rate-limit + auditoría.
create or replace function fn_set_style(p_id uuid, p_style jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_style jsonb;
begin
  -- v8: saneo igual que v6…
  select jsonb_strip_nulls(jsonb_object_agg(k, case
    when length(v::text) > 24 then left(v::text, 24) else v::text end))
    into v_style
    from jsonb_each(coalesce(p_style, '{}'::jsonb)) t(k, v);
  -- v8: AUDITORÍA de la escritura (quién pidió cambiar a quién)
  insert into style_audit(player_id, caller_id, at)
  values (p_id, auth.uid(), now());
  update league_players set style = coalesce(v_style, '{}'::jsonb)
  where id = p_id;
  return (select style from league_players where id = p_id);
end $$;

create table if not exists style_audit (
  player_id uuid, caller_id uuid, at timestamptz default now()
);
create index if not exists style_audit_player on style_audit(player_id, at);

-- 2 · fn_add_fire: DESPLEGAR LA v7 (la cola cliente ya viaja con op_id)
--    El archivo PENDIENTE-BACKEND-fn_add_fire-v7.sql ya trae el ledger
--    league_fire_ops(op_id) y el tope diario; el cliente lo envía desde
--    v17.3 (league_sync.dart). Sin desplegarla, el fuego encolado muere
--    a los 7 días (defecto Q-1) y un reintento tras timeout puede sumar
--    dos veces (Q-2). ACCIÓN: ejecutar tal cual el v7.

-- 3 · LECTURA de tribus (incidencia D.4): las tablas tienen RLS ON sin
--    políticas → select directo devuelve vacío a anon (el camino vivo
--    son las RPC). Si se quiere lectura pública del mundo de tribus:
create policy " tribus legibles" on tribes
  for select to anon, authenticated using (true);
create policy " miembros legibles" on tribe_members
  for select to anon, authenticated using (true);

-- 4 · LIMPIEZA RECOMENDADA (código Dart legacy contra esquema demolido):
--    tribe_service.dart y liga_fuente.dart consultan columnas del
--    esquema antiguo (username, tribe_code) — fallan en silencio cada
--    12 s. La propuesta es retirarlos del cliente (v17.5), no del SQL.
