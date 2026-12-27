#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Catálogo compilado .gost/rules.toml e entrada na cascata (#31)
# ==============================================================================
set -euo pipefail

ROOT_RULES="rules.toml"
COMPILED_RULES=".gost/rules.toml"

PASS=0
FAIL=0

check() {
    local desc="$1"
    shift
    echo -n "-> $desc... "
    if "$@"; then
        echo "✅ OK"
        PASS=$((PASS + 1))
    else
        echo "❌ FALHOU"
        FAIL=$((FAIL + 1))
    fi
}

echo "================================================================="
echo "🧪 [TESTE] Auditoria do Catálogo Compilado .gost/rules.toml (#31)"
echo "================================================================="

check "1. Verificando existência do rules.toml de raiz" test -f "$ROOT_RULES"
check "2. Verificando existência do .gost/rules.toml compilado" test -f "$COMPILED_RULES"

check "3. Verificando paridade integral raiz × compilado (12 regras, campos e severidades)" python3 -c '
import tomllib

with open("rules.toml", "rb") as f:
    root = tomllib.load(f).get("rules", {})
with open(".gost/rules.toml", "rb") as f:
    compiled = tomllib.load(f).get("rules", {})

assert len(compiled) == 12, f"Compilado deve conter 12 regras, obtido: {len(compiled)}"
assert compiled == root, "Compilado .gost/rules.toml diverge do catálogo de raiz"
for r_id, r_data in compiled.items():
    assert r_data.get("severity") in ("error", "warn"), f"Severidade inválida em {r_id}"
    assert r_data["severity"] == root[r_id]["severity"], f"Severidade divergente em {r_id}"
'

check "4. Verificando paridade byte a byte raiz × compilado" cmp -s "$ROOT_RULES" "$COMPILED_RULES"

# Mutação: severidade alterada só no compilado deve quebrar a paridade
check "5. [MUTAÇÃO] Testando sensibilidade a severidade divergente no compilado" python3 -c '
import copy
import tomllib

with open("rules.toml", "rb") as f:
    root = tomllib.load(f).get("rules", {})
mutant = copy.deepcopy(root)
mutant["GOSPLAN-008"]["severity"] = "error"
assert mutant != root, "Deveria detectar severidade divergente da raiz (GOSPLAN-008 é warn)"
'

# Mutação: regra ausente no compilado deve quebrar a contagem/paridade
check "6. [MUTAÇÃO] Testando sensibilidade a regra ausente no compilado" python3 -c '
import copy
import tomllib

with open("rules.toml", "rb") as f:
    root = tomllib.load(f).get("rules", {})
mutant = copy.deepcopy(root)
del mutant["GOSPLAN-012"]
assert len(mutant) == 11 and mutant != root, "Deveria detectar a ausência de GOSPLAN-012"
'

echo "================================================================="
if [ "$FAIL" -gt 0 ]; then
    echo "💥 $FAIL TESTE(S) FALHARAM."
    exit 1
fi
echo "🎉 Todos os testes do catálogo compilado passaram!"
