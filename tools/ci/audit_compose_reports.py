#!/usr/bin/env python3
"""Audita los informes del compilador de Compose (v17.9.8 · certificación 10/10).

Reglas (FASE 2 · Cero recomposiciones):
  · 0 parámetros `unstable` en los composables de la casa (el gate real:
    si un composable recibe un tipo inestable, no puede saltarse).
  · 0 clases `unstable` de la CAPA DE UI (com.fuego.launcher.ui.state/theme/
    components), excluyendo la infraestructura no-composable (ViewModel,
    puentes y cachés).
  · 0 *backwards writes* en los informes.
  · 100% de las filas del cajón (DrawerRow) `skippable`.

Uso: audit_compose_reports.py <dir_informes>
"""
import sys, os, re, json, glob

INFRA = {
    "com.fuego.launcher.ui.state.HomeViewModel",
    "com.fuego.launcher.ui.state.FireStateBridge",
    "com.fuego.launcher.ui.state.AppCatalogCache",
    "com.fuego.launcher.ui.state.DrawerCatalogCache",
    "com.fuego.launcher.ui.HomeActivity",
}

def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "build/compose_reports"
    if not os.path.isdir(d):
        print(f"FALLO: no existe {d} (composeCompiler.reportsDestination no generó informes)")
        sys.exit(1)
    unstable, backwards, rows, unstable_params = [], [], [], []
    composables = glob.glob(os.path.join(d, "**", "*-composables.txt"), recursive=True)
    classes = glob.glob(os.path.join(d, "**", "*-classes.txt"), recursive=True)
    for f in classes:
        txt = open(f, encoding="utf-8", errors="replace").read()
        for m in re.finditer(r"unstable class ([\w.$]+)", txt):
            unstable.append(m.group(1))
        for line in txt.splitlines():
            if "backwards" in line.lower():
                backwards.append(f + ": " + line.strip())
    for f in composables:
        txt = open(f, encoding="utf-8", errors="replace").read()
        for line in txt.splitlines():
            m = re.match(r"\s*unstable\s+\w+\s*:\s*(.+)$", line)
            if m:
                unstable_params.append(f + ": " + line.strip())
        for block in re.split(r"\n(?=restartable|fun )", txt):
            m = re.search(r"fun (DrawerRow|DrawerSectionHeader)\(", block)
            if m:
                rows.append((m.group(1), "skippable" in block, f))
    # Solo la capa de UI manda (la infra no es un parámetro componible).
    ui_unstable = [c for c in unstable
                   if c.startswith("com.fuego.launcher.ui.") and c not in INFRA]
    ok = True
    if unstable_params:
        ok = False
        print("PARÁMETROS UNSTABLE EN COMPOSABLES (prohibido):")
        for p in unstable_params: print("  -", p)
    if ui_unstable:
        ok = False
        print("CLASES UNSTABLE DE LA CAPA DE UI (prohibido):")
        for c in ui_unstable: print("  -", c)
    if backwards:
        ok = False
        print("BACKWARDS WRITES DETECTADOS:")
        for b in backwards: print("  -", b)
    bad_rows = [r for r in rows if not r[1]]
    if bad_rows:
        ok = False
        print("FILAS DEL CAJÓN NO SKIPPABLE (prohibido):")
        for name, _, f in bad_rows: print(f"  - {name} en {f}")
    print(f"COMPOSE REPORTS · parámetros unstable={len(unstable_params)} "
          f"clases UI unstable={len(ui_unstable)} backwards={len(backwards)} "
          f"filas={len(rows)} noSkippable={len(bad_rows)}")
    with open(os.path.join(d, "compose-audit.json"), "w") as fh:
        json.dump({
            "unstable_params": unstable_params, "unstable_ui": ui_unstable,
            "backwards": backwards, "rows": rows, "ok": ok,
        }, fh, indent=2)
    if not ok:
        sys.exit(1)
    print("COMPOSE REPORTS: 0 parámetros unstable · 0 clases UI unstable · "
          "0 backwards · 100% filas skippable — PASS")

if __name__ == "__main__":
    main()
