# Documentación de la base de datos con SchemaSpy

[SchemaSpy](https://schemaspy.org) lee la base de datos y genera un **sitio web** con todas sus tablas, columnas, relaciones y diagramas. Es el equivalente a Swagger, pero para la base de datos.

## Cómo verla

1. Descarga o clona el repositorio.
2. Abre **`db/schemaspy/index.html`** con doble clic (se abre en el navegador, no necesita internet ni servidor).
3. Elige un esquema (`seguridad`, `ventas`, `inventario`, `compras`, `finanzas`, `crm`, `ia`).

Dentro de cada esquema:

| Pestaña | Qué muestra |
|---|---|
| **Tables** | Lista de tablas con su número de columnas, filas e hijos/padres |
| **Columns** | Todas las columnas con su tipo, si admiten nulo y a qué tabla apuntan |
| **Constraints** | Claves primarias, foráneas, únicas y CHECK |
| **Relationships** | Diagrama de relaciones del esquema (hay versión compacta y grande) |
| **Orphans** | Tablas sin relaciones |
| **Anomalies** | Posibles problemas del modelo (tablas sin clave, columnas sin índice, etc.) |
| **Routines** | Funciones y procedimientos (reglas de negocio) |

Al entrar a una tabla se ven sus columnas, los índices, los triggers y un diagrama con las tablas que la rodean. Se navega con clic en cualquier nombre de tabla.

## Cómo regenerarla

Hace falta Java 11+, [Graphviz](https://graphviz.org/download/) y dos archivos `.jar` en la carpeta `tools/` (no se suben al repositorio):

- `schemaspy.jar`: https://github.com/schemaspy/schemaspy/releases (versión 6.2.4)
- `postgresql.jar`: driver JDBC de https://jdbc.postgresql.org/download/

Con el archivo `.env` completo (variables `DB_*`):

```bash
node scripts/schemaspy.mjs
```

Se vuelve a generar esta carpeta leyendo la base desplegada. Solo hace lecturas del catálogo; no modifica datos.

## Notas

- Generada el 2026-11-30 desde PostgreSQL 17 (Supabase), con SchemaSpy 6.2.4.
- Los números de filas son los del momento de la generación.
- El script SQL de la estructura está en [`../01_esquema_novatech.sql`](../01_esquema_novatech.sql).
