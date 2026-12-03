---
name: root-cause-coding
description: >-
  Code craft standards for minimal comments, fail-loud actionable errors, and root-cause debugging. ACTIVATE whenever writing, refactoring, or debugging code; do NOT activate for pure N0 queries or backlog refinement.
---

# Root-Cause Coding

Estándares de implementación para mantener código limpio, fallos explícitos y correcciones en el origen.

---

## 1. Comentarios Mínimos

- **Omitir docstrings y comentarios narrativos** en funciones, clases o bloques cuyo nombre, firma o flujo ya sean autoexplicativos.
- **Permitir comentarios inline únicamente** para documentar:
  - Restricciones externas no evidentes (quirks de APIs, límites de plataforma, orden obligatorio de ejecución).
  - Decisiones silenciosas imposibles de expresar en tipos, nombres o errores.
- **Trazabilidad ADR:** Mantener compatibilidad con comentarios de referencia arquitectónica (`-- Ref: docs/adr/NNNN-...` o `# Ref: docs/adr/NNNN-...`) cuando aplique.

## 2. Errores *Fail-Loud* y Accionables

- **Validar en los bordes:** Verificar invariantes, contratos y precondiciones al entrar en un módulo, función pública o frontera de I/O.
- **Fallar con contexto completo:** Lanzar errores explícitos que incluyan:
  1. La invariante o precondición rota.
  2. El valor o estado actual frente al esperado.
  3. Contexto e identificadores útiles para diagnosticar sin reproducir a ciegas (IDs, claves, ruta o paso del flujo).
- **Prohibido degradar en silencio:** No enmascarar entradas inválidas con valores por defecto arbitrarios salvo que el contrato lo especifique explícitamente.

## 3. Protocolo Anti-Parche

- **Prohibidos los *silent fallbacks*:** Nunca ocultar un bug con `if (!x) return`, retornos vacíos, `catch` mudos o comprobaciones defensivas que ignoren estados imposibles.
- **Prohibido relajar tests:** No debilitar aserciones, saltear casos ni adaptar expectativas de tests para que pasen frente a un comportamiento roto.
- **Diagnóstico obligatorio antes de editar:** Todo bugfix o ajuste ante un fallo debe seguir la cadena explícita:
  `síntoma → causa raíz → fix en el origen`

## 4. Higiene en Refactors y Limpiezas

- **Barrido transversal:** Al eliminar o refactorizar un patrón, buscar todas sus ocurrencias en el repo y resolverlas en una sola pasada.
- **Ciclo completo de estado (`write + read`):** Verificar escritura **y** consumo de todo flag, caché o dato auxiliar para evitar estado muerto.
- **Trazado de flujos y UI:** Al modificar hooks/listeners o tamaños dinámicos, verificar que no haya refrescos duplicados ni solapamiento de controles.
- **Criterio de corte:** Priorizar bugs latentes, código muerto y duplicación perceptible; evitar micro-optimizaciones salvo en *hot paths* medidos.
