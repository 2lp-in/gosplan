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
# Mutação (ph7): mutantes da regra de desacoplamento devem ser detectados
python3 -c '
import copy, tomllib
with open("'"$ROOT_DIR"'/rules.toml", "rb") as f:
    rules = tomllib.load(f).get("rules", {})
def detected(mut):
    try:
        assert "GOSPLAN-016" in mut
        assert ".github/workflows/ci.yml" in mut["GOSPLAN-016"]["script"]
        assert "2lp" in mut["GOSPLAN-016"]["script"]
        return False
    except AssertionError:
        return True
m1 = copy.deepcopy(rules); del m1["GOSPLAN-016"]
assert detected(m1), "Mutante sem GOSPLAN-016 nao detectado"
m2 = copy.deepcopy(rules); m2["GOSPLAN-016"]["script"] = m2["GOSPLAN-016"]["script"].replace("2lp", "example")
assert detected(m2), "Mutante sem vedacao 2lp nao detectado"
print("OK: mutantes de desacoplamento detectados (ph7)")
'
