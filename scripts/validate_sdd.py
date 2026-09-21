#!/usr/bin/env python3
"""Validate the structure and basic traceability of an SDD specs tree."""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path


COMPONENT_RE = re.compile(r"^(?P<id>\d{3})-[a-z0-9][a-z0-9-]*$")
REQ_RE = re.compile(r"\b(RNF|RF)-(\d{3})\b")
REQ_DEF_RE = re.compile(r"^\s*\|\s*(RNF|RF)-(\d{3})\s*\|", re.MULTILINE)
TASK_DEF_RE = re.compile(r"^\s*\|\s*T-(\d{3})\s*\|", re.MULTILINE)
APPROVAL_RE = re.compile(r"^\s*[-*]?\s*\*\*Aprobada:\*\*\s+\d{4}-\d{2}-\d{2}\s+\([^)]+\)", re.MULTILINE)
RANGE_RE = re.compile(r"\b(RNF|RF)-(\d{3})\s*(?:-|a|al|–|—)\s*(?:(?:RNF|RF)-)?(\d{3})\b", re.IGNORECASE)


@dataclass
class Finding:
    level: str
    path: Path
    message: str


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def relative(path: Path, root: Path) -> str:
    try:
        return str(path.relative_to(root))
    except ValueError:
        return str(path)


def ids(pattern: re.Pattern[str], text: str, prefix_from_group: bool = False) -> list[str]:
    found: list[str] = []
    for match in pattern.finditer(text):
        if prefix_from_group:
            found.append(f"{match.group(1).upper()}-{match.group(2)}")
        else:
            found.append(f"T-{match.group(1)}")
    return found


def referenced_requirements(text: str) -> set[str]:
    result = set(ids(REQ_RE, text, prefix_from_group=True))
    for match in RANGE_RE.finditer(text):
        prefix = match.group(1).upper()
        start, end = int(match.group(2)), int(match.group(3))
        if start <= end and end - start <= 999:
            result.update(f"{prefix}-{number:03d}" for number in range(start, end + 1))
    return result


def duplicates(values: list[str]) -> list[str]:
    seen: set[str] = set()
    dupes: set[str] = set()
    for value in values:
        if value in seen:
            dupes.add(value)
        seen.add(value)
    return sorted(dupes)


def validate_component(component: Path, specs: Path) -> list[Finding]:
    findings: list[Finding] = []
    component_id = component.name[:3]
    spec_path = component / "spec.md"
    plan_path = component / "plan.md"
    tasks_path = component / "tasks.md"

    if not spec_path.exists():
        return [Finding("ERROR", component, "falta spec.md")]

    spec = read(spec_path)
    approved = bool(APPROVAL_RE.search(spec))
    parked = component_id == "999"
    spec_requirements = ids(REQ_DEF_RE, spec, prefix_from_group=True)

    if not re.search(r"^#\s+" + re.escape(component_id) + r"\b", spec, re.MULTILINE):
        findings.append(Finding("ERROR", spec_path, f"el título no comienza con {component_id}"))
    for required_heading in ("Objetivo", "Historias de usuario"):
        if not re.search(rf"^##+\s+.*{re.escape(required_heading)}", spec, re.MULTILINE | re.IGNORECASE):
            findings.append(Finding("WARN", spec_path, f"falta sección {required_heading}"))
    if not re.search(r"^##+\s+.*Criterios de aceptaci[oó]n", spec, re.MULTILINE | re.IGNORECASE):
        findings.append(Finding("WARN", spec_path, "falta sección Criterios de aceptación"))
    for duplicate in duplicates(spec_requirements):
        findings.append(Finding("ERROR", spec_path, f"ID de requisito duplicado: {duplicate}"))

    if approved and not parked:
        for required in (plan_path, tasks_path):
            if not required.exists():
                findings.append(Finding("ERROR", required, "falta para una spec aprobada"))
    elif not approved and (plan_path.exists() or tasks_path.exists()) and not parked:
        findings.append(Finding("WARN", component, "hay plan/tasks pero la spec no contiene aprobación canónica"))
    if parked and (plan_path.exists() or tasks_path.exists()):
        findings.append(Finding("WARN", component, "la idea 999 aparcada debería conservar solo spec.md hasta aprobarse"))

    if tasks_path.exists():
        tasks = read(tasks_path)
        task_ids = ids(TASK_DEF_RE, tasks)
        for duplicate in duplicates(task_ids):
            findings.append(Finding("ERROR", tasks_path, f"ID de tarea duplicado: {duplicate}"))
        covered = referenced_requirements(tasks)
        if re.search(r"^\s*\|\s*T-\d{3}\s*\|.*\|\s*Todos\s*\|", tasks, re.MULTILINE | re.IGNORECASE):
            covered.update(spec_requirements)
        for requirement in sorted(set(spec_requirements) - covered):
            findings.append(Finding("WARN", tasks_path, f"{requirement} no aparece trazado en tasks.md"))
        if "| Estado |" not in tasks and "| Estado|" not in tasks:
            findings.append(Finding("WARN", tasks_path, "no se detectó columna Estado"))

    index_path = specs / "README.md"
    if component_id != "999" and index_path.exists():
        index = read(index_path)
        if component.name not in index:
            findings.append(Finding("WARN", index_path, f"no referencia {component.name}"))

    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="raíz del proyecto o su carpeta specs")
    parser.add_argument("--strict", action="store_true", help="tratar advertencias como fallos")
    args = parser.parse_args()

    root = args.root.resolve()
    specs = root if root.name == "specs" else root / "specs"
    findings: list[Finding] = []

    if not specs.is_dir():
        print(f"ERROR: no existe la carpeta specs: {specs}")
        return 2
    for required in (specs / "constitution.md", specs / "README.md"):
        if not required.exists():
            findings.append(Finding("ERROR", required, "falta artefacto raíz"))

    components = sorted(path for path in specs.iterdir() if path.is_dir() and COMPONENT_RE.match(path.name))
    if not components:
        findings.append(Finding("WARN", specs, "no se encontraron componentes NNN-nombre"))
    for component in components:
        findings.extend(validate_component(component, specs))

    errors = sum(item.level == "ERROR" for item in findings)
    warnings = sum(item.level == "WARN" for item in findings)
    for item in findings:
        print(f"{item.level}: {relative(item.path, root)}: {item.message}")
    print(f"SDD: {len(components)} componentes, {errors} errores, {warnings} advertencias")

    if errors or (args.strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
