# Especificação Técnica — Publicação Contínua do Site `gosplan.2lp.in` (#14)

## 1. Contexto e Motivação
O site estático do GOSPLAN (`./site`, incluindo `site/1.1.0/RULES.md` e `site/1.1.0/RULES.toml`) estava ausente da esteira de publicação contínua e ainda não possuía Worker nem domínio customizado provisionados na Cloudflare (`gosplan.2lp.in` falhava na resolução DNS). Isso quebrava o carregamento em cascata da metanorma GOST v3.1.0, cuja camada estratégica aponta para `https://gosplan.2lp.in/1.1.0/RULES.toml`.

Três lacunas causavam esse estado:
1. `.forgejo/workflows/ci.yml` continha apenas o job `test`, sem o job `deploy-site` executando `cccp package upload site`.
2. `.gost/delivery.toml` omitia `domain = "gosplan.2lp.in"` na seção `[sites]`.
3. `site/_headers` não existia para definir cabeçalhos básicos de segurança HTTP.

## 2. Alternativas Descartadas e Decisões (para a Natasha)
- **Descartado:** invocar `wrangler` diretamente a partir do workflow do Forgejo Actions ou usar Cloudflare Pages legado via push de branch órfã. No ecossistema GOST/Kombinat, a publicação de sites estáticos deve ser desacoplada: o CI envia o bundle via `cccp package upload site` para Generic Packages no Gambi, e o Kombinat publica os Cloudflare Workers Static Assets mediante webhook.
- **Adotado:** replicar exatamente o padrão de `gost` e `gost-profile-lilya` (`deploy-site` em `gambi.2lp.in/lumen/gost-ci-shell:latest`, `domain = "gosplan.2lp.in"` em `.gost/delivery.toml` e `site/_headers`).
- **Rastreamento de `.gost/delivery.toml`:** adicionada exceção `!.gost/delivery.toml` no `.gitignore` para que o manifesto de entrega seja versionado e disponibilizado no checkout limpo do runner de CI (sem isso, `cccp package upload site` e `test_ci_deploy_site.sh` falhariam no runner).

## 2A. Adoção do modelo `ci_ready` (#36, filho do lumen/gost#109)

Decisão da Lumen em 2026-12-27 (registrada no lumen/gost#109): vale o
**refinamento `ci_ready`**, o mesmo desenho que o §10.9 do GOST normatiza
e que a Banca já opera. A publicação do site deste repo migra do caminho
antigo (pacote no registro da Gambi + webhook do Forgejo) para:

1. **`.gost/delivery.toml`** — a frente `[sites]` declara `name = "gosplan"`
   e `manifest_url = "https://github.com/lumenpink/gosplan/releases/latest/download/ci-manifest.json"`.
   A declaração é o interruptor: sem `manifest_url`, o Kombinat segue pelo
   caminho antigo; sem fallback silencioso entre os dois.
2. **`.github/workflows/ci.yml`** — em push de tag `v*` (publicação de repo
   normativo só em tag, gost#57): job que monta o bundle do site (o mesmo
   `site.tar.gz` que o `cccp package upload site` produz), publica como
   asset da release da tag, monta o descritor do artefato (location +
   sha256) e, como fase final, o job `notify` no molde canônico do cccp
   (gossnab#112/#120/#124): monta o `ci-manifest.json` (`{repo, sha,
   artifacts}`), publica na release `latest` (`gh release upload latest
   --clobber`) e notifica o Gossnab **uma única vez por (repo, SHA)** com o
   token OIDC efêmero do run. Endpoint/audiência do Gossnab por variáveis
   do repo (`GOSSNAB_URL`/`GOSSNAB_AUDIENCE`): sem as variáveis, o job é
   pulado como verde — clone fora da fábrica roda a esteira inteira verde.
3. **Gossnab é informação/validação; Kombinat é o passo derradeiro**
   (§10.9 do GOST): o Gossnab valida repo, SHA e descritores e despacha;
   quem entrega é o Kombinat, só sobre o SHA aprovado do manifesto.

**Ordem obrigatória (não inverter):** o job `deploy-site` do
`.forgejo/workflows/ci.yml` só sai **depois** da prova de aceite viva —
um selo deste repo publicado de ponta a ponta pelo caminho novo (tag →
checks verdes → bundle na release da tag → manifesto na release `latest`
→ despacho `cd` no Gossnab casando o SHA → Kombinat entrega →
`versions.json` público servindo a versão nova, sem pacote novo no
registro da Gambi). A prova viva depende do deploy do tulipa-infra#228
(notify OIDC em produção); a adoção (workflow + `delivery.toml`) pode
mergear antes dela. Enquanto a prova não pousa, o `deploy-site` permanece
e o teste `tests/test_ci_deploy_site.sh` segue válido; a nova esteira é
auditada por `tests/test_ci_ready_site.sh`.

## 3. Critérios de Aceite (DD-TDD)
1. **Fase 4 (Red Test):** `tests/test_ci_deploy_site.sh` falha enquanto o workflow, `delivery.toml` e `site/_headers` não estiverem configurados.
2. **Fase 5 (Green Implement):** job `deploy-site`, `domain = "gosplan.2lp.in"` e `site/_headers` adicionados; toda a suíte `tests/*.sh` e `cccp check --strict` passam.
3. **Fase 7 (Mutation Test):** mutações removendo `cccp package upload site` ou injetando `wrangler` são detectadas pelo teste.
