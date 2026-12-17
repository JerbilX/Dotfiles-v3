# Mapa Local del Ecosistema

<!-- Ref: docs/adr/0004-frontera-motor-publico-mapa-ecosistema-local.md -->
<!--
  Uso:
  - Este archivo vive localmente en $CONFIG_DIR/ECOSYSTEM_MAP.md (por defecto ~/.gemini/config/ECOSYSTEM_MAP.md).
  - bootstrap.sh lo crea solo si no existe y nunca lo sobrescribe.
  - Descomenta o agrega filas activas en las tablas para habilitar alertas de impacto cruzado
    en issue-refiner e issue-driven-workflow. Mientras no existan filas activas, se omite la alerta.
-->

## 1. Source of Truth por Dominio

| Dominio / Capacidad | Repositorio Autoridad | Notas / Contratos |
| :--- | :--- | :--- |
<!--
| Autenticación y esquema de tokens | core-auth-service | Contrato JWT y claims públicos en openapi.yaml |
| Infraestructura y despliegues | platform-infra | Manifiestos de entorno, puertos y variables compartidas |
| Cliente web y UI | web-frontend | Consume SDK/contratos generados desde core-auth-service |
-->

## 2. Matriz de Acoplamientos Cruzados

| Origen (Repo / Ruta) | Destino Impactado | Contrato / Regla | Acción Requerida |
| :--- | :--- | :--- | :--- |
<!--
| core-auth-service (openapi.yaml) | web-frontend, mobile-app | Cambios en endpoints o claims rompen clientes | Regenerar SDK y validar compatibilidad antes de cerrar |
| core-auth-service (Dockerfile / env) | platform-infra | Nuevas variables obligatorias requieren provisión | Abrir Issue o actualizar manifiestos en platform-infra |
| shared-ui-kit (tokens/) | web-frontend | Tokens de diseño compartidos | Publicar versión y actualizar dependencia en web-frontend |
-->
