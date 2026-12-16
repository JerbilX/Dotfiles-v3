# Roadmap — Dotfiles-v3

Plan de evolución por hitos (*Milestones*) para la configuración declarativa y el flujo de delegación entre Antigravity y OpenCode.

## Milestone 1: OpenCode Model Routing & Fallback

**Objetivo:** Unificar el enrutamiento de modelos (`paid` / `free` y eventual respaldo `local`) y las políticas de privacidad en repositorios privados dentro del flujo de delegación (`ADR-0003`).

### Alcance actual
- **Seguimiento de integración (`#90`):** Fases 0–6 completadas; pendiente únicamente la Fase 7 (evaluación de modelo local).
- **Resolución automática de tiers y gating privado (`#96`):** Tabla declarativa `paid`/`free` en `config/opencode-models.json`, resolución dinámica en `bin/opencode` (`--active-tier`) y habilitación automática de repositorios privados bajo tier `paid` (`ADR-0003` + `skills/opencode-delegate/SKILL.md`).
- **Evaluación de runtime local como fallback (`#89`):** Comparativa de proveedores locales (Ollama vs. LM Studio / Jan / GPT4All) y benchmark de modelos de código locales frente a DeepSeek; decisión de adopción o descarte en `ADR-0003` y cierre de Fase 7 (`#90`).

### Criterios de cierre del hito
- Resolución `paid`/`free` y gating de repositorios privados verificados en `dev`.
- Decisión documentada sobre proveedor/modelo local de respaldo (y, si se adopta, su integración como tier/fallback en el esquema de modelos).
- Issues `#89`, `#90` y `#96` cerradas.
