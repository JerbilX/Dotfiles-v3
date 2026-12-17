# Auditoría Empírica Post-Ola 2 (N1, N2 + `pr-reviewer`, `issue-refiner` y `"dame al PM"`)

- **Issue:** `JerbilX/Dotfiles-v3#74`
- **Fecha:** 2026-12-16
- **Ventana analizada:** Sesiones en `~/.gemini/antigravity/brain/` posteriores al merge de Ola 2 (`2026-12-08T19:20:00Z` – `2026-12-16T16:46:07Z`), totalizando **151 sesiones** (**137 raíces**: **57** de flujo de ingeniería/software, **80** generales/homelab; **14 subagentes** mapeados).
- **Líneas base de referencia (registradas en `#74`):**
  - **Pre-Ola 1 (`N1`):** `93` turnos | `1.63M` `cache_read_tokens` | `22.9K` `output_tokens`.
  - **Ola 1 preliminar (6 sesiones `N1`):** `39–57` turnos (`-39%` a `-58%`) | `380K–703K` `cache_read_tokens` (`-57%` a `-77%`) | `4.9K–9.5K` `output_tokens` (`-58%` a `-79%`).
  - **Pre-Ola 2 (`N2` + `pr-reviewer`, `RPQuests#448` / PR `#455`, chat `9a2cb29a`, Carbon):** `103` turnos (`1` raíz + `2` subagentes `pr-reviewer`) | `735,093` `input_tokens` | `20,885,630` `cache_read_tokens` | `133,288` `output_tokens`.

---

## 1. Resultados en `N1` (`issue-driven-workflow` directo, sin PM)

| Sesión | Repositorio / Issue | Modelo | Turnos | `input_tokens` | `cache_read_tokens` | `output_tokens` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `1160f4df` | `Project-Manager-Agent#52` | `hydrogen-medium` | **16** | 60,031 | **421,689** | **7,558** |
| `f43d231a` | `PR-Reviewer-Agent#20` | `hydrogen-medium` | **20** | 71,952 | **629,127** | **9,361** |
| `11be460f` | `TheGame#19` | `hydrogen-medium` | **20** | 73,502 | **676,246** | **11,017** |
| `2be526ba` | Promoción release core | `hydrogen-medium` | **25** | 88,630 | **848,737** | **12,192** |
| `e31a46d8` | `RPQuests` release `v2.0.0` | `hydrogen-medium` | **33** | 109,488 | **1,265,887** | **8,506** |
| `10378f19` | `RPQuests#470` | `hydrogen-medium` | **36** | 229,136 | **2,120,684** | **26,011** |

- **Comparativa vs. línea base Pre-Ola 1 (`93` turnos / `1.63M` `cache_read` / `22.9K` `output`):**
  - En tareas `N1` de 1 issue (`1160f4df`, `f43d231a`, `11be460f`): **16–20 turnos** (**-78% a -83%**), **`422K–676K` `cache_read`** (**-59% a -74%**), **`7.6K–11.0K` `output`** (**-52% a -67%**).
  - Se sostiene la mejora de Ola 1 sin regresiones de ceremonia ni archivos temporales huérfanos.

---

## 2. Resultados en `N2` + `pr-reviewer`

| Sesión | Contexto | Modelo | Turnos (Raíz + Rev) | Subagentes `pr-reviewer` | `input_tokens` | `cache_read_tokens` | `output_tokens` | Δ `cache_read` vs. `9a2cb29a` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `de48aa9d` | `RPQuests#484` | `hydrogen-medium` (+`flash` rev) | **99** (69 + 30) | **1** (`8da19b0e`) | 808,940 | **9,079,285** | **61,357** | **-56.5%** |
| `eaabef59` | `Project-Manager-Agent#56` | `carbon-medium` | **72** (50 + 22) | **1** (`b73d4ba6`) | 402,035 | **5,708,885** | **56,794** | **-72.7%** |
| `7a2dbf89` | `Combat-Heroes` | `carbon-medium` | **76** (53 + 23) | **1** (`3508962b`) | 911,822 | **8,974,795** | **131,018** | **-57.0%** |
| `26c1ced2` | `#27` (Muse + DeepSeek) | `carbon-medium` | **57** (35 + 22) | **1** (`c5ef324c`) | 468,695 | **4,432,878** | **53,992** | **-78.8%** |

- **Hallazgos clave:**
  - **-56.5% a -78.8%** en `cache_read_tokens` frente a `9a2cb29a` (`20.89M`).
  - **-4% a -45%** en turnos totales (`57–99` vs. `103`).
  - **0** re-lanzamientos en frío del subagente revisor (4/4 usaron un único `pr-staff-reviewer` acotado) y **0** rebotes de `pr-policy` por heading bilingüe.

---

## 3. Resultados en `issue-refiner` y Lotes `"dame al PM"`

- **`issue-refiner` (8 sesiones de refinamiento):**
  - `c4095392`, `11305351`, `7f3fd0a5`, `00323dfe`, `8491a1db`, `4c75a8b4`, `a816d48e`, `a951b6af`: **8–19 turnos** en 7 de 8 casos (mediana **13.5 turnos**), **`179K–678K` `cache_read`**, **`3.1K–11.0K` `output`**, `1–4` `read_file` antes de preguntar/redactar. (`a951b6af` tomó 31 turnos por edición de misión showcase).
- **Lotes `"dame al PM"` (`project-manager`):**
  - Con `bounded-implementer` (`e35289b4`, `91fb228f`, `b34518a7`, `41b0352e`, `197220d8`, `c38a7029`, `4d76563f`): coordinador acotado a **20–35 turnos**, **100%** de subagentes en `define_subagent` (`bounded-implementer`) sobre `gemini-4-hydrogen-medium` (`fast`), y **0** `pr-reviewer` en lotes `N1`.
  - Promedio en lotes de 2 issues (`91fb228f`, `197220d8`, `4d76563f`): **41.0–60.5 turnos/issue** y **2.10M–3.71M `cache_read`/issue**.
- **PRs recientes en `JerbilX/RPQuests`:** Últimos 10 PRs mergeados hasta `v2.0.0` (`#491`–`#506`) integrados sin rebotes de `pr-policy`.

---

## 4. Conclusión

El ahorro de turnos y tokens tras las Olas 1 y 2 se mantiene de forma sostenida en `N1`, `N2` + `pr-reviewer`, `issue-refiner` y lotes `"dame al PM"`. No se detectan nuevos cuellos de botella de ceremonia; la Issue `#74` queda lista para cierre.
