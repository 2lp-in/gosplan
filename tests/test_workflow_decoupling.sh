#!/usr/bin/env bash
# TESTE: Regra GOSPLAN-016 — workflows desacoplados da infra do operador (#32)
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 -c '
import tomllib
with open("'"$ROOT_DIR"'/rules.toml", "rb") as f:
    rules = tomllib.load(f).get("rules", {})
assert "GOSPLAN-016" in rules, "GOSPLAN-016 ausente"
assert rules["GOSPLAN-016"]["name"] == "CI-WORKFLOW-DECOUPLING"
assert ".github/workflows/ci.yml" in rules["GOSPLAN-016"]["script"]
assert "2lp" in rules["GOSPLAN-016"]["script"], "GOSPLAN-016 deve vedar endereco da infra do operador"
with open("'"$ROOT_DIR"'/SPEC.md", encoding="utf-8") as f:
    spec = f.read()
assert "Desacoplamento dos Workflows" in spec
assert "clone limpo" in spec.lower()
print("OK: GOSPLAN-016 presente e clausula do clone limpo verde registrada")
'
