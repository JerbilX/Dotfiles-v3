---
name: issue-driven-workflow
description: >-
  Orchestrate task traceability and Git lifecycle using GitHub Issues, ephemeral branches off `dev`, Pull Requests, and stable releases to `main`. ACTIVATE ONLY when there is an explicit instruction to implement/execute changes, initialize repositories, create branches, commit code, open/merge PRs, or promote `dev` to `main`. Do NOT activate for backlog intake or issue refinement without an explicit execution order (use `issue-refiner` instead). Operates 100% natively with standard `git` and `gh` CLI without external custom scripts.
---

# Issue-Driven Workflow (`dev` -> `main` + SemVer Tags)

Protocolo canónico para el manejo de Git, trazabilidad por GitHub Issues, ciclo de vida de ramas efímeras y promoción de versiones estables, operando de forma **100% nativa con `git` y `gh` CLI**.

---

## 1. Arquitectura de Ramas y Niveles de Ceremonia

### 1.1 Modelo Unificado de Ramas
```text
feat/issue-12-dialogos ──(PR: Squash Merge)──┐
                                             ▼
──────────────────────────────────────────> dev  ──(Release PR: Merge Commit)──> main [Tag: v0.1.0]
                                             ▲
fix/issue-15-savedvars ──(PR: Squash Merge)──┘
```

1. **`main` (Rama Estable / Releases):**
   - Contiene únicamente versiones probadas y estables.
   - Prohibido hacer commits directos o abrir PRs de tareas individuales hacia `main`.
   - Solo recibe código desde `dev` mediante un **Release PR** aprobado por el usuario, acompañado de un Tag SemVer (`vX.Y.Z`).
2. **`dev` (Rama de Integración Continua):**
   - Es la rama activa del día a día.
   - Si en un repositorio aún no existe la rama `dev`, el agente la crea a partir de `main` antes de iniciar la primera tarea (`git switch -c dev main && git push -u origin dev`).
3. **Ramas Efímeras de Tarea (`feat/` y `fix/`):**
   - Todo cambio de desarrollo se aísla en una rama creada desde `origin/dev`:
     - Nuevas funcionalidades, mejoras o refactors: `feat/issue-<id>-<slug>`
     - Corrección de bugs o parches: `fix/issue-<id>-<slug>`

### 1.2 Niveles de Ceremonia (`N0 / N1 / N2`)
- **N0 (Consultas, exploración, dudas de arquitectura o pruebas en `scratch/`):**
   - No requiere Issue ni creación de ramas.
- **N1 (Cambios acotados, fixes rápidos, iteraciones de UI/UX sobre capturas o ajustes de comportamiento sin impacto arquitectónico):**
   - Issue breve (1 a 3 líneas), rama efímera desde `dev`, implementación directa con `edit_file` (sin plan bloqueante ni ADR), validación rápida (`tests` + linter).
   - **Punto de equilibrio inline vs. subagente:** Al orquestar trabajo N1, ejecutar *inline* únicamente cuando sea **1 tarea trivial de <= 5–6 turnos**; para lotes (`2+` tareas) o tareas de mayor recorrido, delegar en un subagente acotado para preservar limpio el contexto del coordinador.
   - **Vía Rápida para Pruebas en Vivo (UI / In-Game):** Si el usuario está probando la aplicación/addon en vivo, una vez aplicados los cambios en la rama efímera y pasados los tests locales, **avisa inmediatamente al usuario para que pruebe en vivo** antes de invertir tiempo en redactar documentación adicional, empaquetar `.zip` o abrir el PR. Cuando el usuario confirme que el ajuste funciona como espera (o pida cerrar/mergear), se hace el commit final, PR y merge en un solo paso.
- **N2 (Funcionalidades nuevas desde cero, cambios de arquitectura/persistencia o introducción de nuevos módulos con ADR):**
   - Issue completa (Diagnóstico, Objetivos Técnicos y Criterios de Aceptación), validación de diseño/ADR con el usuario (`adr-manager`), rama efímera desde `dev`, implementación, validación, PR a `dev` y cierre.

---

## 2. Ciclo de Vida Diario por Tarea (E2E sobre `dev`)

> [!IMPORTANT]
> **Regla de Comandos Auto-Aprobables (Sin `&&` en comandos de red):**
> Nunca encadenes comandos de red (`gh ...`, `git fetch`, `git push`, `git pull`) con `&&`, `;` o `||` junto a otros comandos (como `rm -f` o `git switch`). En Antigravity, los operadores `&&` desactivan el *prefix-matching* de **"Always Allow"** y fuerzan a pedir permiso manual en cada ejecución. Ejecuta siempre cada comando `gh` o `git` remoto como una llamada individual pura, y ejecuta las operaciones locales (`git add`, `git commit`, `git switch`, `rm -f`) por separado en el sandbox.

```text
[1. Issue] ──> [2. Rama desde dev] ──> [3. Diseño/ADR] ──> [4. Código + Tests] ──> [5. Commit + Push] ──> [6. PR a dev] ──> [7. Merge + Cierre + Higiene]
```

### Paso 1: Ingesta o Creación de la Issue
- **Precondición:** Este flujo solo se ejecuta ante una orden explícita de implementación. Si el usuario planteó un bug, idea o mejora sin ordenar implementación, usar el skill `issue-refiner` y detenerse tras crear la(s) issue(s).
- **Si la Issue ya existe:** Leer su especificación con `gh issue view <id>` (incluyendo sus metadatos de cabecera `**Ceremony:**` y `**Model:**` si están presentes).
- **Si la tarea surge en el chat con orden explícita de implementación inmediata y aún no tiene Issue:**
  1. Redactar el cuerpo en `.issue_body` usando la herramienta nativa de escritura de archivos, incluyendo siempre en la cabecera los metadatos planos (según la tabla canónica de `skills/issue-refiner/SKILL.md`, sin depender de GitHub Labels):
     ```markdown
     **Ceremony:** <N1|N2>
     **Model:** <fast|balanced|deep> (<Modelo Concreto>)
     ```
     - Para **N1**: Descripción concisa del cambio y criterio de verificación.
     - Para **N2**: Secciones `### Contexto / Problema`, `### Objetivos Técnicos` y `### Criterios de Aceptación`.
  2. Crear la Issue con GitHub CLI (llamada individual sin `&&` para conservar el *prefix-match*):
     ```bash
     gh issue create --title "<tipo>(<alcance>): <descripción>" --body-file .issue_body
     ```
  3. Limpiar el archivo temporal en el paso local siguiente (`rm -f .issue_body`).
  4. *(Opcional - Tablero Projects v2)*: Si el repositorio utiliza un tablero central y no tiene auto-add activo, indexar con `gh project item-add <project_number> --owner @me --url <issue_url>` (usando `.repo-config.json` si existiera).

### Paso 2: Aislamiento en Rama Efímera desde `dev`
1. Sincronizar referencias remotas (llamada individual):
   ```bash
   git fetch --prune origin
   ```
2. Crear la rama efímera desacoplada directamente desde `origin/dev` (y aprovechar para borrar `.issue_body` si quedó del paso anterior):
   ```bash
   git switch --no-track -c <feat|fix>/issue-<id>-<slug> origin/dev
   ```

### Paso 3: Planificación y ADR (Solo N2)
- Si la tarea implica decisiones de arquitectura, esquemas de persistencia o contratos entre módulos, aplicar el skill `adr-manager` (consultar `docs/adr/` y acordar el diseño con el usuario antes de escribir código).
- En tareas N1 o cuando el usuario ya dio una orden ejecutiva directa tras acordar el enfoque en el chat, pasar directo al Paso 4.

### Paso 4: Desarrollo y Verificación Local
- Implementar los cambios utilizando las herramientas nativas de archivos (`edit_file` para archivos existentes).
- Si se implementó un ADR, incluir el comentario de trazabilidad (`-- Ref: docs/adr/NNNN-...` en Lua o `# Ref: docs/adr/NNNN-...` en Python) y asegurar que su estado esté en `status: accepted`.
- **Tests dirigidos en `feat` / `fix`:** Todo `feat` o `fix` que modifique código fuente en un repositorio con `tests/` debe agregar o actualizar al menos un test específico que cubra el criterio de verificación de la Issue. Si el cambio no admite test automatizado (p. ej., ajuste puramente visual o de entorno), justificarlo en el PR mediante `No-Test-Reason: <motivo>` (Paso 6).
- Ejecutar el entrypoint estándar de verificación del proyecto **después de la última edición** en orden de prioridad:
  1. `./scripts/check.sh`
  2. `make check`
  3. `./build.sh check`
  4. Runners nativos / linters del proyecto (`pytest`, `luajit tests/run.lua`, linters MCP, etc.)
  y confirmar con la salida real observada que todas las comprobaciones pasen sin errores (prohibido dar una verificación por aprobada sin salida real observada tras el último cambio).

### Paso 5: Commit Atómico y Push
1. **Bump de patch en artefactos (si aplica):** En repositorios con versionado de artefactos entregables (convención `x.y.z` sin sufijo `-dev`), verificar y ejecutar el bump de `z` (`x.y.z` → `x.y.(z+1)`) antes de commitear si el cambio toca artefactos entregables (p. ej., `./scripts/bump-version.sh --only-if-packaged` o el script equivalente del proyecto).
2. Agregar explícitamente los archivos modificados (evitar `git add .` a ciegas para no subir archivos residuales):
   ```bash
   git add <ruta1> <ruta2>
   ```
3. Escribir el mensaje Conventional Commits en `.commit_msg` mediante herramientas nativas de archivos y ejecutar el commit local:
   ```bash
   git commit -F .commit_msg
   ```
4. Publicar la rama en el remoto (llamada individual sin `&&`):
   ```bash
   git push -u origin <nombre-de-rama>
   ```

### Paso 6: Apertura del Pull Request hacia `dev`
1. Escribir el resumen técnico en `.pr_body` incluyendo la referencia de cierre `Closes #<id>`. Si un `feat` o `fix` no agrega ni actualiza tests por no admitir prueba automatizada, declarar explícitamente `No-Test-Reason: <motivo>` junto a `### Verificación`:
   ```markdown
   ### Resumen de Cambios
   - [Detalle conciso de lo implementado]

   ### Verificación
   - `<comando exacto>`: exit `<code>` — <conteo/resumen real de tests o linters>
   - `No-Test-Reason: <motivo>` *(solo si no admite test automatizado)*

   Closes #<id>
   ```
2. Crear el Pull Request apuntando explícitamente a la base `dev` (llamada individual sin `&&`):
   ```bash
   gh pr create --base dev --title "<tipo>(<alcance>): <descripción>" --body-file .pr_body
   ```
3. Limpiar los archivos temporales locales (`rm -f .issue_body .commit_msg .pr_body`).
4. En tareas **N1** (fuera de `/goal`), si el diff no excede el umbral (`<= 5` archivos y `<= 200` líneas fuera de `tests/` y `docs/`), reportar al usuario el enlace al PR y aguardar su confirmación para fusionar. Si excede cualquiera de esos límites (`> 5` archivos o `> 200` líneas fuera de `tests/`/`docs/`), el *fast-path* queda invalidado y es obligatorio ejecutar el Paso 6.5 (`pr-reviewer`).

### Paso 6.5: Auditoría Pre-Merge (`pr-reviewer`) — N2, `/goal` o N1 fuera de umbral
Si la tarea es **N2**, se está ejecutando bajo **`/goal`**, o es **N1** cuyo diff excede `> 5` archivos o `> 200` líneas fuera de `tests/`/`docs/`, antes de dar el PR por listo para merge:
1. **Delegar en Subagente Limpio y Acotado:** Definir (si no existe en la sesión) un subagente específico mediante `define_subagent` (`Name: "pr-staff-reviewer"`, `EnableWriteTools: true`, `EnableMCPTools: false`, `EnableSubagentTools: false`) en lugar de `TypeName: "self"` —los reviewers no requieren herramientas MCP ni subagentes, lo que recorta el piso estático de tokens por turno— e invocarlo con `invoke_subagent` (`TypeName: "pr-staff-reviewer"`, `Role: "PR Staff Reviewer"`, ajustando `Model` según el perfil de la tarea definido en `skills/issue-refiner/SKILL.md`: `"inherit"` para `fast` si la sesión ya corre en *Hydrogen Medium* o `"flash"` si corre en un modelo superior, `"inherit"` en sesión `balanced`, y `"pro"` o `"inherit"` para `deep`, evitando variantes *Orchestrator*) con contexto fresco (para evitar sesgo de autor), pasándole el path/repo y el número de PR recién creado, e instruyéndolo a leer y ejecutar el skill `pr-reviewer` publicando el review automáticamente en GitHub.
2. **Si el veredicto es `REQUEST_CHANGES`:**
   - Corregir los hallazgos `BLOCKER`, hacer commit y `git push` en la misma rama efímera, y volver a lanzar la auditoría hasta obtener `APPROVE` (si un blocker requiere decisión de diseño/arquitectura del usuario y no estás en `/goal`, consultar al usuario). Si la implementación fue ejecutada por un subagente `fast` y rebota en `pr-reviewer`, escalar automáticamente a `balanced` (*Gemini 4 Carbon Medium*) para resolver los hallazgos.
3. **Si el veredicto es `APPROVE`:**
   - **En tarea N2 normal:** Reportar al usuario el enlace del PR junto con el resumen del review publicado y **esperar su confirmación** para ejecutar el Paso 7 (Merge).
   - **En ejecución `/goal`:** Continuar autónomamente sin detenerse a preguntar (ejecutar Paso 7 si el goal incluye integrar a `dev` o avanzar a la siguiente tarea).

### Paso 7: Merge a `dev`, Cierre de Issue e Higiene Local
Cuando el usuario apruebe el PR (*"aprobado, mergeá"*, *"mergealo"*):
1. **Gate de CI previo al merge (llamada individual si existe `.github/workflows/check.yml`):**
   <!-- Ref: docs/adr/0002-gate-ci-servidor-y-fail-loud-cliente.md -->
   Si el repositorio define `.github/workflows/check.yml`, validar explícitamente el estado de los checks antes de fusionar (comportamiento *fail-loud*: si la salida está vacía por condición de carrera, pendiente o fallida, **abortar** el merge y reportar el estado):
   ```bash
   gh pr checks <pr_id>
   ```
2. **Squash Merge y borrado de rama remota (llamada individual):**
   ```bash
   gh pr merge <pr_id> --squash --delete-branch
   ```
3. **Cierre garantizado de la Issue (llamada individual):**
   Dado que en GitHub `Closes #<id>` solo cierra automáticamente el ticket cuando el PR apunta a la *Default Branch* del repositorio, cerrar explícitamente la Issue si sigue abierta para mantener el backlog al día:
   ```bash
   gh issue close <issue_id> --reason completed
   ```
4. **Higiene local nativa (volver a `dev` limpia):**
   ```bash
   git switch dev
   ```
   ```bash
   git pull --prune --ff-only
   ```
   ```bash
   git branch -D <rama-efimera>
   ```

---

## 3. Promoción Estable (`dev` -> `main`), Escenarios Especiales y Recuperación

Para el procedimiento completo de **Release (`dev` -> `main` + Tag SemVer)**, aprovisionamiento inicial de repositorios, atención de observaciones en Code Review, cierre de spikes de investigación sin código o rollbacks de emergencia, consultar [`references/operations-and-recovery.md`](./references/operations-and-recovery.md).
