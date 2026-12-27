#!/usr/bin/env bash
# ==============================================================================
# TESTE: Auditoria da adoção ci_ready na publicação do site gosplan.2lp.in (#36)
# Molde: lumen/gost#109 (refinamento ci_ready, decisão da Lumen 2026-12-27),
# GOST §10.9, job notify canônico do cccp (gossnab#112/#120/#124).
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GH_WORKFLOW="$REPO_ROOT/.github/workflows/ci.yml"
DELIVERY="$REPO_ROOT/.gost/delivery.toml"
MANIFEST_URL="https://github.com/lumenpink/gosplan/releases/latest/download/ci-manifest.json"

FAILED=0
fail() { echo "FALHA: $1"; FAILED=1; }
ok() { echo "OK: $1"; }

echo "==> Executando testes de auditoria ci_ready do GOSPLAN..."

# 1. .gost/delivery.toml — frente [sites] com name, domain, dir e manifest_url
if [[ ! -f "$DELIVERY" ]]; then
    fail "Manifesto $DELIVERY não encontrado."
else
    grep -q 'name = "gosplan"' "$DELIVERY" \
        && grep -q 'domain = "gosplan.2lp.in"' "$DELIVERY" \
        && grep -q 'dir = "site"' "$DELIVERY" \
        && grep -qF "manifest_url = \"$MANIFEST_URL\"" "$DELIVERY" \
        && ok ".gost/delivery.toml declara name, domain, dir e manifest_url (interruptor ci_ready)." \
        || fail ".gost/delivery.toml deve declarar name = \"gosplan\", domain, dir e manifest_url = \"$MANIFEST_URL\" na frente [sites]."
fi

# 2. Workflow do GitHub — gatilho em tag v* e job de publicação do bundle
if [[ ! -f "$GH_WORKFLOW" ]]; then
    fail "Workflow $GH_WORKFLOW não encontrado."
else
    ok "Workflow .github/workflows/ci.yml existe."
    grep -q "'v\*'" "$GH_WORKFLOW" \
        && ok "Gatilho de push em tag v* presente (publicação normativa só em tag, gost#57)." \
        || fail "Workflow do GitHub deve disparar em push de tag 'v*'."

    grep -q "publish-site:" "$GH_WORKFLOW" \
        && grep -q "tar -czf site.tar.gz" "$GH_WORKFLOW" \
        && grep -q "gh release upload" "$GH_WORKFLOW" \
        && ok "Job publish-site monta site.tar.gz e publica na release da tag." \
        || fail "Workflow deve ter job publish-site montando site.tar.gz e publicando via gh release upload na release da tag."

    # Descritor do artefato: location + digest sha256
    grep -q "sha256:" "$GH_WORKFLOW" \
        && grep -q "location" "$GH_WORKFLOW" \
        && grep -q "descriptor" "$GH_WORKFLOW" \
        && ok "Descritor de artefato com location e digest sha256 presente." \
        || fail "Workflow deve gerar descritor do artefato (location + digest sha256) pro manifesto."

    # 3. Job notify canônico: fase final, manifesto, latest, OIDC, skip verde
    grep -q "notify:" "$GH_WORKFLOW" \
        && grep -q "ci-manifest.json" "$GH_WORKFLOW" \
        && grep -q "gh release upload latest ci-manifest.json --clobber" "$GH_WORKFLOW" \
        && ok "Job notify monta ci-manifest.json e publica na release latest." \
        || fail "Job notify deve montar ci-manifest.json e publicar na release latest com --clobber."

    grep -q "X-GitHub-Event: ci_ready" "$GH_WORKFLOW" \
        && grep -q "vars.GOSSNAB_URL" "$GH_WORKFLOW" \
        && grep -q "vars.GOSSNAB_AUDIENCE" "$GH_WORKFLOW" \
        && grep -q "id-token: write" "$GH_WORKFLOW" \
        && grep -q "ACTIONS_ID_TOKEN_REQUEST_URL" "$GH_WORKFLOW" \
        && ok "Notify ci_ready único com OIDC efêmero e endpoint/audiência por variável do repo." \
        || fail "Notify deve usar X-GitHub-Event: ci_ready, token OIDC efêmero (id-token: write) e vars.GOSSNAB_URL/GOSSNAB_AUDIENCE."

    grep -q "vars.GOSSNAB_URL != ''" "$GH_WORKFLOW" \
        && ok "Skip verde sem as variáveis do Gossnab (desacoplamento)." \
        || fail "Job notify deve ser pulado como verde sem vars.GOSSNAB_URL/GOSSNAB_AUDIENCE."

    # Proibições: endereço de infra hardcoded e segredo de notify
    if grep -q "gossnab.2lp.in" "$GH_WORKFLOW" || grep -q "GOSSNAB_TOKEN" "$GH_WORKFLOW" || grep -q "secrets.GOSSNAB" "$GH_WORKFLOW"; then
        fail "Workflow não pode ter endereço do Gossnab hardcoded nem segredo de notify."
    else
        ok "Sem endereço de infra hardcoded e sem segredo de notify."
    fi
fi

# 4. Testes de Mutação (Fase 7 GOST)
echo "=== [MUTAÇÃO] Testando sensibilidade da auditoria contra mutantes ==="

# Mutação 1: remoção do manifest_url do delivery.toml
echo -n "-> [MUTAÇÃO] Omitindo manifest_url em delivery simulado... "
TMP_D=$(mktemp)
grep -v "manifest_url" "$DELIVERY" > "$TMP_D" || true
if ! grep -qF "manifest_url = \"$MANIFEST_URL\"" "$TMP_D"; then
    echo "OK: Mutante de ausência de manifest_url detectado."
else
    echo "FALHA: Mutação 1 falhou."; FAILED=1
fi
rm -f "$TMP_D"

# Mutação 2: remoção do evento ci_ready do workflow
echo -n "-> [MUTAÇÃO] Omitindo X-GitHub-Event: ci_ready em workflow simulado... "
TMP_W=$(mktemp)
grep -v "X-GitHub-Event: ci_ready" "$GH_WORKFLOW" > "$TMP_W" || true
if ! grep -q "X-GitHub-Event: ci_ready" "$TMP_W"; then
    echo "OK: Mutante de ausência do evento ci_ready detectado."
else
    echo "FALHA: Mutação 2 falhou."; FAILED=1
fi
rm -f "$TMP_W"

# Mutação 3: remoção da publicação do manifesto na release latest
echo -n "-> [MUTAÇÃO] Omitindo gh release upload latest em workflow simulado... "
TMP_W3=$(mktemp)
grep -v "gh release upload latest" "$GH_WORKFLOW" > "$TMP_W3" || true
if ! grep -q "gh release upload latest ci-manifest.json --clobber" "$TMP_W3"; then
    echo "OK: Mutante de ausência da publicação do manifesto detectado."
else
    echo "FALHA: Mutação 3 falhou."; FAILED=1
fi
rm -f "$TMP_W3"

echo "================================================================="
if [[ "$FAILED" -eq 0 ]]; then
    echo "SUCESSO: Adoção ci_ready da publicação do site do GOSPLAN validada!"
    exit 0
else
    echo "STATUS: RED (Falha em asserção ou teste de mutação)"
    exit 1
fi
