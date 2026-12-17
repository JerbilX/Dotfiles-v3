---
status: accepted
date: 2026-12-17
decision-makers: [JerbilX, Antigravity]
supersedes: []
superseded-by: []
---

# 0004 - Frontera entre Motor Público y Mapa Local de Ecosistema

## Contexto y Planteamiento del Problema
`Dotfiles-v3` funciona como núcleo declarativo público, agnóstico y reusable para cualquier usuario. Sin embargo, al trabajar en proyectos reales que mantienen contratos compartidos o dependencias operativas entre múltiples repositorios (por ejemplo, esquemas de API, clientes, infraestructura o pipelines), los agentes necesitan detectar posibles impactos cruzados antes de crear Issues o cerrar cambios.

Incluir nombres de repositorios privados, topologías personales o rutas locales dentro de `Dotfiles-v3` rompería la portabilidad y expondría el ecosistema privado del autor. Por otro lado, construir infraestructura dedicada para gestionar grafos entre repositorios añadiría complejidad injustificada.

## Impulsores de la Decisión (Decision Drivers)
* **Portabilidad y privacidad del repositorio público:** `Dotfiles-v3` debe permanecer 100% libre de referencias a repositorios privados o rutas personales.
* **YAGNI y cero sobreingeniería:** Evitar meta-repositorios, servidores MCP dedicados o indexadores externos cuando un artefacto declarativo local resuelve el problema.
* **Idempotencia no destructiva:** La instalación inicial del mapa local no debe sobrescribir personalizaciones previas del usuario en ejecuciones posteriores de `bootstrap.sh`.
* **Detección oportunista sin ruido:** Los flujos de trabajo solo deben alertar impactos cruzados cuando el mapa local exista y contenga entradas activas.

## Opciones Consideradas
* **Opción 1: Meta-repositorio o servidor MCP dedicado de topología**
  * *Pro:* Permite consultas estructuradas y descubrimiento dinámico entre repositorios.
  * *Contra:* Viola YAGNI; introduce un servicio o repositorio adicional que mantener, sincronizar y desplegar para un problema resoluble con un archivo Markdown local.
* **Opción 2: Documentar dependencias entre repositorios dentro de `config/GEMINI.md` o skills públicos**
  * *Pro:* No requiere archivos adicionales ni lógica de provisión.
  * *Contra:* Acopla `Dotfiles-v3` al ecosistema privado de un único usuario y compromete su carácter público y reusable.
* **Opción 3: Plantilla genérica `templates/ECOSYSTEM_MAP.md` provista de forma no destructiva en `$CONFIG_DIR/ECOSYSTEM_MAP.md` y consulta condicional**
  * *Pro:* Mantiene `Dotfiles-v3` 100% agnóstico; entrega una plantilla lista para usar en `$CONFIG_DIR/ECOSYSTEM_MAP.md` (`~/.gemini/config/ECOSYSTEM_MAP.md` por defecto) solo si no existe; los flujos (`config/GEMINI.md`, `issue-refiner`, `issue-driven-workflow`) la consultan únicamente si existe y tiene entradas activas.
  * *Contra:* El usuario debe completar y mantener manualmente su mapa local cuando desee habilitar alertas de impacto cruzado.

## Decisión Adoptada
Opción elegida: **"Opción 3: Plantilla genérica `templates/ECOSYSTEM_MAP.md` provista de forma no destructiva en `$CONFIG_DIR/ECOSYSTEM_MAP.md` y consulta condicional"**, porque separa limpiamente el motor público de los datos privados del entorno, preserva las ediciones del usuario y evita meta-repositorios o servidores MCP innecesarios.

### Consecuencias
* **Positivas:**
  * `Dotfiles-v3` permanece 100% público, portable y sin dependencias hacia repositorios externos.
  * Cualquier usuario obtiene de arranque una estructura estándar (Source of Truth y matriz de acoplamientos cruzados) sin riesgo de pérdida al re-ejecutar `bootstrap.sh`.
  * Cero costo operativo o de tokens cuando el usuario no configura entradas activas en su mapa local.
* **Negativas / Trade-offs:**
  * La vigencia del mapa depende de que el usuario actualice `$CONFIG_DIR/ECOSYSTEM_MAP.md` al incorporar nuevos repositorios o contratos compartidos.
