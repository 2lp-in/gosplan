#!/usr/bin/env bash
# ==============================================================================
# TESTE: Regras de contrato de API GOSPLAN-014 e GOSPLAN-015 (#30)
# ==============================================================================
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 -c '
import tomllib
with open("'"$ROOT_DIR"'/rules.toml", "rb") as f:
    rules = tomllib.load(f).get("rules", {})
assert "GOSPLAN-014" in rules, "GOSPLAN-014 ausente"
assert rules["GOSPLAN-014"]["name"] == "PROVIDER-OPENAPI-31-TYPE-FIRST"
assert "docs/openapi.yaml" in rules["GOSPLAN-014"]["script"]
assert "docs/openapi.yml" in rules["GOSPLAN-014"]["script"], "GOSPLAN-014 deve vedar docs/openapi.yml concorrente"
assert "GOSPLAN-015" in rules, "GOSPLAN-015 ausente"
assert rules["GOSPLAN-015"]["name"] == "CONSUMER-EXTERNAL-SNAPSHOT-STRICT"
assert "docs/external" in rules["GOSPLAN-015"]["script"]
assert "deny_unknown_fields" in rules["GOSPLAN-015"]["script"]
print("OK: regras de contrato GOSPLAN-014 e GOSPLAN-015 presentes e mecanizadas")
'
