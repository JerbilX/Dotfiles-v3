# Estándares y Reglas de Compliance para Addons de ESO (ESOUI / Baertram)

Estándares obligatorios de desarrollo, localización, verificación y auditoría (`pr-reviewer`) para proyectos de addons de *The Elder Scrolls Online* (**EsoUI**), diseñados para prevenir regresiones de moderación en ESOUI.com y *Baertram Addon Check*.

Aplica por igual a ambos layouts de repositorio del workspace:
- **Layout `root`** (ej. `RPQuest`): manifiesto y código del addon en la raíz del repositorio (`.`).
- **Layout `Addon/<Name>/`** (ej. `MasterWritsManager`, `MasterWritsAtHome`, `ESOInventoryHelper`): código distribuible del addon bajo `Addon/<AddonName>/` y utilidades de repo (`tests/`, `scripts/`, `docs/`, `README.md`) en la raíz.

## 1. Estándares de Código Lua y API EsoUI

1. **Verificación previa contra `eso-mcp-server`:**
   - Antes de usar cualquier constante, enum, evento (`EVENT_*`), sonido (`SOUNDS.*`), textura o API oficial de EsoUI (ej. `MODIFY_TEXT_TYPE_UPPERCASE`), verificar su existencia y firma exacta mediante `eso-mcp-server` (`eso_search_api`, `eso_get_function`, `eso_get_event`, `eso_get_constant`, `eso_get_enum`).
   - Al introducir un nuevo global oficial de EsoUI en el archivo principal (`<AddonName>.lua`) o en `src/*.lua`, registrarlo en `.luacheckrc` (`read_globals`, o `globals` si el addon muta sus campos).

2. **Cero guardas redundantes `if <ESO_GLOBAL> then` en producción:**
   - Prohibido agregar guardas de existencia sobre APIs o globales estándar de ESO (ej. `if GetUnitName then`, `if not GetUnitWorldPosition then`, `if zo_callLater then`, `if zo_strformat then`) en código de producción (`<AddonName>.lua` o `src/*.lua`).
   - Todos los *stubs* y *mocks* del entorno ESO para pruebas herméticas pertenecen exclusivamente a `tests/` (`tests/run.lua` y `tests/mocks/`).

3. **Referencia local al namespace en cada archivo Lua:**
   - Todo archivo `.lua` del addon (`<AddonName>.lua`, `src/*.lua` e incluidos `lang/*.lua`) debe inicializar y capturar localmente el namespace del addon al inicio:
     ```lua
     <AddonNamespace> = <AddonNamespace> or {}
     local Addon = <AddonNamespace> -- o `local <AddonNamespace> = <AddonNamespace>` en lang/*.lua
     ```

4. **Uso estricto de `pcall` / `xpcall`:**
   - Evitar envolver `string.format`, llamadas estándar de formateo o APIs de EsoUI en `pcall(` o `xpcall(`.
   - Solo se permite si existe una justificación técnica explícita documentada en la misma línea con `-- allow-pcall`.

5. **Principio UI-first (sin `SLASH_COMMANDS` por defecto):**
   - Priorizar siempre interfaz nativa, controles/paneles de configuración y `Keybinds`; evitar registrar `SLASH_COMMANDS` por defecto.
   - Solo implementar y documentar comandos slash cuando exista un requerimiento explícito.

## 2. Localización y Manifiesto (`<AddonName>.txt` / `.addon`)

- Mantener el manifiesto del addon cargando siempre el idioma base seguido del token dinámico `$(language)`:
  ```text
  lang/en.lua
  lang/$(language).lua
  ```
- Nunca hardcodear archivos de idiomas secundarios (como `lang/es.lua`, `lang/de.lua`, `lang/fr.lua`) en el manifiesto; el módulo de localización (`src/Locale.lua`) debe garantizar el *fallback* seguro al inglés.
- Declarar `## AddOnVersion:` como entero incremental en cada release (distinto de `## Version:`) para compatibilidad con Minion/ESOUI.
- Declarar librerías externas en `## DependsOn:` o `## OptionalDependsOn:` y **no empaquetar dependencias** dentro del `.zip` del addon.

## 3. Transparencia de IA (AI Disclosure & Credits) y Documentación de Release

- Incluir y mantener sincronizada una sección clara de **AI Disclosure & Credits** en toda la documentación principal del addon:
  - `docs/esoui-description.bbcode` (en BBCode válido de ESOUI.com, si aplica)
  - `README.md` y `README.*.md` (ej. `README.es.md`)
  - `readme.txt` (incluido dentro de `<AddonName>/` en el paquete `.zip` para ESOUI)
- Mantener `compatible.json` sincronizado con la `APIVersion` del manifiesto cuando el proyecto o flujo de ESOUI/Minion lo requiera.
- Detectar nuevos parches de ESO con la plantilla `esoui-compat-check.yml` (cron semanal que abre una Issue cuando `compatible.json` publica una `interface` mayor a `## APIVersion:`); nunca subir `APIVersion` sin ejecutar antes `eso_validate_addon`.
- **Sincronización documental en el mismo PR:** Al agregar, modificar o eliminar funcionalidades visibles, keybinds o módulos, actualizar en el mismo PR `README.md`, `README.*.md`, `docs/esoui-description.bbcode` y `readme.txt`, retirando términos obsoletos (`RETIRED_DOC_TERMS` si el proyecto usa `check-esoui.sh`).
- **Documentación UI-first:** Documentar keybinds y flujos de interfaz nativa; omitir `SLASH_COMMANDS` salvo que exista requerimiento explícito (conservando marcas requeridas en BBCode como `[SIZE="4"][COLOR="DarkRed"][B]Notice:[/B][/COLOR]` si aplica).
- **Commits y PRs en inglés:** Redactar los títulos de commits y Pull Requests en repositorios de addons ESO en **inglés** (Conventional Commits) para mantener compatibilidad con changelogs automáticos de ESOUI y GitHub.

## 4. Checklist Obligatorio Pre-PR, Pre-Release y en `pr-reviewer`

Antes de abrir cualquier Pull Request hacia `dev`, promover una versión estable a `main` o aprobar una auditoría `pr-reviewer`, ejecutar la validación en **una sola pasada tras la edición final** (evitando bucles repetidos de tests intermedios):

- [ ] Si el proyecto cuenta con suite local determinista (`./scripts/check.sh` y/o `./scripts/check-esoui.sh`, `./scripts/package.sh`), priorizar su ejecución y confirmar que pase todas las comprobaciones (tests, `luacheck`, guardas ESO, `pcall`, referencias locales al namespace, manifiesto, `AI Disclosure`, `RETIRED_DOC_TERMS`, formato BBCode y generación del `.zip`), aplicando `eso_lint_code` / `eso_lint_xml` (MCP) **únicamente sobre los archivos `.lua` / `.xml` modificados**.
- [ ] Si el proyecto **no** cuenta con suite local, ejecutar `luajit tests/run.lua` (0 fallos) y `luacheck .` (0 errores y 0 advertencias, verificado localmente si está instalado y/o en CI).
- [ ] `eso_validate_addon` (MCP) sobre el directorio del addon (`.` en layout `root`, o `Addon/<AddonName>` en layout `Addon/<Name>/`) **reservado para proyectos sin suite local o auditorías explícitas de onboarding/release** (evitando volcar reportes JSON masivos truncados a disco en cada tarea).
- [ ] Documentación sincronizada en el mismo PR (`README.md`, `README.*.md`, `docs/esoui-description.bbcode`, `readme.txt`), sin términos obsoletos ni `SLASH_COMMANDS` no solicitados, y títulos de commits/PR en inglés.
- [ ] (Pre-release) `## APIVersion:` coincide con la `interface` vigente en `https://api.esoui.com/addons/compatible.json`.
- [ ] Estándares ESOUI.com / Minion verificados: carpeta raíz `<AddonName>/` en el `.zip`, `AddOnVersion` actualizado, `compatible.json` (si aplica), `readme.txt`, `AI Disclosure`, `docs/esoui-description.bbcode` en BBCode y sin dependencias empaquetadas.
