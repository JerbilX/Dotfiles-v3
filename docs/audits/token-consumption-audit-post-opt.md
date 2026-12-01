# Relevamiento Empírico Post-Optimización (Lotes `"dame al PM"` y Benchmark de Subagentes)

- **Issue:** `JerbilX/Dotfiles-v3#38`
- **Fecha:** 2026-12-01
- **Baseline de referencia:** [token-consumption-audit.md](./token-consumption-audit.md) (`#30`, 2026-11-28)
- **Sesiones analizadas:**
  - `22e9426c` (`RPQuest`, 2026-11-30): 1 sesión padre + 8 subagentes en 2 lotes consecutivos (`#382,#383` N1 y `#378,#380,#381` N2).
  - Benchmark controlado en `Dotfiles-v3` (2026-12-01): `2448ef6c` (`define_subagent` acotado) vs. `33364d87` (`TypeName: "self"`).

---

## 1. Medición Real de Lotes `"dame al PM"` Post-Optimización (`22e9426c`)

La sesión `22e9426c` en `RPQuest` ejecutó dos grupos consecutivos usando `pm-agent inspect . --compact`, `pm-agent gate`, `pm-agent land` y `pm-agent batch-summary`:

| Lote (`22e9426c`) | Issues / Tipo | Subagentes | Turnos (Padre + Hijos) | Input sin caché | Cache Read | Output | Contexto Total (`in+cache+out`) | Promedio / Issue |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Grupo 1** (`#382`, `#383`) | 2 × **N1** (Fast-Path) | 2 (`Imp` × 2, 0 `Rev`) | **54** (16 + 38) | 286,264 | 1,937,352 | 27,037 | **2,250,653** | **27.0 turnos / 1.13M** |
| **Grupo 2** (`#378`, `#380`, `#381`) | 3 × **N2** (Full Review) | 6 (`Imp` × 3 + `Rev` × 3) | **221** (24 + 197) | 1,037,337 | 14,286,525 | 108,771 | **15,432,633** | **73.7 turnos / 5.14M** |

> **Nota sobre modelo en `22e9426c`:** El coordinador inició 3 turnos en `claude-opus-5-5-low` (`step_index == 1`: `32,617` tokens) y luego operó en `gemini-4-hydrogen-medium` (`fast`). Los 8 subagentes heredaron `gemini-4-hydrogen-medium`.

### Comparativa vs. Baseline (`token-consumption-audit.md`)

| Métrica | Baseline Pre-Opt (`RPQuest` `89f3647e`, `carbon`) | Baseline Pre-Opt (`hydrogen-medium`, 4 issues) | Post-Opt Grupo 1 (`22e9426c`, 2 × N1) | Post-Opt Grupo 2 (`22e9426c`, 3 × N2) |
| :--- | :---: | :---: | :---: | :---: |
| Turnos / Issue | 47.0 | 32.0 | **27.0** (-15.6% vs `hydrogen`, -42.6% vs `89f3647e`) | **73.7** (ver Foco A) |
| Tokens / Issue | 5.96M | 1.19M – 1.27M | **1.13M** (-81.1% vs `89f3647e`) | **5.14M** (Implementers de 44–65 turnos) |
| `step_index == 1` en `RPQuest` | ~22,000 | ~19,500 | **21,837 – 22,036** (sin cambio en subagentes `self`) | **21,837 – 22,036** |

### Impacto verificado de P1–P6
1. **Fast-path N1:** En el Grupo 1 (`#382`, `#383`) se omitieron los 2 subagentes `pr-reviewer` (~25–26 turnos y ~1.1M–1.3M tokens ahorrados).
2. **`pm-agent land` y `--compact`:** El coordinador consumió solo **16 turnos / 553K tokens** en Grupo 1 y **24 turnos / 804K tokens** en Grupo 2, integrando 5 PRs sin bucles manuales de `gh`/`git`.
3. **Enrutamiento estricto `fast` (`gemini-4-hydrogen-medium`):** Evitó fuga a `carbon-medium` / `tiered-high` en los 8 subagentes.

---

## 2. Benchmark Empírico: `define_subagent` Acotado vs. `TypeName: "self"`

Se ejecutó una prueba controlada A/B en `Dotfiles-v3` bajo `gemini-4-hydrogen-medium` con el mismo prompt (`git status -sb` y devolver solo el nombre de rama):

| Variante | Sesión | `EnableWriteTools` / `MCP` / `Subagent` | Turnos | `step_index == 1` | Total 3 turnos (`in+cache+out`) | Delta en `step_index == 1` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `TypeName: "self"` | `33364d87` | Heredado completo | 3 | **18,190** | **55,799** | baseline |
| `define_subagent` (`bounded-implementer-bench`) | `2448ef6c` | `true` / `false` / `false` | 3 | **8,041** | **25,147** | **-10,149 (-55.8%)** |

- **Hallazgo clave:** `define_subagent` con `EnableMCPTools: false` y `EnableSubagentTools: false` recorta **10,149 tokens estáticos por turno** en `Dotfiles-v3` (de 18.2K a 8.0K), manteniendo intacta la capacidad de `run_command`, `read_file`, `edit_file`, `write_file` y `send_message`.
- **Restricción operativa detectada:** En repositorios ESO (`RPQuest`), los Implementers N2 usaron `call_mcp_tool` (`eso_validate_addon`, 2–3 veces por subagente). En cambio, los **PR Reviewers** (`cb45ed6e`, `eb0d40bd`, `8c3e7b70`) no usan herramientas MCP ni subagentes, por lo que pueden migrar a `define_subagent` sin pérdida funcional.

---

## 3. Punto de Equilibrio: Implementer Inline vs. Subagente en N1

- **Inline en coordinador:** Ahorra el arranque frío de un subagente (`~22K` en `self` + lectura de `issue-driven-workflow/SKILL.md` ≈ `25K–30K` uncached), pero suma todos los turnos al historial creciente del coordinador (30K–60K/turno) y degrada la segunda tarea del lote.
  - **Conviene inline** únicamente para **1 tarea N1 trivial de <= 5–6 turnos** (ej. fix de 1 archivo).
- **Subagente separado:**
  - Con `TypeName: "self"` (~22K base), conviene a partir de **2+ tareas N1** o cualquier tarea de **>= 8–10 turnos** (como `#382` con 23 turnos y `#383` con 15 turnos).
  - Con `define_subagent` acotado (~8K–12K base), el subagente resulta más barato que inline incluso en tareas de **>= 4–5 turnos**, preservando limpio el contexto del coordinador.

---

## 4. Focos Remanentes de Alto ROI y Decisión

1. **Foco A (Mayor impacto en N2): Implementers largos de 44–65 turnos (`8aabc12a`, `d7de5bd6`, `c24a39a5`).** En el Grupo 2 de `RPQuest`, los 3 implementers acumularon **159 turnos y 12.79M tokens** (82.9% del costo del lote), impulsado por ciclos repetidos de `read_file` (18–34), `edit_file` (21–43) y `run_command` (32–47) sobre un piso estático de `~22K`/turno.
2. **Foco B (Alto ROI estructural): Reemplazo de `TypeName: "self"` por `define_subagent` acotado.** Ahorra **~10.1K tokens/turno** (`-55.8%` en `step_index == 1`), equivalente a **~1.5M–2.0M de tokens** en un lote de ~150–200 turnos de subagentes (aplicable de inmediato a `pr-reviewer` y a implementers sin dependencia MCP).
3. **Foco C (Repos satélite): Reglas fijas en `RPQuest`.** `RPQuest/.agents/rules/release-and-docs.md` (4,903 B) + `eso-addon-suite/rules/AGENTS.md` (5,558 B) mantienen `step_index == 1` en ~22,000 tokens (+3,800 respecto a `Dotfiles-v3`).

### Decisión Documentada
**Abrir Etapa 2 acotada (nueva issue en `Project-Manager-Agent` / `Dotfiles-v3`):**
- Migrar invocaciones de `TypeName: "self"` en `project-manager` y `issue-driven-workflow` (Paso 6.5 `pr-reviewer` e implementers sin MCP) a `define_subagent` con `EnableMCPTools: false` y `EnableSubagentTools: false`.
- Mantener la guía de **N1 inline solo para 1 tarea <= 5 turnos** y subagente acotado para lotes o tareas mayores.
- Evaluar en `RPQuest` si `release-and-docs.md` puede pasar de regla `always_on` a carga bajo demanda (release/docs) y reducir re-ejecuciones de tests en implementers N2.
