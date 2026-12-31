# Dotfiles-v3 — Entorno Base Declarativo y Multi-Dominio para Antigravity

Repositorio público de configuración declarativa, skills universales de gobernanza y catálogo de plugins por dominio para **Google Antigravity**, diseñado bajo el principio **YAGNI** (cero scripts de transpilación `build.sh`, cero carpetas `dist/` y cero symlinks manuales).

---

## 1. Filosofía y Decisiones Arquitectónicas ([ADR-0001](./docs/adr/0001-arquitectura-declarativa-multi-dominio.md))

1. **Separación de Responsabilidades por Repositorio:**
   - **`Dotfiles-v3`** almacena **exclusivamente artefactos declarativos**: directivas ejecutivas globales (`config/GEMINI.md`), registro declarativo de skills (`config/skills.json`), skills universales sin dependencias externas (`skills/`), catálogo de plugins por dominio (`plugins/`) y plantillas de proyecto (`templates/`).
   - Las herramientas con código fuente Python, CLIs y suites de pruebas unitarias viven en sus propios repositorios independientes.
2. **Aislamiento de Contexto por Dominio (Cero Contaminación entre Stacks):**
   - [`config/GEMINI.md`](./config/GEMINI.md) es **100% ejecutivo, compacto y agnóstico de stack tecnológico** (Modelo de colaboración Arquitecto + Staff Engineer, principios YAGNI/Modularidad/Verificación/Higiene en refactors, Gobernanza ADR, regla *Helium-First* y disparadores hacia `issue-refiner`, `issue-driven-workflow`, `project-manager` y `adr-manager`; el detalle operativo y la tabla canónica de perfiles de modelo `fast` / `balanced` / `deep` viven bajo demanda en [`skills/issue-refiner/SKILL.md`](./skills/issue-refiner/SKILL.md)).
   - Las reglas, servidores MCP y skills específicos de una tecnología (por ejemplo, Lua/EsoUI para *The Elder Scrolls Online*) se encapsulan en plugins de dominio dentro de [`plugins/`](./plugins/) y solo se cargan en los proyectos que los declaran explícitamente.
3. **Cero Symlinks — Registro Declarativo Nativo:**
   - Los skills propios (`./skills`) y los agentes hermanos del ecosistema (`../<Agente>/skill`, marcados con `"optional": true`) se declaran de forma relativa en [`config/skills.json`](./config/skills.json). `bootstrap.sh` los resuelve dinámicamente a rutas absolutas reales al aprovisionar `~/.gemini/config/skills.json` (sorteando la falta de expansión de `~/` en `fs.ParseAbsolutePath` del Language Server), omitiendo sin error los agentes hermanos no clonados. Adicionalmente, soporta rutas extra mediante `config/skills.local.json` (ignorado en Git).
   - Cada proyecto activa únicamente los plugins de su dominio mediante su propio archivo `.agents/plugins.json` con `"path": "../Dotfiles-v3/plugins"` y filtrado `include_only`, incluyendo `Dotfiles-v3` en los `projectResources` del proyecto en Antigravity para satisfacer el confinamiento de raíces del workspace.

---

## 2. Ecosistema de Repositorios Públicos

| Repositorio | Rol en el Ecosistema | Integración con `Dotfiles-v3` |
| :--- | :--- | :--- |
| [**`JerbilX/Dotfiles-v3`**](https://github.com/JerbilX/Dotfiles-v3) | Núcleo declarativo global (`GEMINI.md`, `skills.json`), skills universales (`adr-manager`, `issue-refiner`, `issue-driven-workflow`) y catálogo de plugins por dominio. | Repositorio base (resuelto dinámicamente vía `REPO_ROOT`). |
| [**`JerbilX/Codebase-Auditor-Agent`**](https://github.com/JerbilX/Codebase-Auditor-Agent) | CLI en Python y skill de solo lectura (`codebase-auditor`) para auditorías deterministas de deuda técnica, LOC, deriva arquitectónica y violaciones de ADRs. | Auto-registrado si está clonado junto a `Dotfiles-v3` (`optional: true`). |
| [**`JerbilX/PR-Reviewer-Agent`**](https://github.com/JerbilX/PR-Reviewer-Agent) | CLI en Python y skill (`pr-reviewer`) para auditoría automatizada de Pull Requests con rúbrica Staff Software Engineer en GitHub. | Auto-registrado si está clonado junto a `Dotfiles-v3` (`optional: true`). |
| [**`JerbilX/Project-Manager-Agent`**](https://github.com/JerbilX/Project-Manager-Agent) | CLI en Python (`pm-agent`) y skill (`project-manager`) para orquestación técnica de lotes de GitHub Issues extremo a extremo sobre `dev` con gates deterministas y aislamiento por subagentes. | Auto-registrado si está clonado junto a `Dotfiles-v3` (`optional: true`). |
| [**`JerbilX/theVoid`**](https://github.com/JerbilX/theVoid) | CLI en Python (*stdlib-only* base + daemon Gateway opcional) y skill (`thevoid`) para operar servidores Discord de rol sobre REST API v10 con *Least-Privilege* y sincronización de espejos `[IC]`. | Auto-registrado si está clonado junto a `Dotfiles-v3` (`optional: true`). |
| [**`JerbilX/eso-mcp-server`**](https://github.com/JerbilX/eso-mcp-server) | Servidor MCP especializado en la API oficial de *The Elder Scrolls Online* (**EsoUI**), código fuente de ZOS, texturas, sonidos, linting estático y empaquetado. | Empaquetado como servidor MCP dentro del plugin [`plugins/eso-addon-suite`](./plugins/eso-addon-suite/). |
| [**`JerbilX/RPQuests`**](https://github.com/JerbilX/RPQuests) | Addon narrativo y de rol para *The Elder Scrolls Online* (**RPQuest**), consumidor de referencia del plugin `eso-addon-suite`. | Carga `eso-addon-suite` declarativamente mediante `.agents/plugins.json` (`include_only: ["eso-addon-suite"]`). |

---

## 3. Estructura del Repositorio

```text
Dotfiles-v3/
├── bin/
│   └── opencode                      # Wrapper al opencode-cli más nuevo del Flatpak y resolución de tiers
├── bootstrap.sh                      # Aprovisionamiento idempotente (~/.gemini/config, ~/.local/bin, ~/.config/opencode)
├── config/
│   ├── GEMINI.md                     # Núcleo ejecutivo global 100% agnóstico de stack
│   ├── opencode-models.json          # Tabla declarativa de tiers paid/free para OpenCode
│   ├── opencode.json                 # Config declarativa de OpenCode (agentes dev/analyst, permisos, skills)
│   └── skills.json                   # Registro declarativo nativo de skills globales (~/)
├── docs/
│   ├── ROADMAP.md                    # Plan de evolución por hitos (Milestones)
│   ├── adr/
│   │   ├── 0001-arquitectura-declarativa-multi-dominio.md
│   │   ├── 0002-gate-ci-servidor-y-fail-loud-cliente.md
│   │   ├── 0003-delegacion-implementacion-opencode-verificacion-antigravity.md
│   │   └── 0004-frontera-motor-publico-mapa-ecosistema-local.md
│   └── audits/                       # Auditorías técnicas y de consumo de tokens
├── plugins/
│   └── eso-addon-suite/              # Plugin de dominio para The Elder Scrolls Online (EsoUI)
│       ├── plugin.json               # Manifiesto del plugin
│       ├── mcp_config.json           # Conexión declarativa a eso-mcp-server
│       └── skills/
│           ├── eso-addon-development/
│           │   ├── SKILL.md
│           │   └── references/
│           │       ├── build-and-packaging.md
│           │       ├── esoui-baertram-compliance.md
│           │       └── lua-architecture.md
│           └── eso-ui-refiner/
│               └── SKILL.md
├── scripts/
│   └── check.sh                      # Validación local (bash -n, JSON, frontmatter SKILL.md y tests)
├── skills/
│   ├── adr-manager/                  # Gestión nativa de ADRs (estándar MADR / adr-tools)
│   │   ├── SKILL.md
│   │   └── resources/
│   │       └── template.md
│   ├── issue-driven-workflow/        # Ciclo Git (dev -> main + SemVer Tags) y trazabilidad por Issues
│   │   ├── SKILL.md
│   │   └── references/
│   │       └── operations-and-recovery.md
│   ├── issue-refiner/                # Refinamiento de backlog por defecto (análisis + preguntas + borrador)
│   │   └── SKILL.md
│   ├── opencode-delegate/            # Delegación de implementación a OpenCode desde rama de Issue
│   │   └── SKILL.md
│   └── root-cause-coding/            # Estándares de código, errores fail-loud y debugging de causa raíz
│       └── SKILL.md
├── templates/
│   ├── ECOSYSTEM_MAP.md              # Plantilla del mapa local de ecosistemas
│   ├── plugins.json.example          # Ejemplo base de activación selectiva de plugins por proyecto
│   ├── eso-addon/
│   │   └── .agents/
│   │       └── plugins.json          # Plantilla lista para proyectos de addons de ESO
│   └── repo-base/
│       └── scripts/
│           └── check.sh              # Plantilla de gate local para nuevos repositorios
└── tests/
    └── test_opencode_wrapper.sh      # Tests unitarios del wrapper bin/opencode
```

---

## 4. Aprovisionamiento Global (`bootstrap.sh`) y OpenCode Headless

Para sincronizar de forma idempotente `~/.gemini/config/` (`GEMINI.md`, `skills.json`), el wrapper `~/.local/bin/opencode` y `~/.config/opencode/opencode.json` (limpiando cualquier `.git` embebido o symlinks legacy en `~/.gemini/config/skills/`):

```bash
./bootstrap.sh
```

Los agentes hermanos clonados junto a `Dotfiles-v3` (`Codebase-Auditor-Agent`, `PR-Reviewer-Agent`, `Project-Manager-Agent`, `theVoid`) se detectan y registran **automáticamente** sin crear archivos adicionales.

Si además querés sumar skills desde otra ubicación fuera de la carpeta padre, podés crear `config/skills.local.json` (ignorado por Git) o pasar `SKILLS_LOCAL_FILE=/ruta/archivo.json`:

```json
{
  "entries": [
    { "path": "~/otra-ruta/mi-skill" }
  ]
}
```

Las rutas opcionales que no existan en la máquina actual se omiten sin hacer fallar el aprovisionamiento.

En ejecuciones headless de OpenCode sobre la app de escritorio (Flatpak), usar siempre `--standalone` para evitar colisión con el puerto del servicio de fondo (`49374`):

```bash
opencode --version
opencode run --standalone --agent analyst "Inspecciona el repo sin modificar archivos"
opencode run --standalone --agent dev "Implementa la tarea solicitada"
```

---

## 5. Activación de Plugins por Dominio en Proyectos

Los plugins de [`plugins/`](./plugins/) **no se instalan globalmente** en `~/.gemini/config/plugins/` para evitar cargar servidores MCP y reglas de un dominio en proyectos de otro stack.

Para activar un plugin de dominio en un proyecto específico (por ejemplo, `eso-addon-suite` en un addon de ESO), incluye `Dotfiles-v3` en los `projectResources` del proyecto y copia la plantilla [`templates/eso-addon/.agents/plugins.json`](./templates/eso-addon/.agents/plugins.json) en `.agents/plugins.json` en la raíz del proyecto:

```json
{
  "entries": [
    {
      "path": "../Dotfiles-v3/plugins",
      "include_only": ["eso-addon-suite"]
    }
  ]
}
```
