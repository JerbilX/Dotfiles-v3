---
name: adr-manager
description: >-
  Manage, record, and consult Architecture Decision Records (ADRs) using the MADR (Markdown Architectural Decision Records) standard compatible with adr-tools. ACTIVATE this skill whenever proposing architectural changes, introducing or changing dependencies/libraries, modifying persistence engines or data schemas, refactoring core modules, evaluating technical tradeoffs, or documenting technical decisions. Operates 100% natively without external CLI dependencies.
---

# Architecture Decision Records (ADR) Manager

Checklist operativo para consultar, validar y registrar ADRs en formato **MADR** compatible con `adr-tools`, de forma **100% nativa (Zero-CLI)**.

## Guardrails Críticos
- **Zero-CLI:** Prohibido invocar `adr-init`, `adr-new`, binarios de `adr-tools` o scripts bash equivalentes. Usar solo herramientas nativas de archivos.
- **Ubicación única:** Registrar exclusivamente en `docs/adr/NNNN-titulo-en-kebab-case.md` (prohibido `HISTORIAL.md`; si existe uno legacy, no borrarlo sin preguntar).
- **Inmutabilidad histórica:** Nunca modificar el cuerpo de un ADR pasado; los cambios posteriores crean un nuevo ADR que reemplaza (`supersedes`) al anterior.
- **Gate humano:** El agente propone opciones y *trade-offs*, pero solo el Arquitecto aprueba (`accepted`).

## Checklist Operativo (`1 -> 6`)
1. **Pre-flight Check:** Antes de cambios estructurales, nuevas dependencias, cambios de persistencia/esquemas o refactors centrales, inspeccionar `docs/adr/` y sus YAML frontmatter:
   - `accepted`: cumplimiento obligatorio.
   - `rejected`: no re-proponer sin justificar qué condiciones cambiaron.
   - `superseded by ADR-NNNN`: consultar el ADR sucesor.
2. **Detección de Conflictos (Stop & Warn):** Si el cambio contradice un ADR `accepted`, detener la codificación, citar el ADR (`docs/adr/NNNN-...`) y preguntar al usuario si adaptar la solución o crear un ADR que lo sustituya.
3. **Creación Nativa:** Calcular `NNNN` correlativo (máximo existente + 1, o `0001`), usar kebab-case en minúsculas sin tildes ni espacios, y redactar desde la plantilla [`resources/template.md`](./resources/template.md).
4. **Ciclo de Vida (`status`):**
   - `proposed`: borrador pendiente de aprobación del usuario.
   - `accepted`: aprobado por el usuario (o ya acordado explícitamente en chat).
   - `rejected` | `deprecated`: descartado o sin vigencia por cambio de entorno.
5. **Reemplazo (Superseding):**
   - En el nuevo ADR: `supersedes: ["0002-decision-anterior.md"]`.
   - En el ADR antiguo (editar **solo** el frontmatter): `status: superseded by ADR-NNNN` y `superseded-by: ["NNNN-nueva-decision.md"]`.
6. **Trazabilidad en Código:** Agregar en el punto de entrada o módulo principal:
   - Lua / SQL: `-- Ref: docs/adr/NNNN-nombre.md`
   - Python / Shell / YAML: `# Ref: docs/adr/NNNN-nombre.md`
   - JS / TS / C#: `// Ref: docs/adr/NNNN-nombre.md`

## Frontmatter MADR
```yaml
---
status: proposed | accepted | rejected | superseded by ADR-NNNN | deprecated
date: YYYY-MM-DD
decision-makers: [JerbilX, Antigravity]
supersedes: []
superseded-by: []
---
```
