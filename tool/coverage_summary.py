#!/usr/bin/env python3
"""Resume la cobertura de líneas de `coverage/lcov.info` por carpeta de `lib/`.

Uso (desde la raíz del repo):
    fvm flutter test --coverage
    python3 tool/coverage_summary.py [ruta/a/lcov.info]

Sin dependencias: solo lee el formato lcov (líneas `SF:` y `DA:n,hits`).
Imprime una tabla markdown con líneas cubiertas, totales y porcentaje por carpeta.
"""

import sys
from pathlib import Path

GROUPS = [
    ("domain", "lib/features/pokedex/domain/"),
    ("data", "lib/features/pokedex/data/"),
    ("core", "lib/core/"),
    ("app", "lib/app/"),
    ("presentation", "lib/features/pokedex/presentation/"),
]

# Archivos generados por herramientas: no cuentan para la cobertura.
EXCLUDED_SUFFIXES = (".g.dart", ".freezed.dart", ".mocks.dart")
EXCLUDED_PARTS = ("lib/l10n/app_localizations",)


def read_records(lcov_path: Path):
    """Devuelve {archivo: {linea: hits}} para cada bloque SF...end_of_record."""
    records = {}
    current = None
    with lcov_path.open(encoding="utf-8") as lcov:
        for raw in lcov:
            line = raw.strip()
            if line.startswith("SF:"):
                current = line[3:].replace("\\", "/")
                records.setdefault(current, {})
            elif line.startswith("DA:") and current is not None:
                number, hits = line[3:].split(",")[:2]
                records[current][int(number)] = int(hits)
            elif line == "end_of_record":
                current = None
    return records


def is_excluded(path: str) -> bool:
    return path.endswith(EXCLUDED_SUFFIXES) or any(p in path for p in EXCLUDED_PARTS)


def summarize(records):
    """Devuelve {grupo: (cubiertas, totales)}; 'total' cuenta todo lib/."""
    totals = {name: [0, 0] for name, _ in GROUPS}
    totals["total"] = [0, 0]
    for path, lines in records.items():
        if is_excluded(path) or not path.startswith("lib/"):
            continue
        covered = sum(1 for hits in lines.values() if hits > 0)
        found = len(lines)
        totals["total"][0] += covered
        totals["total"][1] += found
        for name, prefix in GROUPS:
            if path.startswith(prefix):
                totals[name][0] += covered
                totals[name][1] += found
    return totals


def percent(covered: int, found: int) -> str:
    if found == 0:
        return "n/a"
    return f"{100 * covered / found:.1f} %"


def main() -> int:
    lcov_path = Path(sys.argv[1] if len(sys.argv) > 1 else "coverage/lcov.info")
    if not lcov_path.exists():
        print(f"No existe {lcov_path}. Corré `fvm flutter test --coverage` primero.", file=sys.stderr)
        return 1
    totals = summarize(read_records(lcov_path))
    print("| Carpeta | Líneas cubiertas | Líneas totales | Cobertura |")
    print("|---|---:|---:|---:|")
    for name, _ in GROUPS:
        covered, found = totals[name]
        print(f"| {name} | {covered} | {found} | {percent(covered, found)} |")
    covered, found = totals["total"]
    print(f"| total | {covered} | {found} | {percent(covered, found)} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
