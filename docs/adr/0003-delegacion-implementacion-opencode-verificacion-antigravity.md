---
status: accepted
date: 2026-12-10
decision-makers: [JerbilX, Antigravity]
supersedes: []
superseded-by: []
---

# 0003 - Delegación de Implementación a OpenCode con Verificación en Antigravity

## Contexto y Planteamiento del Problema
Ejecutar el ciclo completo de desarrollo (refinamiento, implementación, pruebas y gestión Git/GitHub) exclusivamente con los modelos principales de Antigravity consume cuota de forma intensiva en tareas mecánicas o acotadas de codificación. Se necesita desacoplar la ejecución del grueso de la implementación hacia OpenCode manteniendo a Antigravity como orquestador, verificador de calidad y responsable del ciclo Git/GitHub, con medición objetiva para validar si la delegación resulta rentable en calidad y costo. El estado previo a esta integración queda resguardado bajo el tag `pre-opencode-integration` (ver issue de seguimiento `#90`).

## Impulsores de la Decisión (Decision Drivers)
* **Separación de responsabilidades:** Mantener el control del flujo Git/GitHub (`issue-driven-workflow`), la verificación local y el criterio arquitectónico en Antigravity, delegando únicamente la edición de código y análisis acotado.
* **Minimización de superficie y mantenimiento:** Evitar duplicar reglas, skills o pipelines completos entre dos herramientas distintas, y reutilizar la instalación existente de la app de escritorio de OpenCode sin instalar un CLI separado.
* **Flexibilidad de modelos:** Desacoplar la selección de modelos gratuitos de OpenCode respecto a la documentación del skill para absorber rotaciones sin reescribir workflows.
* **Observabilidad y control de fallos:** Acotar el bucle de retrabajo y registrar evidencia empírica de cada delegación para evaluar su eficacia real.

## Opciones Consideradas
* **Opción 1: Duplicar el flujo completo en OpenCode**
  * *Pro:* Autonomía total de OpenCode desde la creación de ramas hasta la apertura del PR.
  * *Contra:* Duplica reglas de gobernanza (`issue-driven-workflow`, `root-cause-coding`, `adr-manager`), aumenta el riesgo de desvíos en Git/GitHub y dificulta la auditoría centralizada.
* **Opción 2: Instalar el CLI de OpenCode por separado para orquestación directa**
  * *Pro:* Entorno CLI independiente de la aplicación de escritorio.
  * *Contra:* Introduce duplicación de binarios, configuración y mantenimiento innecesario cuando ya existe la app de escritorio instalada.
* **Opción 3: Delegación acotada a OpenCode vía wrapper sobre el CLI de la app de escritorio, con Antigravity como orquestador y verificador**
  * *Pro:* Aprovecha la cuota de modelos gratuitos de OpenCode para implementación y análisis sin ceder el control de Git/GitHub, ni duplicar reglas ni binarios. Permite medir la tasa de éxito por Issue.
  * *Contra:* Expone el flujo a rotación o límites de modelos gratuitos y requiere un protocolo claro de corte y escalado ante fallos repetidos.

## Decisión Adoptada
Opción elegida: **"Opción 3: Delegación acotada a OpenCode vía wrapper sobre el CLI de la app de escritorio, con Antigravity como orquestador y verificador"**, bajo las siguientes reglas operativas:

* **Reparto de roles:**
  * **Antigravity (Orquestador y Verificador):** Refina la Issue, crea la rama efímera de la Issue desde `dev`, arma la orden de trabajo, verifica el resultado (tests, linters y criterio técnico), realiza el `commit`, `push` y apertura/cierre de PR.
  * **OpenCode (Implementador / Analista):** Implementa o analiza exclusivamente sobre la rama activa de la Issue preparada por Antigravity.
* **Agentes y modelos (parametrizados en configuración, nunca fijados en el skill):**
  * `dev` (`opencode/deepseek-v4.1-flash-free`): edita archivos del repositorio y ejecuta tests/linters locales.
  * `analyst` (`opencode/muse-ember-1.1-free`): modo solo lectura para inspección y análisis de dependencias, sin permisos de edición.
* **Prohibiciones estrictas a OpenCode:**
  * Prohibido ejecutar `git commit`, `git push`, comandos de `gh` CLI o escribir archivos fuera del repositorio activo.
* **Protocolo de corrección, corte y gate humano:**
  * Se permiten hasta **3 rondas de corrección** con OpenCode sobre una misma tarea.
  * Ante cualquier interrupción de la delegación (agotamiento de las 3 rondas, *rate limit*/cuota, falla de herramienta o cualquier otro bloqueo), Antigravity **no toma el control en silencio**: se detiene e informa al Arquitecto (motivo y estado actual) presentando tres opciones explícitas: **continuar** (Antigravity asume la implementación con su propia cuota), **esperar** (pausar hasta reset de cuota o cambio de modelo) o **frenar** (abortar la ejecución actual).
* **Medición de calidad:**
  * Registrar un **comentario de veredicto** en cada Issue delegada documentando resultado, rondas requeridas y observaciones para evaluar la conveniencia de la delegación.

### Consecuencias
* **Positivas:**
  * Reduce el consumo de cuota en Antigravity durante la fase de escritura de código manteniendo intacta la gobernanza de ramas, PRs y ADRs.
  * Permite sustituir modelos en configuración sin alterar los skills ni el flujo de trabajo.
  * Genera trazabilidad cuantitativa (comentarios de veredicto por Issue) para decidir ajustes o reversión respecto al snapshot `pre-opencode-integration`.
* **Negativas / Trade-offs:**
  * **Rotación de modelos gratuitos:** Los identificadores gratuitos (`*-free`) pueden cambiar o depreciarse, exigiendo actualización periódica en la configuración.
  * **Límites de uso (rate limits):** Cuotas diarias o por minuto en tiers gratuitos pueden interrumpir delegaciones largas y disparar el gate humano (`continuar`, `esperar` o `frenar`) antes de consumir cuota de Antigravity.
  * **Privacidad:** El uso de proveedores/modelos gratuitos externos implica considerar la exposición del código; restringir la delegación a repositorios públicos o código no sensible salvo acuerdo explícito.

### Evaluación de Respaldo Local (Fase 7, #89)
* **Runtime evaluado y elegido:** **Ollama** (daemon nativo systemd en Linux, API OpenAI-compatible en `127.0.0.1:11434`, sin overhead de GUI). Descartados **LM Studio**, **Jan** y **GPT4All** (overhead Electron, orientación a chat o soporte limitado de *tool-calling* en GPU), así como **Cherry Studio**, **Moose** y **QV.AC** (clientes de chat sin ejecución agéntica sobre repositorios).
* **Benchmark sobre piloto (`Combat-Heroes#3`, RTX 5070 Ti 16 GB VRAM / 32 GB RAM):**
  * **Línea base (`opencode/deepseek-v4.1-flash-free`):** Aprobado en **1 ronda** (`8 tests OK` en `python3 -m unittest`).
  * **`ollama/qwen2.5-coder:latest` (7B, 4.7 GB):** Falló en ronda 1 (`37s`, `0` archivos editados) — emitió la llamada a herramienta como JSON en texto plano sin activar el protocolo de *tool-calling*.
  * **`ollama/qwen2.5-coder:14b` (14B, 9.0 GB):** Falló en ronda 1 (`10s`, `0` archivos editados) — incluso con `tool_call: true` y `num_ctx: 16384`, emitió `{"name": "shell", ...}` como texto plano sin etiquetas `<tool_call>`.
* **Decisión:** **Descartar por ahora** el uso de modelos locales 7B–14B como proveedor fallback de `dev`/`analyst` en OpenCode, manteniendo el **gate humano** (`continuar` / `esperar` / `frenar`) y la resolución **`paid` / `free` (`#96`)**. Se conserva **Ollama** como único runtime de referencia ante una eventual reevaluación con modelos de mayor porte o soporte nativo de *tool-calling*.

### Resolución Dinámica de Modelos y Política de Privacidad (`paid` / `free`, #96)
* **Tabla declarativa (`config/opencode-models.json`):** `bootstrap.sh` despliega la tabla `paid` / `free` en `~/.config/opencode/models.json`.
* **Resolución en `bin/opencode`:**
  * `opencode --active-tier` consulta `opencode-cli models` y devuelve `paid` si los modelos pagos declarados están disponibles, o `free` en caso contrario.
  * `opencode run --agent <dev|analyst>` inyecta automáticamente `--model <modelo_resuelto>` salvo que se pase `--model`/`-m` explícito, manteniendo intacto `stdout` (incluido `--format json`).
* **Política de privacidad por perfil:**
  * **`paid`:** Los repositorios privados quedan habilitados automáticamente para delegación.
  * **`free`:** La delegación permanece restringida a repositorios públicos o código no sensible salvo acuerdo explícito del Arquitecto.
