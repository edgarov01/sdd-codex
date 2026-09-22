#!/usr/bin/env python3
"""Resolve and run the shared SDD validator with a local fallback."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import subprocess
import sys


RELATIVE_VALIDATOR = Path("scripts") / "validate_sdd.py"


def _absolute_sdd_home() -> Path | None:
    raw = os.environ.get("SDD_HOME", "")
    if not raw.strip():
        return None
    path = Path(raw)
    # pathlib on Windows rejects drive-relative paths such as C:relative;
    # also reject root-relative and user-relative forms before any expansion.
    if not path.is_absolute() or (path.drive == "" and path.root != ""):
        raise ValueError(f"SDD_HOME debe ser una ruta absoluta: {raw}")
    return path.expanduser().resolve()


def validator_candidates() -> list[Path]:
    candidates: list[Path] = []
    configured = _absolute_sdd_home()
    if configured is not None:
        candidates.append(configured / RELATIVE_VALIDATOR)
    candidates.append(Path.home().resolve() / ".sdd" / RELATIVE_VALIDATOR)
    candidates.append(Path(__file__).resolve().parent / "validate_sdd.py")

    unique: list[Path] = []
    seen: set[str] = set()
    for candidate in candidates:
        normalized = candidate.resolve()
        key = os.path.normcase(str(normalized))
        if key not in seen:
            seen.add(key)
            unique.append(normalized)
    return unique


def resolve_validator() -> tuple[Path, list[Path]]:
    candidates = validator_candidates()
    for candidate in candidates:
        if candidate.is_file():
            return candidate, candidates
    checked = "\n".join(f"  - {path}" for path in candidates)
    raise FileNotFoundError(
        "No se encontro scripts/validate_sdd.py. Rutas comprobadas:\n" + checked
    )


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Resolve SDD_HOME -> ~/.sdd -> local validator and run it."
    )
    parser.add_argument(
        "--resolve-only",
        action="store_true",
        help="Print the selected validator path without running it.",
    )
    args, forwarded = parser.parse_known_args()

    try:
        validator, _ = resolve_validator()
    except (ValueError, FileNotFoundError) as exc:
        print(str(exc), file=sys.stderr)
        return 2

    if args.resolve_only:
        print(validator)
        return 0

    print(f"SDD validator: {validator}", file=sys.stderr)
    completed = subprocess.run([sys.executable, str(validator), *forwarded], check=False)
    return completed.returncode


if __name__ == "__main__":
    raise SystemExit(main())
