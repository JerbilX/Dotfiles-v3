---
name: issue-driven-workflow
description: >-
  Orchestrate task traceability and Git lifecycle using GitHub Issues, ephemeral branches off `dev`, Pull Requests, and stable releases to `main`. ACTIVATE ONLY when there is an explicit instruction to implement/execute changes, initialize repositories, create branches, commit code, open/merge PRs, or promote `dev` to `main`. Do NOT activate for backlog intake or issue refinement without an explicit execution order (use `issue-refiner` instead). Operates 100% natively with standard `git` and `gh` CLI without external custom scripts.
---

# Issue-Driven Workflow (`dev` -> `main` + SemVer Tags)

Checklist operativo para ciclo de vida Git y trazabilidad por Issues (100% nativo con `git` y `gh`).

> [!IMPORTANT]
> **Comandos Auto-Aprobables:** Nunca encadenes comandos de red (`gh ...`, `git fetch`, `git push`, `git pull`) con `&&`, `;` o `||`; ejecútalos como llamadas individuales puras. Agrupa solo comandos locales sin riesgo (`git add ... && git commit -m "..."`).

## Ceremonia y Modo de Ejecución
- **N1:** Inline solo si es **1 tarea trivial (<= 5–6 turnos)**; en lotes (`2+`) o mayor recorrido, usar subagente acotado. **Vía rápida en vivo (UI/In-Game):** tras editar en la rama efímera y pasar tests locales, avisar al usuario para probar en vivo antes de documentar/empaquetar/abrir PR.
- **N2:** Issue completa + validación `adr-manager` antes de codificar.

## Checklist E2E (`1 -> 7`)
1. **Issue:**
   - Existente: `gh issue view <id>` *(prohibido repetir `gh issue view`, `git fetch` o `git status` en subagente PM si ya recibió el cuerpo y `pre-task`)*.
   - Nueva N1: `gh issue create --title "<tipo>(<alcance>): <desc>" --body "**Ceremony:** N1\n**Model:** fast (Gemini Helium Medium)\n\n<Desc y verificación>"`.
   - Nueva N2 / extensa: escribir `.issue_body` (`**Ceremony:**`, `**Model:**`, `### Contexto / Problema`, `### Objetivos Técnicos`, `### Criterios de Aceptación`), `gh issue create --title "..." --body-file .issue_body`, y `rm -f .issue_body`.
2. **Rama desde `dev`** *(omitir si PM ejecutó `pre-task`)*:
   - `git fetch --prune origin`
   - `git switch --no-track -c <feat|fix>/issue-<id>-<slug> origin/dev`
3. **Diseño / ADR (solo N2):** Aplicar `adr-manager` antes de editar código (omitir en N1 o enfoque ya acordado).
4. **Código y Verificación Local:**
   - **Delegación a OpenCode (opcional, `opencode-delegate`):** Si la tarea se delega a OpenCode (`ADR-0003`), activar `opencode-delegate` sobre esta rama. **Exclusión de edición concurrente:** Antigravity NO edita archivos mientras OpenCode esté ejecutando; al terminar, retoma el control para auditar el `diff`, correr los checks locales de forma independiente y publicar el veredicto en la Issue.
   - **Lectura guiada por alcance:** si la Issue lista los módulos afectados, leer inicialmente solo esos archivos (`rg -n`/`grep -rn` puntual para referencias cruzadas) y diferir locales secundarios y `README`/manuales al momento de editarlos.
   - Editar con `edit_file`. Si aplica ADR `accepted`, agregar `# Ref: docs/adr/NNNN-...` (o `-- Ref:` / `// Ref:`).
   - Todo `feat`/`fix` en repo con `tests/` debe agregar/actualizar al menos un test dirigido (o justificar `No-Test-Reason: <motivo>` en el PR).
   - Ejecutar **tras la última edición** en prioridad: `./scripts/check.sh` > `make check` > `./build.sh check` > runners nativos, observando la salida real.
   - **Impacto Cruzado (opcional):** Antes de cerrar cambios o abrir PR, si existe `$GEMINI_CONFIG_DIR/ECOSYSTEM_MAP.md` (por defecto `~/.gemini/config/ECOSYSTEM_MAP.md`) con entradas activas (filas no comentadas) que coincidan con el repositorio o rutas modificadas, alertar al Arquitecto y registrar los repositorios impactados en el PR.
5. **Commit y Push:**
   - Si el repo versiona artefactos entregables (`x.y.z`), ejecutar bump de patch (p. ej. `./scripts/bump-version.sh --only-if-packaged`) antes del commit.
   - `git add <rutas> && git commit -m "<tipo>(<alcance>): <desc>"` *(usar `.commit_msg` + `-F` solo si es multilínea complejo; agrupar limpiezas locales como `rm -f .commit_msg` o `git status` con el comando local contiguo para evitar turnos sueltos)*.
   - `git push -u origin <rama>`
6. **PR a `dev`:**
   - N1 simple: `gh pr create --base dev --title "..." --body "### Resumen de Cambios\n- ...\n\n### Verificación\n- \`<cmd>\`: exit \`<code>\` — <resumen>\n\nCloses #<id>"`.
   - N2 / extenso: escribir `.pr_body` (incluyendo obligatoriamente `### Verificación` o `### Verification`, y `No-Test-Reason:` si aplica), `gh pr create --base dev --title "..." --body-file .pr_body`, y agrupar `rm -f .issue_body .commit_msg .pr_body` / `git status` con el comando local contiguo.
   - Esperar confirmación del usuario para mergear, salvo riesgo real o pedido explícito (Paso 6.5).
6.5. **Auditoría Pre-Merge (`pr-reviewer` — solo riesgo real o pedido explícito):**
   - Confirmar primero que el cuerpo del PR cumpla la política (`### Verificación` / `### Verification`) y que `pr-policy` no haya fallado antes de invocar `pr-reviewer`.
   - Activar **únicamente** ante cambios de arquitectura, persistencia/esquemas, seguridad/protocolos o pedido del Arquitecto (no por conteo de archivos/líneas).
   - Definir/invocar subagente limpio `pr-staff-reviewer` (`EnableWriteTools: true`, `EnableMCPTools: false`, `EnableSubagentTools: false`; prohibido `self`; paridad con `**Model:**` de la Issue según la tabla canónica de `skills/issue-refiner/SKILL.md`: `"inherit"` si la sesión ya corre en `fast` o `"flash"` si corre en un modelo superior cuando la Issue es `fast`, e `"inherit"` si declara `balanced` o `deep`). La verificación independiente de código delegado a OpenCode (`ADR-0003`) usa el perfil base `fast` (salvo que la Issue declare `balanced` o `deep`, en cuyo caso prevalece la paridad con `**Model:**`); las revisiones en perfil `balanced` se centralizan en el gate opcional pre-release (`dev -> main`, ver sección siguiente).
   - Si `REQUEST_CHANGES`: corregir y re-auditar **el delta reutilizando el mismo subagente vía `send_message`** (escalar `fast -> balanced` solo si rebota). Si `APPROVE`: reportar y esperar confirmación (en `/goal` continuar).
7. **Merge y Cierre (tras aprobación del usuario):**
   - Si existe `.github/workflows/check.yml`, validar `gh pr checks <pr_id>` (*fail-loud*: abortar si vacío, pendiente o fallido).
   - Llamadas individuales de red: `gh pr merge <pr_id> --squash --delete-branch`, `gh issue close <issue_id> --reason completed`, `git pull --prune --ff-only`. Agrupar limpiezas y cambios locales (`git switch dev`, `git branch -D <rama>`, `rm -f .issue_body .commit_msg .pr_body`, `git status`) con el comando local contiguo.
   - **Seguimiento Post-Merge de Impacto Cruzado (opcional):** Si el PR mergeado declaró Impacto Cruzado según `$GEMINI_CONFIG_DIR/ECOSYSTEM_MAP.md`, tras cerrar la Issue el agente debe ejecutar o proponer explícitamente al Arquitecto la verificación/sincronización en el repositorio destino conforme a la columna `"Acción Requerida"` (manteniendo la frontera de `ADR-0004` sin acoplar scripts ni CI públicos a repositorios privados locales).

## Promoción `dev -> main`: Delta Previo y Revisión Opcional

Al solicitar promover `dev -> main`, antes de abrir el Release PR:

1. **Resumen del delta:** sincronizar `origin` (`git fetch --prune origin`) y presentar al Arquitecto el resumen de `origin/main..origin/dev` (`git log --oneline origin/main..origin/dev` y `git diff --stat origin/main..origin/dev`).
2. **Dos opciones explícitas:**
   - **(1) Promover directo:** continuar con el procedimiento de Release PR y Tag SemVer.
   - **(2) Revisión opcional en perfil `balanced`:** crear una conversación nueva siguiendo el skill nativo `conversations` (`ConversationService/CreateConversation`) con `$ANTIGRAVITY_PROJECT_ID` (sin hardcodear IDs ni rutas; `ADR-0004`) y el parámetro `model` correspondiente al perfil `balanced` en la tabla canónica de [`skills/issue-refiner/SKILL.md`](../issue-refiner/SKILL.md), sin cambiar el selector de modelo de la UI. La revisión es de solo lectura sobre `origin/main..origin/dev` (y sobre el reporte de `codebase-auditor` si existe).
3. **Carácter advisory:** la revisión en perfil `balanced` es informativa; no bloquea la promoción si el Arquitecto decide omitirla ni modifica el Release PR directo. Si se ejecuta, reportar su resultado antes de continuar.
4. **Desacople de modelos:** este flujo referencia únicamente perfiles abstractos (`fast` / `balanced`) delegando los identificadores concretos en [`skills/issue-refiner/SKILL.md`](../issue-refiner/SKILL.md).

## Estándar de Workflows en Repositorios (`main` + `dev`)
Durante la inicialización o bootstrap de un repositorio, verificar que cumpla este estándar mínimo:
- **Ramas:** `main` como rama por defecto e integración en `dev`.
- **`.github/workflows/check.yml`:** CI adaptado al stack del repo (con permisos mínimos de solo lectura), requerido para habilitar `gh pr checks` y `pm-agent land --wait`.
- **`.github/workflows/close-issues-on-dev.yml`:** copiado desde la plantilla canónica [`resources/close-issues-on-dev.yml`](./resources/close-issues-on-dev.yml) (`pull_request: types: [closed]` en `branches: [dev]`, `permissions: issues: write`, `actions/github-script@v7`). Mantenerlo separado de `check.yml` por principio de mínimo privilegio.
- Si falta cualquiera de los dos workflows en un repo existente, proponer o crear una Issue para incorporarlos.

## Releases, Rollback y Casos Especiales
Para promoción `dev -> main` + Tag SemVer, aprovisionamiento inicial, observaciones de Code Review, spikes sin código y rollbacks: [`references/operations-and-recovery.md`](./references/operations-and-recovery.md).
