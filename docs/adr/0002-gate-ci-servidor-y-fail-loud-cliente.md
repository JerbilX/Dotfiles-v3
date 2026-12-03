---
status: accepted
date: 2026-12-03
decision-makers: [JerbilX, Antigravity]
supersedes: []
superseded-by: []
---

# 0002 - Gate de CI en Servidor por Visibilidad y Fail-Loud en Cliente

## Contexto y Planteamiento del Problema
Actualmente la verificación automatizada de CI (`scripts/check.sh` / `.github/workflows/check.yml`) solo se valida en el cliente cuando se ejecuta `pm-agent land`. Esto deja sin protección estructural los merges directos realizados desde `issue-driven-workflow` (por ejemplo, en el Paso 7 de tareas `N1`) y permite condiciones de carrera cuando `gh pr checks` devuelve una salida vacía antes de que los checks se registren o completen. Además, GitHub solo habilita GitHub Rulesets sin costo adicional en repositorios de visibilidad `PUBLIC` (en planes gratuitos), mientras que los repositorios `PRIVATE` no cuentan con esa protección en el servidor.

## Impulsores de la Decisión (Decision Drivers)
* **Integridad de las ramas `dev` y `main`:** Impedir que código que no supera el workflow `check` se fusione en ramas de integración o producción.
* **Gobernanza agnóstica de repositorios:** Definir la política según la visibilidad del repositorio (`PUBLIC` vs `PRIVATE`), sin hardcodear nombres de repositorios ni acoplar reglas a proyectos específicos.
* **Comportamiento *Fail-Loud* en el cliente:** Evitar falsos positivos ante respuestas vacías o estados pendientes/fallidos de `gh pr checks` antes de ejecutar un merge.
* **Compatibilidad con planes de GitHub:** Aprovechar las capacidades nativas de GitHub Rulesets donde están disponibles (`PUBLIC`) sin bloquear el flujo en repositorios privados (`PRIVATE`).

## Opciones Consideradas
* **Opción 1: Depender únicamente de la validación manual o de `pm-agent land`**
  * *Pro:* No requiere configuración adicional en GitHub ni cambios en el skill `issue-driven-workflow`.
  * *Contra:* Los merges directos en el Paso 7 de `issue-driven-workflow` quedan desprotegidos y cualquier condición de carrera con `gh pr checks` vacío permite fusionar sin CI verificado.
* **Opción 2: Exigir GitHub Rulesets en todos los repositorios independientemente de su visibilidad**
  * *Pro:* Protección uniforme en servidor.
  * *Contra:* Inviable en repositorios `PRIVATE` bajo cuentas/planes sin soporte de Rulesets en repositorios privados.
* **Opción 3: Gobernanza híbrida basada en visibilidad (`PUBLIC` con Rulesets en servidor + `PRIVATE` con gate fail-loud en cliente)**
  * *Pro:* En repositorios `PUBLIC` se aplican GitHub Rulesets en `dev` y `main` exigiendo el status check `check`; en repositorios `PRIVATE` no se aplican Rulesets y se confía en el gate *fail-loud* del cliente (`pm-agent land` y el Paso 7 de `issue-driven-workflow` validando `gh pr checks` cuando exista `.github/workflows/check.yml`).
  * *Contra:* Requiere mantener la disciplina del gate en cliente para repositorios `PRIVATE` y asegurar que todo flujo de merge consulte `gh pr checks` antes de `gh pr merge`.

## Decisión Adoptada
Opción elegida: **"Opción 3: Gobernanza híbrida basada en visibilidad (`PUBLIC` con Rulesets en servidor + `PRIVATE` con gate fail-loud en cliente)"**, estableciendo la siguiente regla de gobernanza:
* **Repositorios `PUBLIC`:** Aplicar GitHub Rulesets sobre las ramas `dev` y `main` exigiendo el status check `check` como requisito obligatorio antes del merge.
* **Repositorios `PRIVATE`:** No aplicar GitHub Rulesets; depender del gate *fail-loud* en cliente (`pm-agent land` y Paso 7 de `issue-driven-workflow`), validando `gh pr checks` antes de `gh pr merge` siempre que exista `.github/workflows/check.yml` en el repositorio y fallando explícitamente si los checks están vacíos, pendientes o en error.

### Consecuencias
* **Positivas:**
  * Protección garantizada en servidor para repositorios `PUBLIC` y cobertura consistente en cliente para repositorios `PRIVATE`.
  * Eliminación de merges accidentales por condiciones de carrera cuando `gh pr checks` aún no reporta resultados.
  * Política reutilizable entre múltiples repositorios sin acoplarse a nombres concretos.
* **Negativas / Trade-offs:**
  * Los repositorios `PRIVATE` siguen dependiendo de que los agentes y herramientas cliente ejecuten el flujo estándar (`pm-agent land` o `issue-driven-workflow` Paso 7) en lugar de fusionar directamente desde la interfaz web sin revisar checks.
