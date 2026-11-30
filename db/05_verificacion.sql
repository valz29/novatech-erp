-- =====================================================================
-- ERP Novatech · Verificación posterior al despliegue
-- Sistemas de Información Integrados · UPAO 2026-20
--
-- Ejecutar al terminar la instalación (01, 02, 03, 04) o después de restaurar un respaldo:
--     psql -d novatech -f 05_verificacion.sql
-- Solo hace lecturas. Cada fila indica OK o FALLA; si hay alguna FALLA, no se pone en producción.
-- Los conteos de estructura son exactos; los de datos son mínimos (la base crece con el uso).
-- =====================================================================

WITH esq(nombre) AS (VALUES ('seguridad'),('ventas'),('inventario'),('compras'),('finanzas'),('crm'),('ia')),
tablas AS (
  SELECT c.oid, n.nspname, c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE c.relkind = 'r' AND n.nspname IN (SELECT nombre FROM esq)
),
api AS (SELECT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_api') AS existe),
chk(orden, grupo, prueba, esperado, obtenido) AS (
  -- Estructura
  SELECT 1, 'Estructura', 'Esquemas del ERP', '7', (SELECT count(*) FROM pg_namespace WHERE nspname IN (SELECT nombre FROM esq))::text
  UNION ALL SELECT 2, 'Estructura', 'Tablas', '72', (SELECT count(*) FROM tablas)::text
  UNION ALL SELECT 3, 'Estructura', 'Tablas sin clave primaria', '0',
    (SELECT count(*) FROM tablas t WHERE NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = t.oid AND k.contype = 'p'))::text
  UNION ALL SELECT 4, 'Estructura', 'Claves foráneas', '114',
    (SELECT count(*) FROM pg_constraint k WHERE k.contype = 'f' AND k.conrelid IN (SELECT oid FROM tablas))::text
  UNION ALL SELECT 5, 'Estructura', 'Claves foráneas sin validar', '0',
    (SELECT count(*) FROM pg_constraint k WHERE k.contype = 'f' AND NOT k.convalidated AND k.conrelid IN (SELECT oid FROM tablas))::text
  UNION ALL SELECT 6, 'Estructura', 'Restricciones CHECK', '144',
    (SELECT count(*) FROM pg_constraint k WHERE k.contype = 'c' AND k.conrelid IN (SELECT oid FROM tablas))::text
  UNION ALL SELECT 7, 'Reglas de negocio', 'Triggers del modelo', '59',
    (SELECT count(*) FROM pg_trigger g WHERE NOT g.tgisinternal AND g.tgrelid IN (SELECT oid FROM tablas))::text
  UNION ALL SELECT 8, 'Reglas de negocio', 'Triggers deshabilitados', '0',
    (SELECT count(*) FROM pg_trigger g WHERE NOT g.tgisinternal AND g.tgenabled = 'D' AND g.tgrelid IN (SELECT oid FROM tablas))::text
  UNION ALL SELECT 9, 'Reglas de negocio', 'Procedimiento de población instalado', '1',
    (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'poblacion' AND p.proname = 'sp_poblar_novatech')::text
  -- Seguridad
  UNION ALL SELECT 10, 'Seguridad', 'Rol erp_api existe', '1', (SELECT CASE WHEN existe THEN 1 ELSE 0 END FROM api)::text
  UNION ALL SELECT 11, 'Seguridad', 'erp_api: tablas con DELETE', '10',
    (SELECT CASE WHEN (SELECT existe FROM api) THEN (SELECT count(*) FROM tablas t WHERE has_table_privilege('erp_api', t.oid, 'DELETE')) ELSE -1 END)::text
  UNION ALL SELECT 12, 'Seguridad', 'erp_api: tablas sin SELECT/INSERT/UPDATE', '0',
    (SELECT CASE WHEN (SELECT existe FROM api) THEN (SELECT count(*) FROM tablas t WHERE NOT (has_table_privilege('erp_api', t.oid, 'SELECT') AND has_table_privilege('erp_api', t.oid, 'INSERT') AND has_table_privilege('erp_api', t.oid, 'UPDATE'))) ELSE -1 END)::text
  UNION ALL SELECT 13, 'Seguridad', 'erp_api: esquemas donde puede crear objetos', '0',
    (SELECT CASE WHEN (SELECT existe FROM api) THEN (SELECT count(*) FROM esq WHERE has_schema_privilege('erp_api', nombre, 'CREATE')) ELSE -1 END)::text
  UNION ALL SELECT 14, 'Seguridad', 'erp_api: es superusuario o evita RLS', '0',
    (SELECT CASE WHEN (SELECT existe FROM api) THEN (SELECT count(*) FROM pg_roles WHERE rolname = 'erp_api' AND (rolsuper OR rolbypassrls)) ELSE -1 END)::text
  UNION ALL SELECT 15, 'Seguridad', 'Seguridad por fila en seguridad.credenciales', '1',
    (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'seguridad' AND c.relname = 'credenciales' AND c.relrowsecurity)::text
  -- Datos iniciales (mínimos)
  UNION ALL SELECT 16, 'Datos iniciales', 'Roles (mínimo)', '>= 7', (SELECT count(*) FROM seguridad.roles)::text
  UNION ALL SELECT 17, 'Datos iniciales', 'Usuarios (mínimo)', '>= 7', (SELECT count(*) FROM seguridad.usuarios)::text
  UNION ALL SELECT 18, 'Datos iniciales', 'Permisos (mínimo)', '>= 1', (SELECT count(*) FROM seguridad.permisos)::text
  UNION ALL SELECT 19, 'Datos iniciales', 'Productos (mínimo)', '>= 1', (SELECT count(*) FROM inventario.productos)::text
  UNION ALL SELECT 20, 'Datos iniciales', 'Almacenes (mínimo)', '>= 1', (SELECT count(*) FROM inventario.almacenes)::text
  UNION ALL SELECT 21, 'Datos iniciales', 'Canales de comunicación (mínimo)', '>= 1', (SELECT count(*) FROM crm.canales_comunicacion)::text
  -- Coherencia del inventario
  UNION ALL SELECT 22, 'Coherencia', 'Existencias con stock disponible negativo', '0',
    (SELECT count(*) FROM inventario.existencias WHERE stock_disponible < 0)::text
)
SELECT orden AS n, grupo, prueba, esperado, obtenido,
  CASE WHEN esperado LIKE '>= %' THEN CASE WHEN obtenido::int >= substr(esperado, 4)::int THEN 'OK' ELSE 'FALLA' END
       WHEN esperado = obtenido THEN 'OK' ELSE 'FALLA' END AS resultado
FROM chk
UNION ALL
SELECT 99, 'RESUMEN', 'Pruebas con FALLA', '0',
  (SELECT count(*) FROM chk WHERE CASE WHEN esperado LIKE '>= %' THEN obtenido::int < substr(esperado, 4)::int ELSE esperado <> obtenido END)::text,
  CASE WHEN (SELECT count(*) FROM chk WHERE CASE WHEN esperado LIKE '>= %' THEN obtenido::int < substr(esperado, 4)::int ELSE esperado <> obtenido END) = 0 THEN 'OK' ELSE 'FALLA' END
ORDER BY 1;
