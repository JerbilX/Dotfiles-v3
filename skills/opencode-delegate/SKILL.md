---
name: opencode-delegate
description: >-
  Delegate code implementation and read-only analysis to OpenCode (`dev` and `analyst` agents) from an Issue branch while Antigravity retains Git/GitHub control, independent verification, and verdict tracking (ADR-0003). ACTIVATE during `issue-driven-workflow` when delegating implementation to OpenCode.
---

# OpenCode Delegate (`ADR-0003`)

Protocolo de delegación acotada hacia OpenCode (`--standalone`) con Antigravity como orquestador, verificador independiente y responsable del ciclo Git/GitHub.

> [!IMPORTANT]
> **Exclusión mutua de edición:** Mientras OpenCode esté corriendo, Antigravity **no edita ningún archivo** del repositorio.
> **Modelos parametrizados:** Los modelos base de `dev` y `analyst` viven en `config/opencode.json` y sus equivalencias `paid` / `free` en `config/opencode-models.json`. `bin/opencode` resuelve `--model` dinámicamente según `opencode --active-tier` (`paid` si los modelos pagos están habilitados en `opencode-cli models`; `free` en caso contrario). Nunca fijar IDs de modelo en este skill ni pasar `--model` manualmente salvo instrucción explícita del Arquitecto.

---

## 1. Precondiciones
1. **Rama lista:** Antigravity ya creó la rama efímera de la Issue desde `origin/dev` (`feat/issue-<id>-<slug>` o `fix/issue-<id>-<slug>`).
2. **Privacidad (`paid` vs `free`):** Consultar `opencode --active-tier`:
   - En perfil `paid`: los repositorios privados están **permitidos automáticamente**.
   - En perfil `free`: restringir la delegación a repositorios públicos o código no sensible (salvo acuerdo explícito del Arquitecto).
3. **Prohibiciones a OpenCode:** `git commit`, `git push`, `gh` CLI y escritura fuera del repositorio activo están denegados por configuración y por orden de trabajo.

---

## 2. Análisis Previo Opcional (`analyst`)
Usar `analyst` (solo lectura) antes de armar la orden cuando la Issue sea `N2`, tenga alcance difuso o requiera mapear dependencias sin consumir cuota de Antigravity:

```bash
opencode run --standalone --agent analyst "Analizá <módulos/archivos> para la Issue #<id>: <pregunta concreta>. No edites archivos."
```

---

## 3. Formato de la Orden de Trabajo (`dev`)
Redactar la orden con estos cuatro bloques obligatorios:

```markdown
Implementá la Issue #<id> en la rama actual del repositorio.

### Criterios de Aceptación
- <criterio 1 verificable>
- <criterio 2 verificable>

### Alcance
- Modificar/crear: <rutas o módulos esperados>
- Fuera de alcance: <qué no tocar>

### Restricciones (Reglas y ADRs)
- Seguir `root-cause-coding` (comentarios mínimos, errores fail-loud, sin parches ni silent fallbacks) y YAGNI.
- Respetar ADRs aplicables (<ej. docs/adr/NNNN-...>; agregar `# Ref: docs/adr/NNNN-...` si corresponde).
- PROHIBIDO ejecutar `git commit`, `git push`, comandos `gh` o escribir fuera del repositorio.

### Comandos de Verificación
- Ejecutar antes de finalizar: `<ej. ./scripts/check.sh / pytest / npm test>`
```

---

## 4. Invocación de `dev` en la Rama de la Issue
Ejecutar OpenCode en modo headless aislado (`--standalone`), manteniendo trazabilidad de sesión para eventuales rondas de corrección:

```bash
opencode run --standalone --agent dev --session issue-<id> --title "Issue #<id>" "<orden de trabajo>"
```

*(Si se prefiere usar el ID autogenerado, pasar `--format json` y capturar el `sessionID` de la salida para reutilizarlo en `--session`.)*

---

## 5. Verificación Independiente de Antigravity
Al terminar OpenCode, Antigravity retoma el control y verifica de forma independiente:
1. **Inspección de cambios y estándar Staff:** Revisar `git status` y `git diff` contra cada criterio de aceptación, `root-cause-coding` y los ADRs vigentes, evaluando explícitamente **diseño, modularidad, escalabilidad y mantenibilidad** al nivel del orquestador (no aprobar código que solo pasa tests si presenta diseño mediocre, acoplamiento innecesario o baja escalabilidad).
2. **Ejecución propia de checks:** Correr localmente los tests/linters del repositorio (`./scripts/check.sh`, `make check`, etc.) tras la última edición, sin confiar únicamente en el reporte de OpenCode.
3. **Auditoría por riesgo:** Si hay riesgo real (arquitectura, persistencia/esquemas, seguridad/protocolos o pedido del Arquitecto), ejecutar `pr-reviewer` según `issue-driven-workflow` Paso 6.5 usando el perfil base `fast` (salvo que la Issue declare `balanced` o `deep`, en cuyo caso prevalece la paridad con `**Model:**`). Las revisiones en perfil `balanced` se centralizan en el gate opcional pre-release (`dev -> main`).

---

## 6. Rondas de Corrección (Máx. 3) y Gate Humano
- Si la verificación falla (por tests, criterios de aceptación, `root-cause-coding` o **calidad de diseño, modularidad, escalabilidad o mantenibilidad**), enviar únicamente el delta concreto (archivo, error u observación arquitectónica y criterio incumplido) reutilizando la misma sesión:
  ```bash
  opencode run --standalone --agent dev --session <session_id> "Corrección ronda <N>/3: <detalle puntual y comando de verificación>"
  ```
- **Límite estricto:** Hasta **3 rondas de corrección** sobre una misma tarea.
- **Gate Humano (ADR-0003):** Ante **cualquier interrupción** (agotamiento de las 3 rondas, *rate limit*/cuota, falla de herramienta o bloqueo), Antigravity **no toma el control en silencio**. Se detiene, informa al Arquitecto el motivo y el estado actual (`git diff --stat` y último error) y presenta tres opciones explícitas:
  1. **Continuar:** Antigravity asume la implementación con su propia cuota.
  2. **Esperar:** Pausar hasta reset de cuota o cambio de modelo en `config/opencode.json`.
  3. **Frenar:** Abortar la ejecución actual.

---

## 7. Comentario de Veredicto en la Issue
Publicar siempre un comentario de veredicto en la Issue (para medir calidad y costo según ADR-0003) usando `.issue_comment`:

```markdown
### Veredicto de Delegación (OpenCode)
- **Resultado:** Aprobado en <N> ronda(s) | Tomado por Antigravity (autorizado) | Frenado / Esperando
- **Agentes usados:** `dev` (rondas: <N>) | `analyst`: <sí/no>
- **Verificación independiente:** `<comando>` -> exit `<code>` (<resumen>)
- **Observaciones / Motivo:** <calidad del diff, retrabajo requerido o motivo del corte>
```

Publicar como llamada de red pura y limpiar luego:
```bash
gh issue comment <id> --body-file .issue_comment
```
```bash
rm -f .issue_comment
```
