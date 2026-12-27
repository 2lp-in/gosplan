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
# Mutação (ph7): mutantes das regras de contrato devem ser detectados
python3 -c '
import copy, tomllib
with open("'"$ROOT_DIR"'/rules.toml", "rb") as f:
    rules = tomllib.load(f).get("rules", {})
def detected(mut):
    try:
        assert "GOSPLAN-014" in mut and "GOSPLAN-015" in mut
        assert "docs/openapi.yaml" in mut["GOSPLAN-014"]["script"]
        assert "deny_unknown_fields" in mut["GOSPLAN-015"]["script"]
        return False
    except AssertionError:
        return True
m1 = copy.deepcopy(rules); del m1["GOSPLAN-014"]
assert detected(m1), "Mutante sem GOSPLAN-014 nao detectado"
m2 = copy.deepcopy(rules); m2["GOSPLAN-015"]["script"] = m2["GOSPLAN-015"]["script"].replace("deny_unknown_fields", "allow_unknown")
assert detected(m2), "Mutante sem deny_unknown_fields nao detectado"
m3 = copy.deepcopy(rules); m3["GOSPLAN-014"]["script"] = m3["GOSPLAN-014"]["script"].replace("docs/openapi.yaml", "docs/api.yaml")
assert detected(m3), "Mutante sem docs/openapi.yaml nao detectado"
print("OK: mutantes de contrato detectados (ph7)")
'
