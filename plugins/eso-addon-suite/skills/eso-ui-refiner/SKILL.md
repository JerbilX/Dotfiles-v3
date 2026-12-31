---
name: eso-ui-refiner
description: >-
  Autonomous, reversible UI/UX refinement workflow for Elder Scrolls Online (ESO / EsoUI) addons. Activate when the user says "refinar la UI" or asks to analyze, reorganize, simplify, or polish an ESO addon's interface autonomously for in-game testing (/reloadui). Overrides issue-refiner backlog-stop ceremony by isolating all changes under one epic and one dedicated branch off dev.
---

# ESO UI Refiner (`"refinar la UI"`)

Flujo estandarizado para analizar, simplificar e implementar mejoras de interfaz en cualquier addon de ESO de forma autónoma y reversible, para que el Arquitecto pruebe directamente en el juego (`/reloadui`) y corrija sobre la marcha.

> [!NOTE]
> **Alcance y no duplicación:** Para consultas de API EsoUI (`eso-mcp-server`), reglas Lua/XML, compliance ESOUI/Baertram, `edit_file` y empaquetado, sigue siempre [`eso-addon-development`](../eso-addon-development/SKILL.md) y su referencia `esoui-baertram-compliance.md`.

---

## 1. Contrato de Autonomía (Excepción acotada a `issue-refiner`)

Al activarse con **`"refinar la UI"`** (o un pedido equivalente sobre la UI de un addon ESO):
- **Aislamiento reversible (épica viva):** Cada addon mantiene **una única épica de UI abierta** (solo se cierra al finalizar el proyecto). Si ya existe una épica de UI abierta, reutilízala; cada ronda de `"refinar la UI"` abre una rama nueva desde `dev` (`feat/issue-<epic>-ui-<slug>`), o reutiliza la rama activa si la ronda sigue en curso.
- **Cero fricción por sub-issues ni spam en la épica:** No frenes para confirmar tickets individuales ni vuelques comentarios largos en la épica durante las iteraciones. Los detalles intermedios viven en los commits (`(#<epic>)`) y el resumen completo en el **PR de la ronda**.
- **Preguntas mínimas:** Pregunta **únicamente** ante ambigüedades reales de dominio o diseño que bloqueen la implementación. En el resto, toma la decisión más simple y clara para que el usuario la valide in-game.
- **Foco estricto en UI:** Si durante el análisis detectas problemas de arquitectura, límites de datos o automatizaciones backend, **no los mezcles** en la rama de UI; repórtalos brevemente como propuestas de Issues separadas.

---

## 2. Ciclo Operativo (`Análisis -> Implementación -> /reloadui`)

1. **Inspección rápida de la UI actual:** Lee únicamente los módulos de presentación/UI, layouts XML y strings afectados para detectar saturación, redundancia, affordance confusa o desincronización de estado.
2. **Propuesta breve + corte temprano:** Si el cambio es estructural o hay ambigüedad real, plantea las dudas imprescindibles antes de editar. Si el camino es claro, avanza directo.
3. **Implementación autónoma:** Aplica los cambios con `edit_file`, respetando las heurísticas de la Sección 3 y la jerarquía visual nativa de EsoUI.
4. **Validación en una sola pasada:**
   - Corre la suite local del repo (`./scripts/check.sh` y `./scripts/check-esoui.sh` si existen) y `eso_lint_code` / `eso_lint_xml` solo sobre los archivos modificados.
   - Haz commit (Conventional Commits en inglés, referenciando `(#<epic>)`) y push a la rama de UI.
5. **Devolución corta para prueba in-game:** Indica en pocas líneas qué probar con `/reloadui` y qué hallazgos fuera de alcance quedaron anotados aparte. No empaquetes `.zip` ni abras PR en cada iteración.
6. **Loop de corrección en vivo:** Cada ajuste que pida el usuario tras probar se aplica directo sobre la misma rama (con la misma validación y push) hasta uno de estos dos cierres:
   - **Aprobado:** abrir PR a `dev` usando **`Refs #<epic>`** (nunca `Closes #<epic>`, para mantener la épica viva). Tras el merge y borrado de la rama, agregar **una sola línea/resumen breve** en la épica linkeando el PR.
   - **Descartado:** eliminar la rama sin mergear y dejar **una sola línea** en la épica indicando qué se probó y por qué se descartó.

---

## 3. Heurísticas de UX/UI para Addons de ESO

Aplica estos criterios al auditar o rediseñar cualquier pantalla del addon:

1. **Sin indicadores crípticos:** No uses marcadores ASCII ambiguos (ej. `[*]`) en pestañas ni botones. Para señalar contenido opcional configurado en sub-pestañas, usa un **icono nativo claro** (ej. tilde).
2. **Fuente única de verdad para contadores:** Nunca dupliques una cantidad entre dos tabs/vistas ni agregues conteos dinámicos dentro de tooltips.
3. **Cero redundancia y jerarquía mínima:** Fusiona pestañas con poco contenido en su grupo padre, oculta encabezados que repitan la pestaña activa y usa nombres orientados a la acción del usuario.
4. **Divulgación progresiva en lugar de saturación:** Usa *tab switchers* para editores hermanos excluyentes y divulgación progresiva (toggle/checkbox) para secciones secundarias opcionales. Evita acordeones apilados y muros de texto planos sin separación visual.
5. **Affordance acorde a la interactividad:** No renderices filas de solo lectura o reordenables como botones primarios. Ubica acciones propias de cada fila (mapa, subir/bajar) **inline a la derecha en columnas alineadas**, mostrando solo metadatos clave (sin vistas previas largas de texto).
6. **Tooltips estáticos, breves y explicativos:** Explica *qué hace* la acción o pestaña (incluidos efectos secundarios no obvios), sin repetir la etiqueta del control ni incluir cantidades dinámicas.
7. **Tamaño de input acorde al dato:** Dimensiona cada `EditBox` según la semántica real del texto (ej. una línea acotada para mensajes efímeros), liberando espacio para controles vecinos.
8. **Ayuda mínima en línea:** No llenes la interfaz de textos explicativos; agrega una sola línea breve únicamente en vistas genuinamente no autoevidentes.
9. **Sincronización e invariante de estado:** El panel de detalle debe reflejar siempre el elemento seleccionado del panel principal. Al alternar entre modos o pestañas, preserva la selección y los borradores sin guardar de cada vista.
