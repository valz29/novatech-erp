# Despliegue de la base de datos · ERP Novatech

Guía para instalar, verificar, respaldar, actualizar y operar la base de datos del ERP (PostgreSQL 17, desplegada en Supabase). Está organizada en ocho áreas, **tomando como referencia** ISO/IEC 27001 (seguridad de la información), ISO 22301 (continuidad del negocio) e ISO/IEC 25010 (calidad del producto, que ya aparece en el documento del proyecto). Son referencias de orden, **no se afirma que el ERP cumpla ninguna norma**.

En la práctica profesional no existe una norma única: una base se aprueba para producción cuando tiene respaldos probados, seguridad, forma de volver atrás y documentación. Por eso, al final hay una [lista de verificación](#lista-de-verificación-previa-a-producción) con el **estado real** de cada punto, incluidos los pendientes.

## Qué se entrega

| Archivo | Contenido | Se ejecuta |
|---|---|---|
| [`01_esquema_novatech.sql`](01_esquema_novatech.sql) | Estructura: 7 esquemas (+ `poblacion`), 72 tablas, restricciones, índices, funciones y 59 triggers | Siempre, primero |
| [`02_poblacion_datos.sql`](02_poblacion_datos.sql) | Datos: catálogos, usuarios y datos de demostración (794 filas) | Solo en bases de prueba o demostración (ver [datos de prueba](#lista-de-verificación-previa-a-producción)) |
| [`03_procedimiento_poblacion.sql`](03_procedimiento_poblacion.sql) | Procedimiento `poblacion.sp_poblar_novatech` que genera clientes y pedidos respetando los triggers | Opcional |
| [`04_seguridad_roles.sql`](04_seguridad_roles.sql) | Rol `erp_api` y sus privilegios (mínimo privilegio) | Siempre, después del 01; reejecutable |
| [`05_verificacion.sql`](05_verificacion.sql) | 22 comprobaciones de solo lectura (estructura, seguridad, datos iniciales) | Siempre, al terminar |
| [`migraciones-prototipo/`](migraciones-prototipo/) | Cambios que el prototipo aplicó sobre la base del grupo | Ya incluidas en el 01 |
| [`referencia/esquema_documento.sql`](referencia/esquema_documento.sql) | Scripts 00–06 del documento, con los roles por módulo (`rol_m1_ventas`…) | Referencia |
| [`schemaspy/`](schemaspy/LEEME.md) | Documentación generada de la base (tablas, columnas, relaciones) | Se consulta |

Los respaldos **no** están en el repositorio: contienen datos personales de clientes y hashes de contraseñas.

## Instalación desde cero

Requisitos: PostgreSQL 17 o superior (cliente `psql` y `pg_restore`) y una base vacía. Con permisos de superusuario, porque el script 02 desactiva los triggers durante la carga.

```bash
createdb novatech
psql -d novatech -v ON_ERROR_STOP=1 -f 01_esquema_novatech.sql
psql -d novatech -v ON_ERROR_STOP=1 -f 02_poblacion_datos.sql        # solo prueba/demo
psql -d novatech -v ON_ERROR_STOP=1 -f 03_procedimiento_poblacion.sql # opcional
psql -d novatech -v ON_ERROR_STOP=1 -f 04_seguridad_roles.sql
psql -d novatech -c "ALTER ROLE erp_api PASSWORD '<contraseña larga y aleatoria>'"
psql -d novatech -f 05_verificacion.sql                               # todas deben decir OK
```

La contraseña del rol `erp_api` se asigna aparte y se guarda en las variables de entorno de la API (`DB_PASSWORD`). Nunca va en un archivo del repositorio. La API se conecta por el **pooler de Supabase en modo sesión (puerto 5432)**; el modo transacción (6543) rompe el pipelining del cliente.

Este orden se probó sobre una base PostgreSQL vacía: los cinco scripts terminan sin errores, el procedimiento de población corre y las 22 comprobaciones del 05 dan OK. El script 04 se ejecutó dos veces seguidas sin problemas (es reejecutable).

## Las 8 áreas

### 1. Integridad
- **Qué hay:** claves primarias en las 72 tablas, 114 claves foráneas (todas `NO ACTION`), 144 restricciones `CHECK`, restricciones únicas y 59 triggers que aplican las reglas de negocio (pago antes de confirmar, stock solo por movimientos, umbral de aprobación, límites de cupón, no devolver más de lo vendido, no facturar más de lo recibido, auditoría de solo inserción).
- **Cómo se comprueba:** `05_verificacion.sql` (pruebas 2 a 9 y 22): cuenta tablas, FK, FK sin validar, triggers y triggers deshabilitados.
- **Cuidado:** el script 02 carga con `session_replication_role = replica` (sin triggers); por eso solo se usa para clonar datos de demostración, no para cargar datos reales.

### 2. Seguridad
- **Qué hay:** la API usa el rol `erp_api`, que solo puede leer, insertar y actualizar; puede borrar filas únicamente en 10 tablas de relación que se reemplazan al editar. No es superusuario, no evita la seguridad por fila y no puede crear objetos. Las contraseñas de usuarios se guardan como hash bcrypt (`seguridad.credenciales`, con seguridad por fila). Los accesos quedan en `seguridad.auditoria`. La conexión usa TLS del pooler de Supabase.
- **Cómo se aplica y se comprueba:** `04_seguridad_roles.sql` (reejecutable) y las pruebas 10 a 15 del 05.
- **Pendiente:** los roles por módulo del documento (`rol_m1_ventas`…`rol_m5_crm`) están en `referencia/esquema_documento.sql`, pero el prototipo no se conecta con ellos.

### 3. Rendimiento
- **Qué hay:** 191 índices (claves primarias, únicas y de apoyo a las FK). El pool de conexiones de la API usa 4 conexiones. Con los datos de demostración, la carga inicial de la aplicación (`/datos`) tarda entre 0,5 y 0,7 s.
- **No se hizo:** pruebas de carga. El documento fija RNF-003 y RNF-004 (100 usuarios conectados y 10 solicitudes por segundo) y no se han medido. La extensión `pg_stat_statements` está activa en Supabase y sirve para revisar consultas lentas cuando haya uso real.

### 4. Respaldo y recuperación
- **Respaldo:** `node scripts/respaldar.mjs` genera un archivo comprimido (`.dump`) con estructura y datos, comprueba que contenga las 72 tablas y conserva los últimos 7. Sale en `respaldos/`, carpeta ignorada por Git. Con `RESPALDO_DIR` se puede apuntar a otra carpeta.
- **Copia fuera del equipo:** el respaldo se copia a **Google Drive** (carpeta privada «Novatech ERP · Respaldos BD», sin compartir). La primera copia se hizo el 30 de noviembre de 2026. La subida se hace **con aprobación del responsable** cada vez, porque el archivo contiene datos personales.
- **Restauración:**

  ```bash
  createdb novatech_restaurada
  psql -d novatech_restaurada -c "CREATE ROLE erp_api NOLOGIN"          # la política de credenciales lo necesita
  pg_restore -d novatech_restaurada --no-owner --exit-on-error respaldos/novatech_AAAA-MM-DD_HHMM.dump
  psql -d novatech_restaurada -f 04_seguridad_roles.sql
  psql -d novatech_restaurada -f 05_verificacion.sql
  ```

  Probado: se respaldó la base desplegada, se restauró en una base vacía y las 22 comprobaciones dieron OK.
- **Límite:** el plan gratuito de Supabase **no tiene respaldos automáticos ni recuperación a un punto en el tiempo (PITR)**. Solo se puede volver al último respaldo manual. Esto no alcanza el RPO/RTO del plan de continuidad del documento.

### 5. Disponibilidad
- **Qué hay:** Supabase gestiona el servidor y Netlify, la API y el sitio. No se diseñó alta disponibilidad.
- **Límite:** el plan gratuito **pausa el proyecto tras 7 días sin uso** y no ofrece el 99,5 % del documento. Para reanudarlo basta entrar al panel de Supabase y usar *Restore project*.
- **Camino a producción real:** plan de pago con respaldos diarios y, si se necesita, PITR.

### 6. Despliegue controlado
Orden para instalar o actualizar:
1. Respaldar (`scripts/respaldar.mjs`) y comprobar que el archivo se restaura.
2. Probar el cambio sobre una **copia** (restaurar el respaldo en una base temporal).
3. Aplicar en producción, dentro de una transacción (`BEGIN … COMMIT`).
4. Ejecutar `05_verificacion.sql` y probar los flujos principales desde la aplicación.
5. Registrar el cambio (commit convencional y nota en este documento).

**Cómo aplicar futuras migraciones (convención propuesta, aún sin uso):**
- Una carpeta `db/migraciones/` con pares de archivos numerados: `V002__agregar_modulo_logistica.sql` y `V002__agregar_modulo_logistica__revertir.sql`.
- Cada migración es **aditiva** (crear tablas o columnas nuevas, con valores por defecto) para no destruir datos existentes. Los cambios destructivos se hacen en dos pasos separados por un periodo de prueba.
- Cada migración se prueba primero sobre una copia restaurada, con su script de reversión.
- **Revertir:** ejecutar el script `__revertir.sql` de la migración. Si no existe o falla, **restaurar el respaldo** hecho en el paso 1.
- Herramientas como Flyway, Liquibase o dbmate automatizan este proceso y dejan el historial de versiones; no se usan en el prototipo.

**Estado real:** las migraciones de `migraciones-prototipo/` se aplicaron una sola vez sobre la base del grupo y no tienen script de reversión. El proceso de arriba **no se ha probado**.

### 7. Mantenimiento
- Supabase ejecuta el autovacuum de PostgreSQL por defecto; no se configuró nada adicional.
- Revisar con regularidad: `seguridad.auditoria` (accesos y cambios), el espacio usado, las consultas lentas (`pg_stat_statements`) y los respaldos.
- Regenerar los scripts 01 y 02 desde la base desplegada con `node scripts/exportar-bd.mjs`, y la documentación de SchemaSpy con `node scripts/schemaspy.mjs`.
- Rotar la contraseña de `erp_api` y las claves (`JWT_SECRET`, `TIENDA_API_KEY`) cuando cambie el equipo.

### 8. Documentación
- [`README.md`](README.md): orden de los scripts. Este archivo: despliegue y operación.
- [`schemaspy/`](schemaspy/LEEME.md): tablas, columnas, relaciones y diagramas generados desde la base.
- [`referencia/esquema_documento.sql`](referencia/esquema_documento.sql): los scripts del documento del proyecto.
- Documento del proyecto: plan de continuidad, privilegios por esquema y requisitos no funcionales.

## Lista de verificación previa a producción

Estado real al 30 de noviembre de 2026.

| Estado | Punto | Detalle |
|---|---|---|
| ✅ | Estructura, relaciones e integridad | Script 01: 72 tablas, 114 FK, 144 CHECK y 59 triggers; verificado por `05_verificacion.sql` |
| ✅ | Datos iniciales verificados | Script 02 cargado y comprobado (roles, usuarios, permisos, catálogos) |
| ✅ | Usuarios y permisos | `erp_api` con mínimo privilegio, documentado en `04_seguridad_roles.sql` |
| ✅ | Conexiones protegidas | TLS del pooler de Supabase |
| ✅ | Restauración probada | Los scripts 01 a 04 sobre una base vacía, y un respaldo restaurado en otra base; el 05 da OK en ambos casos |
| ⚠️ | Backups | Script de respaldo probado y primera copia en Google Drive (carpeta privada, 30 de noviembre). Sigue siendo manual: falta programarlo, y no hay respaldos automáticos de Supabase |
| ⚠️ | Datos de prueba | Los datos de demostración siguen dentro; no hay un script que cargue solo los datos de referencia |
| ⚠️ | Migraciones y rollback | Convención propuesta; pendiente de probar |
| ❌ | Pruebas de carga y rendimiento | No se hicieron (RNF-003 y RNF-004 sin medir) |
| ❌ | Monitoreo y alertas | No hay. El plan gratuito pausa el proyecto tras 7 días sin uso y no tiene PITR |
