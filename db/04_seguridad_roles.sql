-- =====================================================================
-- ERP Novatech · Script de seguridad: rol de la API y privilegios
-- Sistemas de Información Integrados · UPAO 2026-20
--
-- Ejecutar DESPUÉS de 01_esquema_novatech.sql (y de 02/03 si se pobla).
-- Es reejecutable: usar el mismo script para instalar o para reparar permisos.
--
-- La API del ERP (Netlify Function) se conecta con el rol `erp_api`, de mínimo
-- privilegio: solo puede leer, insertar y actualizar. No puede crear ni borrar
-- tablas, y solo puede ELIMINAR filas en las 10 tablas de relación cuyo contenido
-- se reemplaza al editar (líneas de pedido, roles de usuario, etc.).
-- Las reglas de negocio las aplican los triggers de la base, no la API.
--
-- La CONTRASEÑA no se guarda en este archivo. Se asigna aparte:
--     ALTER ROLE erp_api PASSWORD '<contraseña-larga-aleatoria>';
--
-- Los roles por módulo del documento (rol_m1_ventas ... rol_m5_crm) y sus GRANT
-- entre esquemas están en referencia/esquema_documento.sql.
-- =====================================================================

-- 1. Rol de la API --------------------------------------------------
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_api') THEN
    CREATE ROLE erp_api LOGIN;
  ELSE
    ALTER ROLE erp_api LOGIN;
  END IF;
END $$;
-- No se indica NOSUPERUSER: un rol nuevo ya nace sin ese atributo y, en Supabase
-- (el rol postgres no es superusuario), nombrarlo da "permission denied to alter role".
ALTER ROLE erp_api NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;

-- 2. Acceso a los esquemas (sin CREATE) --------------------------------
GRANT USAGE ON SCHEMA seguridad, ventas, inventario, compras, finanzas, crm, ia, poblacion TO erp_api;
REVOKE CREATE ON SCHEMA seguridad, ventas, inventario, compras, finanzas, crm, ia, poblacion FROM erp_api;

-- 3. Lectura, inserción y actualización en todas las tablas ---------------
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA seguridad, ventas, inventario, compras, finanzas, crm, ia TO erp_api;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA seguridad, ventas, inventario, compras, finanzas, crm, ia TO erp_api;

-- 4. Sin DELETE salvo en tablas de relación que se reemplazan --------------
REVOKE DELETE, TRUNCATE ON ALL TABLES IN SCHEMA seguridad, ventas, inventario, compras, finanzas, crm, ia FROM erp_api;
GRANT DELETE ON
  seguridad.usuario_roles,      seguridad.rol_permisos,
  ventas.detalle_pedido,        ventas.pedido_cupon,        ventas.pedido_promocion,
  compras.lineas_compra,        compras.asignaciones_reposicion,
  finanzas.detalle_factura,
  crm.campania_producto,        crm.envios_campania
TO erp_api;

-- 5. Procedimiento de población (solo se invoca desde un administrador) ------
-- erp_api puede ver el esquema `poblacion` pero no necesita ejecutarlo.

-- 6. Seguridad a nivel de fila en las credenciales ----------------------
-- La política `api_credenciales` y ENABLE ROW LEVEL SECURITY están en 01_esquema_novatech.sql.
-- Se reafirma aquí por si se restauró sin ellas.
ALTER TABLE seguridad.credenciales ENABLE ROW LEVEL SECURITY;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'seguridad' AND tablename = 'credenciales' AND policyname = 'api_credenciales') THEN
    CREATE POLICY api_credenciales ON seguridad.credenciales TO erp_api USING (true) WITH CHECK (true);
  END IF;
END $$;
