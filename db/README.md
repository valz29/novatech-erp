# Base de datos · ERP Novatech

Scripts de la base de datos PostgreSQL del ERP (desplegada en Supabase). Se ejecutan en este orden sobre una base vacía (el 02 y el 03 son opcionales en producción):

| # | Script | Contenido |
|---|---|---|
| 1 | [`01_esquema_novatech.sql`](01_esquema_novatech.sql) | **Script de la base de datos.** Estructura completa: esquemas `seguridad`, `ventas`, `inventario`, `compras`, `finanzas`, `crm`, `ia` y `poblacion`; 72 tablas con claves primarias y foráneas, restricciones `CHECK` y `UNIQUE`, índices, secuencias, 60 funciones y procedimientos, y 59 triggers con las reglas de negocio. |
| 2 | [`02_poblacion_datos.sql`](02_poblacion_datos.sql) | **Script de población.** `INSERT` de todos los registros de la base desplegada (794 filas), en orden de dependencias: usuarios, roles y permisos, catálogos, clientes, pedidos, inventario, compras, finanzas, CRM, auditoría e históricos de IA. |
| 3 | [`03_procedimiento_poblacion.sql`](03_procedimiento_poblacion.sql) | **Procedimiento de población.** Crea `poblacion.sp_poblar_novatech(p_clientes, p_pedidos)`, que genera clientes y pedidos recorriendo el flujo real del negocio (borrador → pago → confirmación con reserva → despacho → entrega). Cada paso es un `INSERT`/`UPDATE` normal validado por los triggers. |
| 4 | [`04_seguridad_roles.sql`](04_seguridad_roles.sql) | **Seguridad.** Rol `erp_api` de mínimo privilegio (leer, insertar y actualizar; borrar solo en 10 tablas de relación). Reejecutable. La contraseña se asigna aparte. |
| 5 | [`05_verificacion.sql`](05_verificacion.sql) | **Verificación.** 22 comprobaciones de solo lectura; todas deben decir `OK` antes de dar la base por buena. |

```bash
createdb novatech
psql -d novatech -f 01_esquema_novatech.sql
psql -d novatech -f 02_poblacion_datos.sql
psql -d novatech -f 03_procedimiento_poblacion.sql
psql -d novatech -c "CALL poblacion.sp_poblar_novatech(10, 30);"   -- 10 clientes y 30 pedidos más
psql -d novatech -f 04_seguridad_roles.sql
psql -d novatech -f 05_verificacion.sql
```

Notas:

- `02_poblacion_datos.sql` es una copia exacta de los datos, por lo que desactiva los triggers durante la carga (`session_replication_role = replica`, requiere superusuario). Para poblar respetando todas las reglas del modelo se usa el procedimiento del script 3.
- El procedimiento es reejecutable: cada llamada agrega clientes y pedidos con códigos correlativos, repone stock con entradas manuales cuando hace falta y deja un registro en `seguridad.auditoria`.
- Las contraseñas de los usuarios de demostración se guardan como hash bcrypt (`seguridad.credenciales`).
- Los scripts 01 y 02 se regeneran desde la base desplegada con `node scripts/exportar-bd.mjs` (usa `pg_dump`).
- Se probaron los cinco en orden sobre una base PostgreSQL vacía.

Instalación completa, respaldo y restauración, migraciones y estado real previo a producción: [`DESPLIEGUE.md`](DESPLIEGUE.md).

Otras carpetas:

- [`schemaspy/`](schemaspy/LEEME.md): documentación de la base generada con SchemaSpy (tablas, columnas, relaciones y diagramas). Abrir `schemaspy/index.html` en el navegador.
- [`referencia/esquema_documento.sql`](referencia/esquema_documento.sql): scripts 00–06 tal como aparecen en el documento del proyecto (con los títulos de cada integrante).
- [`migraciones-prototipo/`](migraciones-prototipo/): cambios que el prototipo aplicó sobre la base del grupo (credenciales, permisos por módulo, esquema `ia`, datos iniciales).
