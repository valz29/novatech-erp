Script del administrador: 00_administrador.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 00 · ADMINISTRADOR DEL PROYECTO
-- Ejecutar en Supabase > SQL Editor (rol postgres) antes que los demás scripts. Los scripts 00 a 06 pueden
-- volver a ejecutarse sin error: solo crean lo que todavía no existe.
-- Crea un rol por estudiante, un esquema por módulo, los permisos sobre esquemas y el esquema seguridad.
-- Las contraseñas NO se guardan en este archivo. Si un integrante necesita conectarse directamente, el
-- administrador la asigna en el SQL Editor, sin guardarla en ningún script:
--     ALTER ROLE rol_m1_ventas PASSWORD 'contraseña-segura-y-distinta';
-- Si Supabase pregunta por Row Level Security al crear tablas, elija "Run without RLS": estos esquemas no se
-- exponen a la API y el acceso se controla con los GRANT de los scripts.
-- 1. Roles de los estudiantes (uno por módulo; sin contraseña en el script)
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_m1_ventas') THEN CREATE ROLE rol_m1_ventas LOGIN; END IF; END $$;  -- Responsable: Marisella Davalos Alfaro · M1 Pedidos y Ventas
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_m2_inventario') THEN CREATE ROLE rol_m2_inventario LOGIN; END IF; END $$;  -- Responsable: Gabriel Leyva Valqui · M2 Inventario y Almacén
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_m3_compras') THEN CREATE ROLE rol_m3_compras LOGIN; END IF; END $$;  -- Responsable: Alejandro Valentino Rodriguez Gonzales · M3 Abastecimiento y Proveedores
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_m4_finanzas') THEN CREATE ROLE rol_m4_finanzas LOGIN; END IF; END $$;  -- Responsable: Piero Alcántara Rodriguez · M4 Finanzas y Pagos
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_m5_crm') THEN CREATE ROLE rol_m5_crm LOGIN; END IF; END $$;  -- Responsable: Diego Jara Tirado · M5 Clientes y CRM
-- Permite al administrador usar SET ROLE para las pruebas desde el SQL Editor
GRANT rol_m1_ventas TO postgres;
GRANT rol_m2_inventario TO postgres;
GRANT rol_m3_compras TO postgres;
GRANT rol_m4_finanzas TO postgres;
GRANT rol_m5_crm TO postgres;
-- 2. Esquemas: uno por módulo y uno transversal
CREATE SCHEMA IF NOT EXISTS seguridad;  -- Seguridad (transversal)
CREATE SCHEMA IF NOT EXISTS ventas;  -- M1 Pedidos y Ventas
CREATE SCHEMA IF NOT EXISTS inventario;  -- M2 Inventario y Almacén
CREATE SCHEMA IF NOT EXISTS compras;  -- M3 Abastecimiento y Proveedores
CREATE SCHEMA IF NOT EXISTS finanzas;  -- M4 Finanzas y Pagos
CREATE SCHEMA IF NOT EXISTS crm;  -- M5 Clientes y CRM
-- 3. Privilegios sobre esquemas: cada estudiante crea objetos solo en el esquema de su módulo
GRANT USAGE, CREATE ON SCHEMA ventas TO rol_m1_ventas;
GRANT USAGE, CREATE ON SCHEMA inventario TO rol_m2_inventario;
GRANT USAGE, CREATE ON SCHEMA compras TO rol_m3_compras;
GRANT USAGE, CREATE ON SCHEMA finanzas TO rol_m4_finanzas;
GRANT USAGE, CREATE ON SCHEMA crm TO rol_m5_crm;
-- USAGE en los demás esquemas solo permite ver los objetos; leer o referenciar una tabla exige un GRANT del dueño
GRANT USAGE ON SCHEMA seguridad TO rol_m1_ventas, rol_m2_inventario, rol_m3_compras, rol_m4_finanzas, rol_m5_crm;
GRANT USAGE ON SCHEMA ventas TO rol_m2_inventario, rol_m3_compras, rol_m4_finanzas, rol_m5_crm;
GRANT USAGE ON SCHEMA inventario TO rol_m1_ventas, rol_m3_compras, rol_m4_finanzas, rol_m5_crm;
GRANT USAGE ON SCHEMA compras TO rol_m1_ventas, rol_m2_inventario, rol_m4_finanzas, rol_m5_crm;
GRANT USAGE ON SCHEMA finanzas TO rol_m1_ventas, rol_m2_inventario, rol_m3_compras, rol_m5_crm;
GRANT USAGE ON SCHEMA crm TO rol_m1_ventas, rol_m2_inventario, rol_m3_compras, rol_m4_finanzas;
-- 4. Tablas del esquema seguridad (dueño: administrador)
CREATE TABLE IF NOT EXISTS seguridad.usuarios (
    cod_usuario                  VARCHAR(20) NOT NULL,
    nombres                      VARCHAR(100) NOT NULL,
    apellidos                    VARCHAR(100) NOT NULL,
    correo                       VARCHAR(150) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    fecha_creacion               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_usuarios PRIMARY KEY (cod_usuario),
    CONSTRAINT uq_usuarios_correo UNIQUE (correo),
    CONSTRAINT ck_usuarios_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
COMMENT ON TABLE seguridad.usuarios IS 'Usuarios internos del ERP.';
CREATE TABLE IF NOT EXISTS seguridad.roles (
    cod_rol                      VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(80) NOT NULL,
    descripcion                  TEXT,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT pk_roles PRIMARY KEY (cod_rol),
    CONSTRAINT uq_roles_nombre UNIQUE (nombre),
    CONSTRAINT ck_roles_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
COMMENT ON TABLE seguridad.roles IS 'Roles funcionales del ERP.';
CREATE TABLE IF NOT EXISTS seguridad.permisos (
    cod_permiso                  VARCHAR(20) NOT NULL,
    modulo                       VARCHAR(40) NOT NULL,
    accion                       VARCHAR(80) NOT NULL,
    descripcion                  TEXT,
    CONSTRAINT pk_permisos PRIMARY KEY (cod_permiso),
    CONSTRAINT uq_permisos_modulo_accion UNIQUE (modulo, accion)
);
COMMENT ON TABLE seguridad.permisos IS 'Acciones autorizables por módulo.';
CREATE TABLE IF NOT EXISTS seguridad.rol_permisos (
    cod_rol                      VARCHAR(20) NOT NULL,
    cod_permiso                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_rol_permisos PRIMARY KEY (cod_rol, cod_permiso),
    CONSTRAINT fk_rol_permisos_roles_cod_rol FOREIGN KEY (cod_rol) REFERENCES seguridad.roles (cod_rol),
    CONSTRAINT fk_rol_permisos_permisos_cod_permiso FOREIGN KEY (cod_permiso) REFERENCES seguridad.permisos (cod_permiso)
);
COMMENT ON TABLE seguridad.rol_permisos IS 'Permisos de cada rol (N:M).';
CREATE INDEX IF NOT EXISTS ix_rol_permisos_cod_permiso ON seguridad.rol_permisos (cod_permiso);
CREATE TABLE IF NOT EXISTS seguridad.usuario_roles (
    cod_usuario                  VARCHAR(20) NOT NULL,
    cod_rol                      VARCHAR(20) NOT NULL,
    fecha_asignacion             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_usuario_roles PRIMARY KEY (cod_usuario, cod_rol),
    CONSTRAINT fk_usuario_roles_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario),
    CONSTRAINT fk_usuario_roles_roles_cod_rol FOREIGN KEY (cod_rol) REFERENCES seguridad.roles (cod_rol)
);
COMMENT ON TABLE seguridad.usuario_roles IS 'Roles asignados a cada usuario (N:M).';
CREATE INDEX IF NOT EXISTS ix_usuario_roles_cod_rol ON seguridad.usuario_roles (cod_rol);
CREATE TABLE IF NOT EXISTS seguridad.auditoria (
    cod_auditoria                BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    fecha_hora                   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cod_usuario                  VARCHAR(20),
    modulo                       VARCHAR(40) NOT NULL,
    accion                       VARCHAR(80) NOT NULL,
    entidad                      VARCHAR(80) NOT NULL,
    id_registro                  VARCHAR(80),
    detalle                      JSONB,
    CONSTRAINT pk_auditoria PRIMARY KEY (cod_auditoria),
    CONSTRAINT fk_auditoria_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario)
);
COMMENT ON TABLE seguridad.auditoria IS 'Bitácora de acciones de los usuarios.';
CREATE INDEX IF NOT EXISTS ix_auditoria_cod_usuario ON seguridad.auditoria (cod_usuario);
-- 5. Tablas de seguridad que los módulos referencian
GRANT SELECT, REFERENCES ON seguridad.usuarios TO rol_m3_compras;
GRANT SELECT, REFERENCES ON seguridad.usuarios TO rol_m5_crm;
-- R-S1. La bitácora de auditoría solo admite inserciones (no se modifica ni se borra)
CREATE OR REPLACE FUNCTION seguridad.fn_auditoria_solo_insercion() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    RAISE EXCEPTION 'La auditoría es de solo inserción: no se modifica ni se borra';
END;
$$;
CREATE OR REPLACE TRIGGER tg_auditoria_solo_insercion
    BEFORE UPDATE OR DELETE ON seguridad.auditoria
    FOR EACH ROW EXECUTE FUNCTION seguridad.fn_auditoria_solo_insercion();
CREATE OR REPLACE TRIGGER tg_auditoria_sin_truncate
    BEFORE TRUNCATE ON seguridad.auditoria
    FOR EACH STATEMENT EXECUTE FUNCTION seguridad.fn_auditoria_solo_insercion();
Módulo 1 — Pedidos y Ventas (Marisella): 01_m1_ventas.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 01 · M1 PEDIDOS Y VENTAS · responsable: Marisella Davalos Alfaro (rol rol_m1_ventas)
-- Ejecutar con el usuario rol_m1_ventas. Desde el SQL Editor de Supabase, la línea SET ROLE cambia al rol del estudiante.
-- Crea las tablas del esquema ventas con sus PK, UNIQUE, CHECK y las FK internas del módulo.
-- Las FK hacia otros módulos se agregan después con 06_fk_entre_modulos.sql.
SET ROLE rol_m1_ventas;
CREATE TABLE IF NOT EXISTS ventas.opciones_entrega (
    cod_opcion                   VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    modalidad                    VARCHAR(30) NOT NULL,
    zona_cobertura               VARCHAR(150) NOT NULL,
    importe                      NUMERIC(12,2) NOT NULL,
    monto_min_gratuidad          NUMERIC(12,2),
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    cod_almacen                  VARCHAR(20),
    CONSTRAINT pk_opciones_entrega PRIMARY KEY (cod_opcion),
    CONSTRAINT ck_opciones_entrega_modalidad CHECK (modalidad IN ('DOMICILIO', 'RETIRO')),
    CONSTRAINT ck_opciones_entrega_importe CHECK (importe >= 0),
    CONSTRAINT ck_opciones_entrega_estado CHECK (estado IN ('ACTIVO', 'INACTIVO')),
    CONSTRAINT ck_opciones_entrega_regla1 CHECK (modalidad <> 'RETIRO' OR cod_almacen IS NOT NULL)
);
COMMENT ON TABLE ventas.opciones_entrega IS 'Catálogo de formas de entrega y tarifas.';
CREATE INDEX IF NOT EXISTS ix_opciones_entrega_cod_almacen ON ventas.opciones_entrega (cod_almacen);
CREATE TABLE IF NOT EXISTS ventas.promociones (
    cod_promocion                VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    descripcion                  TEXT,
    prioridad                    INTEGER NOT NULL DEFAULT 1,
    acumulable                   BOOLEAN NOT NULL DEFAULT FALSE,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVA',
    tipo_beneficio               VARCHAR(30) NOT NULL,
    valor_beneficio              NUMERIC(12,2) NOT NULL,
    fecha_hora_inicio            TIMESTAMP NOT NULL,
    fecha_hora_fin               TIMESTAMP NOT NULL,
    monto_minimo                 NUMERIC(12,2),
    cantidad_minima              INTEGER,
    CONSTRAINT pk_promociones PRIMARY KEY (cod_promocion),
    CONSTRAINT ck_promociones_estado CHECK (estado IN ('ACTIVA', 'INACTIVA')),
    CONSTRAINT ck_promociones_tipo_beneficio CHECK (tipo_beneficio IN ('PORCENTUAL', 'IMPORTE_FIJO', 'POR_CANTIDAD', 'COMPRE_X_LLEVE_Y', 'ENVIO_GRATIS')),
    CONSTRAINT ck_promociones_valor_beneficio CHECK (valor_beneficio >= 0),
    CONSTRAINT ck_promociones_regla1 CHECK (fecha_hora_fin > fecha_hora_inicio)
);
COMMENT ON TABLE ventas.promociones IS 'Beneficios comerciales automáticos.';
CREATE TABLE IF NOT EXISTS ventas.cupones (
    codigo                       VARCHAR(30) NOT NULL,
    acumulable                   BOOLEAN NOT NULL DEFAULT FALSE,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    tipo_beneficio               VARCHAR(30) NOT NULL,
    valor_beneficio              NUMERIC(12,2) NOT NULL,
    fecha_hora_inicio            TIMESTAMP NOT NULL,
    fecha_hora_fin               TIMESTAMP NOT NULL,
    limite_total                 INTEGER NOT NULL,
    limite_por_cliente           INTEGER NOT NULL,
    usos_contabilizados          INTEGER NOT NULL DEFAULT 0,
    monto_minimo                 NUMERIC(12,2),
    CONSTRAINT pk_cupones PRIMARY KEY (codigo),
    CONSTRAINT ck_cupones_estado CHECK (estado IN ('ACTIVO', 'INACTIVO', 'AGOTADO')),
    CONSTRAINT ck_cupones_tipo_beneficio CHECK (tipo_beneficio IN ('PORCENTUAL', 'IMPORTE_FIJO', 'ENVIO_GRATIS')),
    CONSTRAINT ck_cupones_valor_beneficio CHECK (valor_beneficio >= 0),
    CONSTRAINT ck_cupones_limite_total CHECK (limite_total > 0),
    CONSTRAINT ck_cupones_limite_por_cliente CHECK (limite_por_cliente > 0),
    CONSTRAINT ck_cupones_regla1 CHECK (fecha_hora_fin > fecha_hora_inicio),
    CONSTRAINT ck_cupones_regla2 CHECK (usos_contabilizados <= limite_total)
);
COMMENT ON TABLE ventas.cupones IS 'Descuentos activados con código.';
COMMENT ON COLUMN ventas.cupones.usos_contabilizados IS 'Derivado: conteo de usos en pedido_cupon.';
CREATE TABLE IF NOT EXISTS ventas.pedidos (
    cod_pedido                   VARCHAR(20) NOT NULL,
    fecha_creacion               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    modalidad_entrega            VARCHAR(30) NOT NULL,
    estado_pedido                VARCHAR(30) NOT NULL DEFAULT 'BORRADOR',
    estado_pago                  VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    observaciones                TEXT,
    fecha_embalaje               TIMESTAMP,
    fecha_entrega                TIMESTAMP,
    referencia_entrega           VARCHAR(100),
    canal_origen                 VARCHAR(30) NOT NULL,
    id_externo                   VARCHAR(50),
    subtotal                     NUMERIC(12,2) NOT NULL DEFAULT 0,
    descuento_total              NUMERIC(12,2) NOT NULL DEFAULT 0,
    costo_entrega                NUMERIC(12,2) NOT NULL DEFAULT 0,
    impuestos                    NUMERIC(12,2) NOT NULL DEFAULT 0,
    total                        NUMERIC(12,2) NOT NULL DEFAULT 0,
    fecha_cancelacion            TIMESTAMP,
    motivo_cancelacion           VARCHAR(255),
    cod_cliente                  VARCHAR(20) NOT NULL,
    num_direccion                INTEGER,
    cod_opcion                   VARCHAR(20),
    cod_almacen                  VARCHAR(20),
    cod_campania                 VARCHAR(20),
    CONSTRAINT pk_pedidos PRIMARY KEY (cod_pedido),
    CONSTRAINT uq_pedidos_canal_origen_id_externo UNIQUE (canal_origen, id_externo),
    CONSTRAINT uq_pedidos_cod_pedido_cod_cliente UNIQUE (cod_pedido, cod_cliente),
    CONSTRAINT ck_pedidos_modalidad_entrega CHECK (modalidad_entrega IN ('DOMICILIO', 'RETIRO')),
    CONSTRAINT ck_pedidos_estado_pedido CHECK (estado_pedido IN ('BORRADOR', 'PENDIENTE_PAGO', 'CONFIRMADO', 'PENDIENTE_STOCK', 'EN_PREPARACION', 'EMBALADO', 'DESPACHADO', 'ENTREGADO', 'CANCELADO')),
    CONSTRAINT ck_pedidos_total CHECK (total >= 0),
    CONSTRAINT ck_pedidos_regla1 CHECK (modalidad_entrega <> 'DOMICILIO' OR estado_pedido = 'BORRADOR' OR num_direccion IS NOT NULL),
    CONSTRAINT ck_pedidos_regla2 CHECK (total = subtotal - descuento_total + costo_entrega),
    CONSTRAINT ck_pedidos_regla3 CHECK (estado_pedido <> 'CANCELADO' OR (fecha_cancelacion IS NOT NULL AND motivo_cancelacion IS NOT NULL)),
    CONSTRAINT ck_pedidos_regla4 CHECK (estado_pedido <> 'ENTREGADO' OR fecha_entrega IS NOT NULL),
    CONSTRAINT ck_pedidos_regla5 CHECK (estado_pago IN ('PENDIENTE', 'PAGADO')),
    CONSTRAINT fk_pedidos_opciones_entrega_cod_opcion FOREIGN KEY (cod_opcion) REFERENCES ventas.opciones_entrega (cod_opcion)
);
COMMENT ON TABLE ventas.pedidos IS 'Venta a un cliente y su ciclo de vida.';
COMMENT ON COLUMN ventas.pedidos.estado_pago IS 'Derivado de finanzas.transacciones_pago.';
CREATE INDEX IF NOT EXISTS ix_pedidos_cod_cliente ON ventas.pedidos (cod_cliente);
CREATE INDEX IF NOT EXISTS ix_pedidos_cod_cliente_num_direccion ON ventas.pedidos (cod_cliente, num_direccion);
CREATE INDEX IF NOT EXISTS ix_pedidos_cod_opcion ON ventas.pedidos (cod_opcion);
CREATE INDEX IF NOT EXISTS ix_pedidos_cod_almacen ON ventas.pedidos (cod_almacen);
CREATE INDEX IF NOT EXISTS ix_pedidos_cod_campania ON ventas.pedidos (cod_campania);
CREATE INDEX IF NOT EXISTS ix_pedidos_estado_pedido_fecha_creacion ON ventas.pedidos (estado_pedido, fecha_creacion);
CREATE TABLE IF NOT EXISTS ventas.detalle_pedido (
    cod_pedido                   VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad_solicitada          INTEGER NOT NULL,
    precio_unitario              NUMERIC(12,2) NOT NULL,
    cantidad_preparada           INTEGER NOT NULL DEFAULT 0,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_detalle_pedido PRIMARY KEY (cod_pedido, num_linea),
    CONSTRAINT uq_detalle_pedido_cod_pedido_num_linea_cod_producto UNIQUE (cod_pedido, num_linea, cod_producto),
    CONSTRAINT ck_detalle_pedido_cantidad_solicitada CHECK (cantidad_solicitada > 0),
    CONSTRAINT ck_detalle_pedido_precio_unitario CHECK (precio_unitario >= 0),
    CONSTRAINT ck_detalle_pedido_regla1 CHECK (cantidad_preparada BETWEEN 0 AND cantidad_solicitada),
    CONSTRAINT fk_detalle_pedido_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido)
);
COMMENT ON TABLE ventas.detalle_pedido IS 'Líneas de producto de un pedido.';
CREATE INDEX IF NOT EXISTS ix_detalle_pedido_cod_producto ON ventas.detalle_pedido (cod_producto);
CREATE TABLE IF NOT EXISTS ventas.pedido_promocion (
    cod_pedido                   VARCHAR(20) NOT NULL,
    cod_promocion                VARCHAR(20) NOT NULL,
    monto_descuento              NUMERIC(12,2) NOT NULL,
    CONSTRAINT pk_pedido_promocion PRIMARY KEY (cod_pedido, cod_promocion),
    CONSTRAINT ck_pedido_promocion_monto_descuento CHECK (monto_descuento >= 0),
    CONSTRAINT fk_pedido_promocion_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido),
    CONSTRAINT fk_pedido_promocion_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones (cod_promocion)
);
COMMENT ON TABLE ventas.pedido_promocion IS 'Relación N:M APLICA.';
CREATE INDEX IF NOT EXISTS ix_pedido_promocion_cod_promocion ON ventas.pedido_promocion (cod_promocion);
CREATE TABLE IF NOT EXISTS ventas.pedido_cupon (
    cod_pedido                   VARCHAR(20) NOT NULL,
    codigo                       VARCHAR(30) NOT NULL,
    monto_descuento              NUMERIC(12,2) NOT NULL,
    estado_uso                   VARCHAR(30) NOT NULL DEFAULT 'APLICADO',
    CONSTRAINT pk_pedido_cupon PRIMARY KEY (cod_pedido, codigo),
    CONSTRAINT ck_pedido_cupon_monto_descuento CHECK (monto_descuento >= 0),
    CONSTRAINT ck_pedido_cupon_estado_uso CHECK (estado_uso IN ('APLICADO', 'CONSUMIDO', 'ANULADO')),
    CONSTRAINT fk_pedido_cupon_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido),
    CONSTRAINT fk_pedido_cupon_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones (codigo)
);
COMMENT ON TABLE ventas.pedido_cupon IS 'Relación N:M USA.';
CREATE INDEX IF NOT EXISTS ix_pedido_cupon_codigo ON ventas.pedido_cupon (codigo);
CREATE TABLE IF NOT EXISTS ventas.promocion_producto (
    cod_promocion                VARCHAR(20) NOT NULL,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_promocion_producto PRIMARY KEY (cod_promocion, cod_producto),
    CONSTRAINT fk_promocion_producto_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones (cod_promocion)
);
COMMENT ON TABLE ventas.promocion_producto IS 'Relación N:M ALCANZA.';
CREATE INDEX IF NOT EXISTS ix_promocion_producto_cod_producto ON ventas.promocion_producto (cod_producto);
CREATE TABLE IF NOT EXISTS ventas.promocion_categoria (
    cod_promocion                VARCHAR(20) NOT NULL,
    cod_categoria                VARCHAR(20) NOT NULL,
    CONSTRAINT pk_promocion_categoria PRIMARY KEY (cod_promocion, cod_categoria),
    CONSTRAINT fk_promocion_categoria_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones (cod_promocion)
);
COMMENT ON TABLE ventas.promocion_categoria IS 'Relación N:M ABARCA.';
CREATE INDEX IF NOT EXISTS ix_promocion_categoria_cod_categoria ON ventas.promocion_categoria (cod_categoria);
CREATE TABLE IF NOT EXISTS ventas.cupon_producto (
    codigo                       VARCHAR(30) NOT NULL,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_cupon_producto PRIMARY KEY (codigo, cod_producto),
    CONSTRAINT fk_cupon_producto_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones (codigo)
);
COMMENT ON TABLE ventas.cupon_producto IS 'Relación N:M RESTRINGE.';
CREATE INDEX IF NOT EXISTS ix_cupon_producto_cod_producto ON ventas.cupon_producto (cod_producto);
CREATE TABLE IF NOT EXISTS ventas.cupon_categoria (
    codigo                       VARCHAR(30) NOT NULL,
    cod_categoria                VARCHAR(20) NOT NULL,
    CONSTRAINT pk_cupon_categoria PRIMARY KEY (codigo, cod_categoria),
    CONSTRAINT fk_cupon_categoria_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones (codigo)
);
COMMENT ON TABLE ventas.cupon_categoria IS 'Relación N:M LIMITA.';
CREATE INDEX IF NOT EXISTS ix_cupon_categoria_cod_categoria ON ventas.cupon_categoria (cod_categoria);
CREATE TABLE IF NOT EXISTS ventas.solicitudes_devolucion (
    cod_devolucion               VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    motivo                       VARCHAR(150) NOT NULL,
    descripcion                  TEXT,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'SOLICITADA',
    cod_pedido                   VARCHAR(20) NOT NULL,
    CONSTRAINT pk_solicitudes_devolucion PRIMARY KEY (cod_devolucion),
    CONSTRAINT uq_solicitudes_devolucion_cod_devolucion_cod_pedido UNIQUE (cod_devolucion, cod_pedido),
    CONSTRAINT ck_solicitudes_devolucion_estado CHECK (estado IN ('SOLICITADA', 'PARCIALMENTE_RECIBIDA', 'PROCESADA')),
    CONSTRAINT fk_solicitudes_devolucion_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido)
);
COMMENT ON TABLE ventas.solicitudes_devolucion IS 'Solicitudes de devolución de un pedido entregado.';
CREATE INDEX IF NOT EXISTS ix_solicitudes_devolucion_cod_pedido ON ventas.solicitudes_devolucion (cod_pedido);
CREATE TABLE IF NOT EXISTS ventas.detalle_devolucion (
    cod_devolucion               VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad_solicitada          INTEGER NOT NULL,
    cantidad_recibida            INTEGER NOT NULL DEFAULT 0,
    cod_pedido                   VARCHAR(20) NOT NULL,
    num_linea_pedido             INTEGER NOT NULL,
    CONSTRAINT pk_detalle_devolucion PRIMARY KEY (cod_devolucion, num_linea),
    CONSTRAINT ck_detalle_devolucion_cantidad_solicitada CHECK (cantidad_solicitada > 0),
    CONSTRAINT ck_detalle_devolucion_regla1 CHECK (cantidad_recibida BETWEEN 0 AND cantidad_solicitada),
    CONSTRAINT fk_detalle_devolucion_solicitudes_devolucion_cod_devolucion_cod FOREIGN KEY (cod_devolucion, cod_pedido) REFERENCES ventas.solicitudes_devolucion (cod_devolucion, cod_pedido),
    CONSTRAINT fk_detalle_devolucion_detalle_pedido_cod_pedido_num_linea_pedid FOREIGN KEY (cod_pedido, num_linea_pedido) REFERENCES ventas.detalle_pedido (cod_pedido, num_linea)
);
COMMENT ON TABLE ventas.detalle_devolucion IS 'Productos y cantidades a devolver.';
CREATE INDEX IF NOT EXISTS ix_detalle_devolucion_cod_devolucion_cod_pedido ON ventas.detalle_devolucion (cod_devolucion, cod_pedido);
CREATE INDEX IF NOT EXISTS ix_detalle_devolucion_cod_pedido_num_linea_pedido ON ventas.detalle_devolucion (cod_pedido, num_linea_pedido);
-- ===== Reglas de negocio del módulo (triggers) =====
-- R-V1. Pedido: estado de pago derivado de las transacciones aprobadas y validaciones por estado
CREATE OR REPLACE FUNCTION ventas.fn_pedidos_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_pagado NUMERIC;
BEGIN
    SELECT coalesce(sum(o.importe), 0) INTO v_pagado
    FROM finanzas.transacciones_pago t JOIN finanzas.operaciones_financieras o ON o.cod_operacion = t.cod_operacion
    WHERE t.cod_pedido = NEW.cod_pedido AND t.estado = 'PAGADO';
    NEW.estado_pago := CASE WHEN v_pagado > 0 AND v_pagado >= NEW.total THEN 'PAGADO' ELSE 'PENDIENTE' END;
    IF NEW.estado_pedido IN ('CONFIRMADO', 'PENDIENTE_STOCK', 'EN_PREPARACION', 'EMBALADO', 'DESPACHADO', 'ENTREGADO') THEN
        IF NEW.estado_pago <> 'PAGADO' THEN
            RAISE EXCEPTION 'El pedido % no puede pasar a % sin el pago aprobado', NEW.cod_pedido, NEW.estado_pedido;
        END IF;
        IF (TG_OP = 'INSERT' OR OLD.estado_pedido IN ('BORRADOR', 'PENDIENTE_PAGO')) AND
           EXISTS (SELECT 1 FROM crm.clientes c WHERE c.cod_cliente = NEW.cod_cliente AND c.estado = 'BLOQUEADO') THEN
            RAISE EXCEPTION 'El cliente % está bloqueado: no se pueden confirmar sus pedidos', NEW.cod_cliente;
        END IF;
    END IF;
    IF NEW.estado_pedido IN ('DESPACHADO', 'ENTREGADO') AND
       NOT EXISTS (SELECT 1 FROM inventario.despachos d WHERE d.cod_pedido = NEW.cod_pedido) THEN
        RAISE EXCEPTION 'El pedido % no tiene despacho registrado', NEW.cod_pedido;
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.estado_pedido IN ('ENTREGADO', 'CANCELADO') AND NEW.estado_pedido <> OLD.estado_pedido THEN
        RAISE EXCEPTION 'El pedido % ya está % y no cambia de estado', NEW.cod_pedido, OLD.estado_pedido;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pedidos_reglas
    BEFORE INSERT OR UPDATE ON ventas.pedidos
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedidos_reglas();
-- R-V2. Cupón: usos contabilizados derivados de pedido_cupon; estado AGOTADO al llegar al límite
CREATE OR REPLACE FUNCTION ventas.fn_cupones_derivados() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    SELECT count(*) INTO NEW.usos_contabilizados FROM ventas.pedido_cupon WHERE codigo = NEW.codigo AND estado_uso <> 'ANULADO';
    IF NEW.estado = 'ACTIVO' AND NEW.usos_contabilizados >= NEW.limite_total THEN
        NEW.estado := 'AGOTADO';
    ELSIF NEW.estado = 'AGOTADO' AND NEW.usos_contabilizados < NEW.limite_total THEN
        NEW.estado := 'ACTIVO';
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_cupones_derivados
    BEFORE INSERT OR UPDATE ON ventas.cupones
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_cupones_derivados();
-- R-V3. Aplicación de cupones: vigencia, límites, monto mínimo, productos o categorías y acumulación
CREATE OR REPLACE FUNCTION ventas.fn_pedido_cupon_validar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    c ventas.cupones%ROWTYPE;
    p ventas.pedidos%ROWTYPE;
    v_n INTEGER;
    v_desc NUMERIC;
BEGIN
    SELECT * INTO c FROM ventas.cupones WHERE codigo = NEW.codigo;
    SELECT * INTO p FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido;
    IF TG_OP = 'INSERT' OR NEW.estado_uso <> 'ANULADO' THEN
        IF NEW.estado_uso <> 'ANULADO' AND (TG_OP = 'INSERT' OR OLD.estado_uso = 'ANULADO') THEN
            IF c.estado <> 'ACTIVO' THEN
                RAISE EXCEPTION 'El cupón % no está activo (estado %)', c.codigo, c.estado;
            END IF;
            IF p.fecha_creacion NOT BETWEEN c.fecha_hora_inicio AND c.fecha_hora_fin THEN
                RAISE EXCEPTION 'El cupón % no está vigente en la fecha del pedido %', c.codigo, p.cod_pedido;
            END IF;
            IF c.usos_contabilizados >= c.limite_total THEN
                RAISE EXCEPTION 'El cupón % alcanzó su límite total de % usos', c.codigo, c.limite_total;
            END IF;
            SELECT count(*) INTO v_n FROM ventas.pedido_cupon pc JOIN ventas.pedidos x ON x.cod_pedido = pc.cod_pedido
            WHERE pc.codigo = c.codigo AND pc.estado_uso <> 'ANULADO' AND x.cod_cliente = p.cod_cliente AND pc.cod_pedido <> NEW.cod_pedido;
            IF v_n >= c.limite_por_cliente THEN
                RAISE EXCEPTION 'El cliente % ya usó el cupón % el máximo de % veces', p.cod_cliente, c.codigo, c.limite_por_cliente;
            END IF;
        END IF;
        IF c.monto_minimo IS NOT NULL AND p.subtotal < c.monto_minimo THEN
            RAISE EXCEPTION 'El pedido % no alcanza el monto mínimo del cupón % (%)', p.cod_pedido, c.codigo, c.monto_minimo;
        END IF;
        IF (EXISTS (SELECT 1 FROM ventas.cupon_producto WHERE codigo = c.codigo) OR EXISTS (SELECT 1 FROM ventas.cupon_categoria WHERE codigo = c.codigo))
           AND NOT EXISTS (SELECT 1 FROM ventas.detalle_pedido dp JOIN inventario.productos pr ON pr.cod_producto = dp.cod_producto
                           WHERE dp.cod_pedido = p.cod_pedido
                             AND (EXISTS (SELECT 1 FROM ventas.cupon_producto cp WHERE cp.codigo = c.codigo AND cp.cod_producto = dp.cod_producto)
                               OR EXISTS (SELECT 1 FROM ventas.cupon_categoria cc WHERE cc.codigo = c.codigo AND cc.cod_categoria = pr.cod_categoria))) THEN
            RAISE EXCEPTION 'El pedido % no tiene productos a los que aplique el cupón %', p.cod_pedido, c.codigo;
        END IF;
        IF NOT c.acumulable AND (EXISTS (SELECT 1 FROM ventas.pedido_cupon WHERE cod_pedido = NEW.cod_pedido AND codigo <> NEW.codigo AND estado_uso <> 'ANULADO')
                                 OR EXISTS (SELECT 1 FROM ventas.pedido_promocion WHERE cod_pedido = NEW.cod_pedido)) THEN
            RAISE EXCEPTION 'El cupón % no es acumulable con otros descuentos del pedido %', c.codigo, p.cod_pedido;
        END IF;
        IF EXISTS (SELECT 1 FROM ventas.pedido_cupon pc JOIN ventas.cupones x ON x.codigo = pc.codigo
                   WHERE pc.cod_pedido = NEW.cod_pedido AND pc.codigo <> NEW.codigo AND pc.estado_uso <> 'ANULADO' AND NOT x.acumulable)
           OR EXISTS (SELECT 1 FROM ventas.pedido_promocion pp JOIN ventas.promociones x ON x.cod_promocion = pp.cod_promocion
                      WHERE pp.cod_pedido = NEW.cod_pedido AND NOT x.acumulable) THEN
            RAISE EXCEPTION 'El pedido % ya tiene un descuento no acumulable', p.cod_pedido;
        END IF;
        SELECT coalesce(sum(monto_descuento), 0) INTO v_desc FROM (
            SELECT monto_descuento FROM ventas.pedido_cupon WHERE cod_pedido = NEW.cod_pedido AND codigo <> NEW.codigo AND estado_uso <> 'ANULADO'
            UNION ALL SELECT monto_descuento FROM ventas.pedido_promocion WHERE cod_pedido = NEW.cod_pedido) d;
        IF v_desc + NEW.monto_descuento > p.descuento_total THEN
            RAISE EXCEPTION 'Los descuentos aplicados al pedido % superan su descuento total (%)', p.cod_pedido, p.descuento_total;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pedido_cupon_validar
    BEFORE INSERT OR UPDATE ON ventas.pedido_cupon
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_cupon_validar();
CREATE OR REPLACE FUNCTION ventas.fn_pedido_cupon_contar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE ventas.cupones SET usos_contabilizados = usos_contabilizados WHERE codigo IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.codigo ELSE NEW.codigo END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pedido_cupon_contar
    AFTER INSERT OR UPDATE OR DELETE ON ventas.pedido_cupon
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_cupon_contar();
-- R-V4. Aplicación de promociones: vigencia, mínimos, productos o categorías y acumulación
CREATE OR REPLACE FUNCTION ventas.fn_pedido_promocion_validar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    pr ventas.promociones%ROWTYPE;
    p ventas.pedidos%ROWTYPE;
    v_cant INTEGER;
    v_desc NUMERIC;
BEGIN
    SELECT * INTO pr FROM ventas.promociones WHERE cod_promocion = NEW.cod_promocion;
    SELECT * INTO p FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido;
    IF pr.estado <> 'ACTIVA' OR p.fecha_creacion NOT BETWEEN pr.fecha_hora_inicio AND pr.fecha_hora_fin THEN
        RAISE EXCEPTION 'La promoción % no está activa o vigente en la fecha del pedido %', pr.cod_promocion, p.cod_pedido;
    END IF;
    IF pr.monto_minimo IS NOT NULL AND p.subtotal < pr.monto_minimo THEN
        RAISE EXCEPTION 'El pedido % no alcanza el monto mínimo de la promoción %', p.cod_pedido, pr.cod_promocion;
    END IF;
    SELECT coalesce(sum(dp.cantidad_solicitada), 0) INTO v_cant
    FROM ventas.detalle_pedido dp JOIN inventario.productos x ON x.cod_producto = dp.cod_producto
    WHERE dp.cod_pedido = p.cod_pedido
      AND ((NOT EXISTS (SELECT 1 FROM ventas.promocion_producto WHERE cod_promocion = pr.cod_promocion)
            AND NOT EXISTS (SELECT 1 FROM ventas.promocion_categoria WHERE cod_promocion = pr.cod_promocion))
           OR EXISTS (SELECT 1 FROM ventas.promocion_producto pp WHERE pp.cod_promocion = pr.cod_promocion AND pp.cod_producto = dp.cod_producto)
           OR EXISTS (SELECT 1 FROM ventas.promocion_categoria pc WHERE pc.cod_promocion = pr.cod_promocion AND pc.cod_categoria = x.cod_categoria));
    IF v_cant = 0 OR v_cant < coalesce(pr.cantidad_minima, 0) THEN
        RAISE EXCEPTION 'El pedido % no tiene productos suficientes a los que aplique la promoción %', p.cod_pedido, pr.cod_promocion;
    END IF;
    IF NOT pr.acumulable AND (EXISTS (SELECT 1 FROM ventas.pedido_promocion WHERE cod_pedido = NEW.cod_pedido AND cod_promocion <> NEW.cod_promocion)
                              OR EXISTS (SELECT 1 FROM ventas.pedido_cupon WHERE cod_pedido = NEW.cod_pedido AND estado_uso <> 'ANULADO')) THEN
        RAISE EXCEPTION 'La promoción % no es acumulable con otros descuentos del pedido %', pr.cod_promocion, p.cod_pedido;
    END IF;
    IF EXISTS (SELECT 1 FROM ventas.pedido_promocion pp JOIN ventas.promociones x ON x.cod_promocion = pp.cod_promocion
               WHERE pp.cod_pedido = NEW.cod_pedido AND pp.cod_promocion <> NEW.cod_promocion AND NOT x.acumulable)
       OR EXISTS (SELECT 1 FROM ventas.pedido_cupon pc JOIN ventas.cupones x ON x.codigo = pc.codigo
                  WHERE pc.cod_pedido = NEW.cod_pedido AND pc.estado_uso <> 'ANULADO' AND NOT x.acumulable) THEN
        RAISE EXCEPTION 'El pedido % ya tiene un descuento no acumulable', p.cod_pedido;
    END IF;
    SELECT coalesce(sum(monto_descuento), 0) INTO v_desc FROM (
        SELECT monto_descuento FROM ventas.pedido_promocion WHERE cod_pedido = NEW.cod_pedido AND cod_promocion <> NEW.cod_promocion
        UNION ALL SELECT monto_descuento FROM ventas.pedido_cupon WHERE cod_pedido = NEW.cod_pedido AND estado_uso <> 'ANULADO') d;
    IF v_desc + NEW.monto_descuento > p.descuento_total THEN
        RAISE EXCEPTION 'Los descuentos aplicados al pedido % superan su descuento total (%)', p.cod_pedido, p.descuento_total;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pedido_promocion_validar
    BEFORE INSERT OR UPDATE ON ventas.pedido_promocion
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_promocion_validar();
-- R-V5. Devoluciones: solo de pedidos entregados y sin superar lo vendido; cantidad recibida derivada de Inventario
CREATE OR REPLACE FUNCTION ventas.fn_solicitudes_devolucion_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_sol INTEGER;
    v_rec INTEGER;
BEGIN
    IF TG_OP = 'INSERT' AND NOT EXISTS (SELECT 1 FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido AND estado_pedido = 'ENTREGADO') THEN
        RAISE EXCEPTION 'Solo se puede solicitar la devolución de un pedido entregado (%)', NEW.cod_pedido;
    END IF;
    SELECT coalesce(sum(cantidad_solicitada), 0), coalesce(sum(cantidad_recibida), 0) INTO v_sol, v_rec
    FROM ventas.detalle_devolucion WHERE cod_devolucion = NEW.cod_devolucion;
    NEW.estado := CASE WHEN v_rec = 0 THEN 'SOLICITADA' WHEN v_rec < v_sol THEN 'PARCIALMENTE_RECIBIDA' ELSE 'PROCESADA' END;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_solicitudes_devolucion_reglas
    BEFORE INSERT OR UPDATE ON ventas.solicitudes_devolucion
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_solicitudes_devolucion_reglas();
CREATE OR REPLACE FUNCTION ventas.fn_detalle_devolucion_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_dev INTEGER;
    v_vend INTEGER;
BEGIN
    SELECT coalesce(sum(cantidad_recibida), 0) INTO NEW.cantidad_recibida
    FROM inventario.recepciones_devolucion WHERE cod_devolucion = NEW.cod_devolucion AND num_linea = NEW.num_linea;
    SELECT coalesce(sum(cantidad_solicitada), 0) INTO v_dev FROM ventas.detalle_devolucion
    WHERE cod_pedido = NEW.cod_pedido AND num_linea_pedido = NEW.num_linea_pedido
      AND NOT (cod_devolucion = NEW.cod_devolucion AND num_linea = NEW.num_linea);
    SELECT cantidad_solicitada INTO v_vend FROM ventas.detalle_pedido WHERE cod_pedido = NEW.cod_pedido AND num_linea = NEW.num_linea_pedido;
    IF v_dev + NEW.cantidad_solicitada > v_vend THEN
        RAISE EXCEPTION 'Las devoluciones de la línea %-% suman % y superan lo vendido (%)', NEW.cod_pedido, NEW.num_linea_pedido, v_dev + NEW.cantidad_solicitada, v_vend;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_devolucion_reglas
    BEFORE INSERT OR UPDATE ON ventas.detalle_devolucion
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_detalle_devolucion_reglas();
CREATE OR REPLACE FUNCTION ventas.fn_detalle_devolucion_estado() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE ventas.solicitudes_devolucion SET estado = estado
    WHERE cod_devolucion = CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_devolucion ELSE NEW.cod_devolucion END;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_devolucion_estado
    AFTER INSERT OR UPDATE OR DELETE ON ventas.detalle_devolucion
    FOR EACH ROW EXECUTE FUNCTION ventas.fn_detalle_devolucion_estado();
-- Permisos que el dueño del módulo concede a otros módulos para sus FK (lectura y referencia, sin modificación)
GRANT SELECT, REFERENCES ON ventas.cupones TO rol_m5_crm;
GRANT SELECT, REFERENCES ON ventas.detalle_devolucion TO rol_m2_inventario;
GRANT SELECT, REFERENCES ON ventas.detalle_pedido TO rol_m2_inventario;
GRANT SELECT, REFERENCES ON ventas.pedidos TO rol_m2_inventario;
GRANT SELECT, REFERENCES ON ventas.pedidos TO rol_m4_finanzas;
GRANT SELECT, REFERENCES ON ventas.pedidos TO rol_m5_crm;
GRANT SELECT, REFERENCES ON ventas.promociones TO rol_m5_crm;
GRANT SELECT, REFERENCES ON ventas.solicitudes_devolucion TO rol_m4_finanzas;
-- Permisos de columna para procesos entre módulos (solo la columna que cada proceso actualiza)
GRANT UPDATE (estado_pago) ON ventas.pedidos TO rol_m4_finanzas;          -- Finanzas recalcula el estado de pago al registrar cobros
GRANT UPDATE (estado_pedido) ON ventas.pedidos TO rol_m2_inventario;      -- Inventario marca el pedido como DESPACHADO
GRANT UPDATE (cantidad_recibida) ON ventas.detalle_devolucion TO rol_m2_inventario;  -- Inventario actualiza lo recibido
GRANT SELECT ON ventas.detalle_pedido TO rol_m4_finanzas;                 -- Finanzas valida los productos del comprobante
RESET ROLE;
Módulo 2 — Inventario y Almacén (Gabriel): 02_m2_inventario.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 02 · M2 INVENTARIO Y ALMACÉN · responsable: Gabriel Leyva Valqui (rol rol_m2_inventario)
-- Ejecutar con el usuario rol_m2_inventario. Desde el SQL Editor de Supabase, la línea SET ROLE cambia al rol del estudiante.
-- Crea las tablas del esquema inventario con sus PK, UNIQUE, CHECK y las FK internas del módulo.
-- Las FK hacia otros módulos se agregan después con 06_fk_entre_modulos.sql.
SET ROLE rol_m2_inventario;
CREATE TABLE IF NOT EXISTS inventario.almacenes (
    cod_almacen                  VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    es_punto_retiro              BOOLEAN NOT NULL DEFAULT FALSE,
    calle                        VARCHAR(100) NOT NULL,
    numero                       VARCHAR(20) NOT NULL,
    distrito                     VARCHAR(100) NOT NULL,
    ciudad                       VARCHAR(100) NOT NULL,
    referencia                   VARCHAR(150),
    horario_retiro               VARCHAR(100),
    instrucciones_retiro         TEXT,
    CONSTRAINT pk_almacenes PRIMARY KEY (cod_almacen),
    CONSTRAINT uq_almacenes_nombre UNIQUE (nombre),
    CONSTRAINT ck_almacenes_estado CHECK (estado IN ('ACTIVO', 'INACTIVO')),
    CONSTRAINT ck_almacenes_regla1 CHECK (NOT es_punto_retiro OR horario_retiro IS NOT NULL)
);
COMMENT ON TABLE inventario.almacenes IS 'Locales donde se guarda stock.';
CREATE TABLE IF NOT EXISTS inventario.categorias (
    cod_categoria                VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    descripcion                  TEXT,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT pk_categorias PRIMARY KEY (cod_categoria),
    CONSTRAINT uq_categorias_nombre UNIQUE (nombre),
    CONSTRAINT ck_categorias_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
COMMENT ON TABLE inventario.categorias IS 'Clasificación de productos.';
CREATE TABLE IF NOT EXISTS inventario.productos (
    cod_producto                 VARCHAR(20) NOT NULL,
    sku                          VARCHAR(50) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    descripcion                  TEXT,
    unidad_medida                VARCHAR(20) NOT NULL,
    precio_venta                 NUMERIC(12,2) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    cod_categoria                VARCHAR(20) NOT NULL,
    CONSTRAINT pk_productos PRIMARY KEY (cod_producto),
    CONSTRAINT uq_productos_sku UNIQUE (sku),
    CONSTRAINT ck_productos_precio_venta CHECK (precio_venta > 0),
    CONSTRAINT ck_productos_estado CHECK (estado IN ('ACTIVO', 'INACTIVO')),
    CONSTRAINT fk_productos_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias (cod_categoria)
);
COMMENT ON TABLE inventario.productos IS 'Artículos que se venden y compran.';
CREATE INDEX IF NOT EXISTS ix_productos_cod_categoria ON inventario.productos (cod_categoria);
CREATE TABLE IF NOT EXISTS inventario.existencias (
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    stock_fisico                 INTEGER NOT NULL DEFAULT 0,
    stock_reserva_temporal       INTEGER NOT NULL DEFAULT 0,
    stock_reserva_confirmada     INTEGER NOT NULL DEFAULT 0,
    stock_disponible             INTEGER GENERATED ALWAYS AS (stock_fisico - stock_reserva_temporal - stock_reserva_confirmada) STORED,
    CONSTRAINT pk_existencias PRIMARY KEY (cod_producto, cod_almacen),
    CONSTRAINT ck_existencias_stock_fisico CHECK (stock_fisico >= 0),
    CONSTRAINT ck_existencias_stock_reserva_temporal CHECK (stock_reserva_temporal >= 0),
    CONSTRAINT ck_existencias_stock_reserva_confirmada CHECK (stock_reserva_confirmada >= 0),
    CONSTRAINT ck_existencias_regla1 CHECK (stock_reserva_temporal + stock_reserva_confirmada <= stock_fisico),
    CONSTRAINT fk_existencias_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto),
    CONSTRAINT fk_existencias_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes (cod_almacen)
);
COMMENT ON TABLE inventario.existencias IS 'Stock de un producto en un almacén (entidad débil).';
CREATE INDEX IF NOT EXISTS ix_existencias_cod_almacen ON inventario.existencias (cod_almacen);
CREATE TABLE IF NOT EXISTS inventario.reservas (
    cod_reserva                  VARCHAR(20) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    cantidad                     INTEGER NOT NULL,
    fecha_creacion               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_vencimiento            TIMESTAMP,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'VIGENTE',
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    cod_pedido                   VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    CONSTRAINT pk_reservas PRIMARY KEY (cod_reserva),
    CONSTRAINT ck_reservas_tipo CHECK (tipo IN ('TEMPORAL', 'CONFIRMADA')),
    CONSTRAINT ck_reservas_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_reservas_estado CHECK (estado IN ('VIGENTE', 'LIBERADA', 'VENCIDA', 'CONSUMIDA')),
    CONSTRAINT ck_reservas_regla1 CHECK (tipo <> 'TEMPORAL' OR fecha_vencimiento IS NOT NULL),
    CONSTRAINT fk_reservas_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias (cod_producto, cod_almacen)
);
COMMENT ON TABLE inventario.reservas IS 'Unidades apartadas para una línea de pedido.';
CREATE INDEX IF NOT EXISTS ix_reservas_cod_producto_cod_almacen ON inventario.reservas (cod_producto, cod_almacen);
CREATE INDEX IF NOT EXISTS ix_reservas_cod_pedido_num_linea_cod_producto ON inventario.reservas (cod_pedido, num_linea, cod_producto);
CREATE TABLE IF NOT EXISTS inventario.sugerencias_transferencia (
    cod_sugerencia               VARCHAR(20) NOT NULL,
    cantidad_sugerida            INTEGER NOT NULL,
    motivo                       TEXT NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen_origen           VARCHAR(20) NOT NULL,
    cod_almacen_destino          VARCHAR(20) NOT NULL,
    CONSTRAINT pk_sugerencias_transferencia PRIMARY KEY (cod_sugerencia),
    CONSTRAINT uq_sugerencias_transferencia_cod_sugerencia_cod_producto_cod_al UNIQUE (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino),
    CONSTRAINT ck_sugerencias_transferencia_cantidad_sugerida CHECK (cantidad_sugerida > 0),
    CONSTRAINT ck_sugerencias_transferencia_estado CHECK (estado IN ('PENDIENTE', 'ACEPTADA', 'MODIFICADA', 'DESCARTADA')),
    CONSTRAINT ck_sugerencias_transferencia_regla1 CHECK (cod_almacen_origen <> cod_almacen_destino),
    CONSTRAINT fk_sugerencias_transferencia_cod_producto_cod_almacen_origen FOREIGN KEY (cod_producto, cod_almacen_origen) REFERENCES inventario.existencias (cod_producto, cod_almacen),
    CONSTRAINT fk_sugerencias_transferencia_cod_producto_cod_almacen_destino FOREIGN KEY (cod_producto, cod_almacen_destino) REFERENCES inventario.existencias (cod_producto, cod_almacen)
);
COMMENT ON TABLE inventario.sugerencias_transferencia IS 'Propuestas de la IA para mover stock (opcional).';
CREATE INDEX IF NOT EXISTS ix_sugerencias_transferencia_cod_producto_cod_almacen_origen ON inventario.sugerencias_transferencia (cod_producto, cod_almacen_origen);
CREATE INDEX IF NOT EXISTS ix_sugerencias_transferencia_cod_producto_cod_almacen_destino ON inventario.sugerencias_transferencia (cod_producto, cod_almacen_destino);
CREATE TABLE IF NOT EXISTS inventario.transferencias (
    cod_transferencia            VARCHAR(20) NOT NULL,
    cantidad                     INTEGER NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    referencia                   VARCHAR(150),
    motivo                       TEXT NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'BORRADOR',
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen_origen           VARCHAR(20) NOT NULL,
    cod_almacen_destino          VARCHAR(20) NOT NULL,
    cod_sugerencia               VARCHAR(20),
    CONSTRAINT pk_transferencias PRIMARY KEY (cod_transferencia),
    CONSTRAINT uq_transferencias_cod_sugerencia UNIQUE (cod_sugerencia),
    CONSTRAINT ck_transferencias_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_transferencias_estado CHECK (estado IN ('BORRADOR', 'CONFIRMADA', 'CANCELADA')),
    CONSTRAINT ck_transferencias_regla1 CHECK (cod_almacen_origen <> cod_almacen_destino),
    CONSTRAINT fk_transferencias_existencias_cod_producto_cod_almacen_origen FOREIGN KEY (cod_producto, cod_almacen_origen) REFERENCES inventario.existencias (cod_producto, cod_almacen),
    CONSTRAINT fk_transferencias_existencias_cod_producto_cod_almacen_destino FOREIGN KEY (cod_producto, cod_almacen_destino) REFERENCES inventario.existencias (cod_producto, cod_almacen),
    CONSTRAINT fk_transferencias_sugerencias_transferencia_cod_sugerencia_cod_ FOREIGN KEY (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino) REFERENCES inventario.sugerencias_transferencia (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino)
);
COMMENT ON TABLE inventario.transferencias IS 'Traslados de stock entre almacenes.';
CREATE INDEX IF NOT EXISTS ix_transferencias_cod_producto_cod_almacen_origen ON inventario.transferencias (cod_producto, cod_almacen_origen);
CREATE INDEX IF NOT EXISTS ix_transferencias_cod_producto_cod_almacen_destino ON inventario.transferencias (cod_producto, cod_almacen_destino);
CREATE INDEX IF NOT EXISTS ix_transferencias_cod_sugerencia_cod_producto_cod_almacen_orige ON inventario.transferencias (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino);
CREATE TABLE IF NOT EXISTS inventario.conteos_fisicos (
    cod_conteo                   VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cantidad_contada             INTEGER NOT NULL,
    stock_registrado             INTEGER NOT NULL,
    diferencia                   INTEGER GENERATED ALWAYS AS (cantidad_contada - stock_registrado) STORED,
    observacion                  TEXT,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'REGISTRADO',
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_conteos_fisicos PRIMARY KEY (cod_conteo),
    CONSTRAINT uq_conteos_fisicos_cod_conteo_cod_producto_cod_almacen UNIQUE (cod_conteo, cod_producto, cod_almacen),
    CONSTRAINT ck_conteos_fisicos_cantidad_contada CHECK (cantidad_contada >= 0),
    CONSTRAINT ck_conteos_fisicos_estado CHECK (estado IN ('REGISTRADO', 'CONFIRMADO')),
    CONSTRAINT fk_conteos_fisicos_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias (cod_producto, cod_almacen)
);
COMMENT ON TABLE inventario.conteos_fisicos IS 'Inventarios físicos por producto y almacén.';
CREATE INDEX IF NOT EXISTS ix_conteos_fisicos_cod_producto_cod_almacen ON inventario.conteos_fisicos (cod_producto, cod_almacen);
CREATE TABLE IF NOT EXISTS inventario.despachos (
    cod_despacho                 VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    transportista                VARCHAR(100),
    referencia_seguimiento       VARCHAR(150),
    cod_pedido                   VARCHAR(20) NOT NULL,
    CONSTRAINT pk_despachos PRIMARY KEY (cod_despacho),
    CONSTRAINT uq_despachos_cod_pedido UNIQUE (cod_pedido)
);
COMMENT ON TABLE inventario.despachos IS 'Salida física de un pedido embalado.';
CREATE TABLE IF NOT EXISTS inventario.recepciones_devolucion (
    cod_recepcion_dev            VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cantidad_recibida            INTEGER NOT NULL,
    condicion                    VARCHAR(30) NOT NULL,
    cod_devolucion               VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_recepciones_devolucion PRIMARY KEY (cod_recepcion_dev),
    CONSTRAINT ck_recepciones_devolucion_cantidad_recibida CHECK (cantidad_recibida > 0),
    CONSTRAINT ck_recepciones_devolucion_condicion CHECK (condicion IN ('REINTEGRABLE', 'MERMA')),
    CONSTRAINT fk_recepciones_devolucion_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes (cod_almacen)
);
COMMENT ON TABLE inventario.recepciones_devolucion IS 'Recepción física de unidades devueltas.';
CREATE INDEX IF NOT EXISTS ix_recepciones_devolucion_cod_devolucion_num_linea ON inventario.recepciones_devolucion (cod_devolucion, num_linea);
CREATE INDEX IF NOT EXISTS ix_recepciones_devolucion_cod_almacen ON inventario.recepciones_devolucion (cod_almacen);
CREATE TABLE IF NOT EXISTS inventario.movimientos_inventario (
    cod_movimiento               VARCHAR(20) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    cantidad                     INTEGER NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    motivo                       TEXT NOT NULL,
    referencia                   VARCHAR(150),
    observacion                  TEXT,
    saldo_resultante             INTEGER NOT NULL,
    origen                       VARCHAR(30) NOT NULL,
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    cod_transferencia            VARCHAR(20),
    cod_conteo                   VARCHAR(20),
    cod_despacho                 VARCHAR(20),
    cod_recepcion_dev            VARCHAR(20),
    cod_recepcion_compra         VARCHAR(20),
    num_linea_recepcion          INTEGER,
    CONSTRAINT pk_movimientos_inventario PRIMARY KEY (cod_movimiento),
    CONSTRAINT uq_movimientos_inventario_cod_conteo UNIQUE (cod_conteo),
    CONSTRAINT uq_movimientos_inventario_cod_recepcion_dev UNIQUE (cod_recepcion_dev),
    CONSTRAINT uq_movimientos_inventario_cod_recepcion_compra_num_linea_recepc UNIQUE (cod_recepcion_compra, num_linea_recepcion),
    CONSTRAINT ck_movimientos_inventario_tipo CHECK (tipo IN ('ENTRADA', 'SALIDA', 'MERMA', 'SOBRANTE', 'AJUSTE')),
    CONSTRAINT ck_movimientos_inventario_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_movimientos_inventario_saldo_resultante CHECK (saldo_resultante >= 0),
    CONSTRAINT ck_movimientos_inventario_origen CHECK (origen IN ('MANUAL', 'TRANSFERENCIA', 'CONTEO', 'DESPACHO', 'DEVOLUCION', 'COMPRA')),
    CONSTRAINT ck_movimientos_inventario_regla1 CHECK (num_nonnulls(cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra) <= 1),
    CONSTRAINT ck_movimientos_inventario_regla2 CHECK ((cod_recepcion_compra IS NULL) = (num_linea_recepcion IS NULL)),
    CONSTRAINT ck_movimientos_inventario_regla3 CHECK ((origen = 'TRANSFERENCIA') = (cod_transferencia IS NOT NULL) AND (origen = 'CONTEO') = (cod_conteo IS NOT NULL) AND (origen = 'DESPACHO') = (cod_despacho IS NOT NULL) AND (origen = 'DEVOLUCION') = (cod_recepcion_dev IS NOT NULL) AND (origen = 'COMPRA') = (cod_recepcion_compra IS NOT NULL)),
    CONSTRAINT ck_movimientos_inventario_regla4 CHECK ((origen <> 'DESPACHO' OR tipo = 'SALIDA') AND (origen NOT IN ('COMPRA', 'DEVOLUCION') OR tipo = 'ENTRADA') AND (origen <> 'TRANSFERENCIA' OR tipo IN ('SALIDA', 'ENTRADA')) AND (origen <> 'CONTEO' OR tipo IN ('SOBRANTE', 'MERMA'))),
    CONSTRAINT fk_movimientos_inventario_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias (cod_producto, cod_almacen),
    CONSTRAINT fk_movimientos_inventario_transferencias_cod_transferencia FOREIGN KEY (cod_transferencia) REFERENCES inventario.transferencias (cod_transferencia),
    CONSTRAINT fk_movimientos_inventario_conteos_fisicos_cod_conteo_cod_produc FOREIGN KEY (cod_conteo, cod_producto, cod_almacen) REFERENCES inventario.conteos_fisicos (cod_conteo, cod_producto, cod_almacen),
    CONSTRAINT fk_movimientos_inventario_despachos_cod_despacho FOREIGN KEY (cod_despacho) REFERENCES inventario.despachos (cod_despacho),
    CONSTRAINT fk_movimientos_inventario_recepciones_devolucion_cod_recepcion_ FOREIGN KEY (cod_recepcion_dev) REFERENCES inventario.recepciones_devolucion (cod_recepcion_dev)
);
COMMENT ON TABLE inventario.movimientos_inventario IS 'Kárdex: cada entrada o salida de stock con un solo origen.';
CREATE INDEX IF NOT EXISTS ix_movimientos_inventario_cod_transferencia ON inventario.movimientos_inventario (cod_transferencia);
CREATE INDEX IF NOT EXISTS ix_movimientos_inventario_cod_conteo_cod_producto_cod_almacen ON inventario.movimientos_inventario (cod_conteo, cod_producto, cod_almacen);
CREATE INDEX IF NOT EXISTS ix_movimientos_inventario_cod_despacho ON inventario.movimientos_inventario (cod_despacho);
CREATE INDEX IF NOT EXISTS ix_movimientos_inventario_cod_producto_cod_almacen_fecha ON inventario.movimientos_inventario (cod_producto, cod_almacen, fecha);
-- ===== Reglas de negocio del módulo (triggers) =====
CREATE SEQUENCE IF NOT EXISTS inventario.seq_movimientos;  -- códigos de los movimientos generados automáticamente
-- R-I1. Existencias: el stock físico solo cambia mediante movimientos; las reservas se derivan de las reservas vigentes
CREATE OR REPLACE FUNCTION inventario.fn_existencias_derivados() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.stock_fisico <> 0 THEN
            RAISE EXCEPTION 'Las existencias se crean con stock 0; el ingreso inicial se registra con un movimiento de inventario';
        END IF;
    ELSIF NEW.stock_fisico IS DISTINCT FROM OLD.stock_fisico AND coalesce(current_setting('erp.mov_stock', true), '') <> '1' THEN
        RAISE EXCEPTION 'El stock físico de % en % solo cambia mediante movimientos de inventario', NEW.cod_producto, NEW.cod_almacen;
    END IF;
    SELECT coalesce(sum(cantidad) FILTER (WHERE tipo = 'TEMPORAL'), 0), coalesce(sum(cantidad) FILTER (WHERE tipo = 'CONFIRMADA'), 0)
    INTO NEW.stock_reserva_temporal, NEW.stock_reserva_confirmada
    FROM inventario.reservas WHERE cod_producto = NEW.cod_producto AND cod_almacen = NEW.cod_almacen AND estado = 'VIGENTE';
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_existencias_derivados
    BEFORE INSERT OR UPDATE ON inventario.existencias
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_existencias_derivados();
-- R-I2. Reservas: en el almacén del pedido, sin superar la línea pedida y sin reactivarse; actualizan las existencias
CREATE OR REPLACE FUNCTION inventario.fn_reservas_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_cant INTEGER;
    v_alm VARCHAR;
    v_total INTEGER;
BEGIN
    SELECT dp.cantidad_solicitada, p.cod_almacen INTO v_cant, v_alm
    FROM ventas.detalle_pedido dp JOIN ventas.pedidos p ON p.cod_pedido = dp.cod_pedido
    WHERE dp.cod_pedido = NEW.cod_pedido AND dp.num_linea = NEW.num_linea;
    IF v_alm IS DISTINCT FROM NEW.cod_almacen THEN
        RAISE EXCEPTION 'La reserva % debe hacerse en el almacén del pedido (%)', NEW.cod_reserva, coalesce(v_alm, 'sin almacén');
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.estado <> 'VIGENTE' AND NEW.estado <> OLD.estado THEN
        RAISE EXCEPTION 'La reserva % ya está % y no cambia de estado', NEW.cod_reserva, OLD.estado;
    END IF;
    IF NEW.estado = 'VIGENTE' THEN
        SELECT coalesce(sum(cantidad), 0) INTO v_total FROM inventario.reservas
        WHERE cod_pedido = NEW.cod_pedido AND num_linea = NEW.num_linea AND estado = 'VIGENTE' AND cod_reserva <> NEW.cod_reserva;
        IF v_total + NEW.cantidad > v_cant THEN
            RAISE EXCEPTION 'Las reservas vigentes de la línea %-% superan la cantidad pedida (%)', NEW.cod_pedido, NEW.num_linea, v_cant;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_reservas_reglas
    BEFORE INSERT OR UPDATE ON inventario.reservas
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_reservas_reglas();
CREATE OR REPLACE FUNCTION inventario.fn_reservas_existencias() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        UPDATE inventario.existencias SET stock_fisico = stock_fisico WHERE cod_producto = OLD.cod_producto AND cod_almacen = OLD.cod_almacen;
    END IF;
    IF TG_OP <> 'DELETE' THEN
        UPDATE inventario.existencias SET stock_fisico = stock_fisico WHERE cod_producto = NEW.cod_producto AND cod_almacen = NEW.cod_almacen;
    END IF;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_reservas_existencias
    AFTER INSERT OR UPDATE OR DELETE ON inventario.reservas
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_reservas_existencias();
-- R-I3. Movimientos: coinciden con su documento de origen, calculan el saldo, no dejan stock negativo y actualizan las existencias
CREATE OR REPLACE FUNCTION inventario.fn_validar_movimiento() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    e inventario.existencias%ROWTYPE;
    ok BOOLEAN := TRUE;
    v_lim INTEGER;
    v_prev INTEGER;
    v_nuevo INTEGER;
BEGIN
    SELECT * INTO e FROM inventario.existencias WHERE cod_producto = NEW.cod_producto AND cod_almacen = NEW.cod_almacen FOR UPDATE;
    IF NEW.cod_transferencia IS NOT NULL THEN
        SELECT t.estado = 'CONFIRMADA' AND t.cod_producto = NEW.cod_producto AND t.cantidad = NEW.cantidad
               AND ((NEW.tipo = 'SALIDA' AND NEW.cod_almacen = t.cod_almacen_origen) OR (NEW.tipo = 'ENTRADA' AND NEW.cod_almacen = t.cod_almacen_destino))
        INTO ok FROM inventario.transferencias t WHERE t.cod_transferencia = NEW.cod_transferencia;
    ELSIF NEW.cod_conteo IS NOT NULL THEN
        SELECT c.estado = 'CONFIRMADO' AND c.diferencia <> 0 AND abs(c.diferencia) = NEW.cantidad
               AND NEW.tipo = CASE WHEN c.diferencia > 0 THEN 'SOBRANTE' ELSE 'MERMA' END
        INTO ok FROM inventario.conteos_fisicos c WHERE c.cod_conteo = NEW.cod_conteo;
    ELSIF NEW.cod_despacho IS NOT NULL THEN
        SELECT coalesce(sum(dp.cantidad_solicitada), 0) INTO v_lim
        FROM inventario.despachos d JOIN ventas.pedidos p ON p.cod_pedido = d.cod_pedido
        JOIN ventas.detalle_pedido dp ON dp.cod_pedido = d.cod_pedido
        WHERE d.cod_despacho = NEW.cod_despacho AND dp.cod_producto = NEW.cod_producto AND p.cod_almacen = NEW.cod_almacen;
        SELECT coalesce(sum(cantidad), 0) INTO v_prev FROM inventario.movimientos_inventario
        WHERE cod_despacho = NEW.cod_despacho AND cod_producto = NEW.cod_producto;
        ok := v_lim > 0 AND v_prev + NEW.cantidad <= v_lim;
    ELSIF NEW.cod_recepcion_dev IS NOT NULL THEN
        SELECT EXISTS (SELECT 1 FROM inventario.recepciones_devolucion r
                       JOIN ventas.detalle_devolucion dd ON dd.cod_devolucion = r.cod_devolucion AND dd.num_linea = r.num_linea
                       JOIN ventas.detalle_pedido dp ON dp.cod_pedido = dd.cod_pedido AND dp.num_linea = dd.num_linea_pedido
                       WHERE r.cod_recepcion_dev = NEW.cod_recepcion_dev AND r.condicion = 'REINTEGRABLE'
                         AND r.cantidad_recibida = NEW.cantidad AND dp.cod_producto = NEW.cod_producto AND r.cod_almacen = NEW.cod_almacen)
        INTO ok;
    ELSIF NEW.cod_recepcion_compra IS NOT NULL THEN
        SELECT EXISTS (SELECT 1 FROM compras.detalle_recepcion_compra dr
                       JOIN compras.lineas_compra l ON l.cod_orden = dr.cod_orden AND l.num_linea = dr.num_linea_compra
                       JOIN compras.ordenes_compra o ON o.cod_orden = dr.cod_orden
                       WHERE dr.cod_recepcion = NEW.cod_recepcion_compra AND dr.num_linea = NEW.num_linea_recepcion
                         AND dr.cantidad_conforme = NEW.cantidad AND l.cod_producto = NEW.cod_producto AND o.cod_almacen = NEW.cod_almacen)
        INTO ok;
    END IF;
    IF NOT coalesce(ok, FALSE) THEN
        RAISE EXCEPTION 'El movimiento % no corresponde a su documento de origen: revise producto, almacén, cantidad y estado del documento', NEW.cod_movimiento;
    END IF;
    IF NEW.tipo = 'AJUSTE' THEN
        IF NEW.saldo_resultante IS NULL OR abs(NEW.saldo_resultante - e.stock_fisico) <> NEW.cantidad THEN
            RAISE EXCEPTION 'En un ajuste la cantidad debe ser la diferencia entre el saldo resultante y el stock actual (%)', e.stock_fisico;
        END IF;
        v_nuevo := NEW.saldo_resultante;
    ELSE
        v_nuevo := e.stock_fisico + CASE WHEN NEW.tipo IN ('ENTRADA', 'SOBRANTE') THEN NEW.cantidad ELSE -NEW.cantidad END;
    END IF;
    IF v_nuevo < 0 THEN
        RAISE EXCEPTION 'Stock insuficiente de % en %: hay % unidades y el movimiento retira %', NEW.cod_producto, NEW.cod_almacen, e.stock_fisico, NEW.cantidad;
    END IF;
    IF NEW.saldo_resultante IS NULL THEN
        NEW.saldo_resultante := v_nuevo;
    ELSIF NEW.saldo_resultante <> v_nuevo THEN
        RAISE EXCEPTION 'Saldo resultante incorrecto en %: el stock actual es % y el saldo debe ser %', NEW.cod_movimiento, e.stock_fisico, v_nuevo;
    END IF;
    IF NEW.cod_despacho IS NOT NULL THEN   -- el despacho consume las reservas vigentes del pedido
        UPDATE inventario.reservas r SET estado = 'CONSUMIDA'
        FROM inventario.despachos d
        WHERE d.cod_despacho = NEW.cod_despacho AND r.cod_pedido = d.cod_pedido AND r.cod_producto = NEW.cod_producto
          AND r.cod_almacen = NEW.cod_almacen AND r.estado = 'VIGENTE';
    END IF;
    PERFORM set_config('erp.mov_stock', '1', true);
    UPDATE inventario.existencias SET stock_fisico = v_nuevo WHERE cod_producto = NEW.cod_producto AND cod_almacen = NEW.cod_almacen;
    PERFORM set_config('erp.mov_stock', '0', true);
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_movimientos_inventario_origen
    BEFORE INSERT ON inventario.movimientos_inventario
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_validar_movimiento();
CREATE OR REPLACE FUNCTION inventario.fn_movimientos_inmutables() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    RAISE EXCEPTION 'El kárdex no se modifica ni se borra: registre un movimiento de corrección';
END;
$$;
CREATE OR REPLACE TRIGGER tg_movimientos_inventario_inmutables
    BEFORE UPDATE OR DELETE ON inventario.movimientos_inventario
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_movimientos_inmutables();
CREATE UNIQUE INDEX IF NOT EXISTS ux_movimientos_transferencia_tipo ON inventario.movimientos_inventario (cod_transferencia, tipo) WHERE cod_transferencia IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS ux_movimientos_despacho_producto ON inventario.movimientos_inventario (cod_despacho, cod_producto) WHERE cod_despacho IS NOT NULL;
-- R-I4. Despacho: solo de pedidos confirmados; genera las salidas de stock de cada línea y marca el pedido como DESPACHADO
CREATE OR REPLACE FUNCTION inventario.fn_despachos_validar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido AND cod_almacen IS NOT NULL
                   AND estado_pedido IN ('CONFIRMADO', 'EN_PREPARACION', 'EMBALADO')) THEN
        RAISE EXCEPTION 'El pedido % debe estar confirmado y tener almacén para despacharse', NEW.cod_pedido;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_despachos_validar
    BEFORE INSERT ON inventario.despachos
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_despachos_validar();
CREATE OR REPLACE FUNCTION inventario.fn_despachos_generar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    l RECORD;
BEGIN
    FOR l IN SELECT dp.cod_producto, sum(dp.cantidad_solicitada) AS cantidad, p.cod_almacen
             FROM ventas.detalle_pedido dp JOIN ventas.pedidos p ON p.cod_pedido = dp.cod_pedido
             WHERE dp.cod_pedido = NEW.cod_pedido GROUP BY dp.cod_producto, p.cod_almacen LOOP
        INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen, cod_despacho)
        VALUES ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'SALIDA', l.cantidad,
                'Despacho del pedido ' || NEW.cod_pedido, 'DESPACHO', l.cod_producto, l.cod_almacen, NEW.cod_despacho);
    END LOOP;
    UPDATE ventas.pedidos SET estado_pedido = 'DESPACHADO' WHERE cod_pedido = NEW.cod_pedido;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_despachos_generar
    AFTER INSERT ON inventario.despachos
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_despachos_generar();
-- R-I5. Transferencias: al confirmarse generan juntas la salida del origen y la entrada al destino; no se deshacen
CREATE OR REPLACE FUNCTION inventario.fn_transferencias_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND OLD.estado <> 'BORRADOR' AND
       (NEW.estado <> OLD.estado OR (NEW.cod_producto, NEW.cod_almacen_origen, NEW.cod_almacen_destino, NEW.cantidad)
                                    IS DISTINCT FROM (OLD.cod_producto, OLD.cod_almacen_origen, OLD.cod_almacen_destino, OLD.cantidad)) THEN
        RAISE EXCEPTION 'La transferencia % ya está % y no se modifica', NEW.cod_transferencia, OLD.estado;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_transferencias_reglas
    BEFORE INSERT OR UPDATE ON inventario.transferencias
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_transferencias_reglas();
CREATE OR REPLACE FUNCTION inventario.fn_transferencias_generar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.estado = 'CONFIRMADA' AND (TG_OP = 'INSERT' OR OLD.estado <> 'CONFIRMADA') THEN
        INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen, cod_transferencia)
        VALUES ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'SALIDA', NEW.cantidad,
                'Transferencia ' || NEW.cod_transferencia, 'TRANSFERENCIA', NEW.cod_producto, NEW.cod_almacen_origen, NEW.cod_transferencia),
               ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'ENTRADA', NEW.cantidad,
                'Transferencia ' || NEW.cod_transferencia, 'TRANSFERENCIA', NEW.cod_producto, NEW.cod_almacen_destino, NEW.cod_transferencia);
    END IF;
    IF TG_OP = 'INSERT' AND NEW.cod_sugerencia IS NOT NULL THEN
        UPDATE inventario.sugerencias_transferencia
        SET estado = CASE WHEN cantidad_sugerida = NEW.cantidad THEN 'ACEPTADA' ELSE 'MODIFICADA' END
        WHERE cod_sugerencia = NEW.cod_sugerencia;
    END IF;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_transferencias_generar
    AFTER INSERT OR UPDATE ON inventario.transferencias
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_transferencias_generar();
-- R-I6. Conteos: registran el stock del sistema al contarse; al confirmarse generan el ajuste (sobrante o merma)
CREATE OR REPLACE FUNCTION inventario.fn_conteos_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        SELECT stock_fisico INTO NEW.stock_registrado FROM inventario.existencias
        WHERE cod_producto = NEW.cod_producto AND cod_almacen = NEW.cod_almacen;
    ELSIF OLD.estado = 'CONFIRMADO' THEN
        RAISE EXCEPTION 'El conteo % ya está confirmado y no se modifica', NEW.cod_conteo;
    ELSIF (NEW.cod_producto, NEW.cod_almacen, NEW.stock_registrado) IS DISTINCT FROM (OLD.cod_producto, OLD.cod_almacen, OLD.stock_registrado) THEN
        RAISE EXCEPTION 'El producto, el almacén y el stock registrado del conteo % no se modifican', NEW.cod_conteo;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_conteos_reglas
    BEFORE INSERT OR UPDATE ON inventario.conteos_fisicos
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_conteos_reglas();
CREATE OR REPLACE FUNCTION inventario.fn_conteos_generar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.estado = 'CONFIRMADO' AND (TG_OP = 'INSERT' OR OLD.estado <> 'CONFIRMADO') AND NEW.diferencia <> 0 THEN
        INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen, cod_conteo)
        VALUES ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'),
                CASE WHEN NEW.diferencia > 0 THEN 'SOBRANTE' ELSE 'MERMA' END, abs(NEW.diferencia),
                'Ajuste por conteo ' || NEW.cod_conteo, 'CONTEO', NEW.cod_producto, NEW.cod_almacen, NEW.cod_conteo);
    END IF;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_conteos_generar
    AFTER INSERT OR UPDATE ON inventario.conteos_fisicos
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_conteos_generar();
-- R-I7. Recepción de devoluciones: sin superar lo solicitado; actualiza Ventas y, si es reintegrable, el stock
CREATE OR REPLACE FUNCTION inventario.fn_recepciones_devolucion_validar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_sol INTEGER;
    v_prev INTEGER;
BEGIN
    SELECT cantidad_solicitada INTO v_sol FROM ventas.detalle_devolucion WHERE cod_devolucion = NEW.cod_devolucion AND num_linea = NEW.num_linea;
    SELECT coalesce(sum(cantidad_recibida), 0) INTO v_prev FROM inventario.recepciones_devolucion
    WHERE cod_devolucion = NEW.cod_devolucion AND num_linea = NEW.num_linea AND cod_recepcion_dev <> NEW.cod_recepcion_dev;
    IF v_prev + NEW.cantidad_recibida > v_sol THEN
        RAISE EXCEPTION 'Lo recibido de la devolución %-% (%) supera lo solicitado (%)', NEW.cod_devolucion, NEW.num_linea, v_prev + NEW.cantidad_recibida, v_sol;
    END IF;
    IF TG_OP = 'UPDATE' THEN
        RAISE EXCEPTION 'Las recepciones de devolución no se modifican';
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_recepciones_devolucion_validar
    BEFORE INSERT OR UPDATE ON inventario.recepciones_devolucion
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_recepciones_devolucion_validar();
CREATE OR REPLACE FUNCTION inventario.fn_recepciones_devolucion_generar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_prod VARCHAR;
BEGIN
    UPDATE ventas.detalle_devolucion SET cantidad_recibida = cantidad_recibida
    WHERE cod_devolucion = NEW.cod_devolucion AND num_linea = NEW.num_linea;
    IF NEW.condicion = 'REINTEGRABLE' THEN
        SELECT dp.cod_producto INTO v_prod FROM ventas.detalle_devolucion dd
        JOIN ventas.detalle_pedido dp ON dp.cod_pedido = dd.cod_pedido AND dp.num_linea = dd.num_linea_pedido
        WHERE dd.cod_devolucion = NEW.cod_devolucion AND dd.num_linea = NEW.num_linea;
        INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen, cod_recepcion_dev)
        VALUES ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'ENTRADA', NEW.cantidad_recibida,
                'Devolución ' || NEW.cod_devolucion, 'DEVOLUCION', v_prod, NEW.cod_almacen, NEW.cod_recepcion_dev);
    END IF;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_recepciones_devolucion_generar
    AFTER INSERT ON inventario.recepciones_devolucion
    FOR EACH ROW EXECUTE FUNCTION inventario.fn_recepciones_devolucion_generar();
-- Permisos que el dueño del módulo concede a otros módulos para sus FK (lectura y referencia, sin modificación)
GRANT SELECT, REFERENCES ON inventario.almacenes TO rol_m1_ventas;
GRANT SELECT, REFERENCES ON inventario.almacenes TO rol_m3_compras;
GRANT SELECT, REFERENCES ON inventario.categorias TO rol_m1_ventas;
GRANT SELECT, REFERENCES ON inventario.existencias TO rol_m3_compras;
GRANT SELECT, REFERENCES ON inventario.productos TO rol_m1_ventas;
GRANT SELECT, REFERENCES ON inventario.productos TO rol_m3_compras;
GRANT SELECT, REFERENCES ON inventario.productos TO rol_m4_finanzas;
GRANT SELECT, REFERENCES ON inventario.productos TO rol_m5_crm;
-- Ventas consulta las recepciones de devolución y los despachos para derivar sus estados (solo lectura)
GRANT SELECT ON inventario.recepciones_devolucion, inventario.despachos TO rol_m1_ventas;
RESET ROLE;
Módulo 3 — Abastecimiento y Proveedores (Valentino): 03_m3_compras.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 03 · M3 ABASTECIMIENTO Y PROVEEDORES · responsable: Alejandro Valentino Rodriguez Gonzales (rol rol_m3_compras)
-- Ejecutar con el usuario rol_m3_compras. Desde el SQL Editor de Supabase, la línea SET ROLE cambia al rol del estudiante.
-- Crea las tablas del esquema compras con sus PK, UNIQUE, CHECK y las FK internas del módulo.
-- Las FK hacia otros módulos se agregan después con 06_fk_entre_modulos.sql.
SET ROLE rol_m3_compras;
CREATE TABLE IF NOT EXISTS compras.proveedores (
    ruc                          CHAR(11) NOT NULL,
    razon_social                 VARCHAR(150) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    nombre_contacto              VARCHAR(100) NOT NULL,
    correo                       VARCHAR(150) NOT NULL,
    telefono                     VARCHAR(20) NOT NULL,
    calle                        VARCHAR(150) NOT NULL,
    numero                       VARCHAR(20) NOT NULL,
    distrito                     VARCHAR(100) NOT NULL,
    ciudad                       VARCHAR(100) NOT NULL,
    cond_pago                    VARCHAR(255) NOT NULL,
    cond_entrega                 VARCHAR(255) NOT NULL,
    CONSTRAINT pk_proveedores PRIMARY KEY (ruc),
    CONSTRAINT ck_proveedores_ruc CHECK (ruc ~ '^[0-9]{11}$'),
    CONSTRAINT ck_proveedores_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
COMMENT ON TABLE compras.proveedores IS 'Empresas a las que se compra.';
CREATE TABLE IF NOT EXISTS compras.ofertas_proveedor (
    cod_oferta                   VARCHAR(20) NOT NULL,
    precio_unitario              NUMERIC(12,2) NOT NULL,
    cantidad_minima              INTEGER NOT NULL DEFAULT 0,
    plazo_entrega_dias           INTEGER NOT NULL,
    cond_pago                    VARCHAR(255) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    fecha_inicio                 DATE NOT NULL,
    fecha_fin                    DATE NOT NULL,
    ruc                          CHAR(11) NOT NULL,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_ofertas_proveedor PRIMARY KEY (cod_oferta),
    CONSTRAINT uq_ofertas_proveedor_cod_oferta_cod_producto UNIQUE (cod_oferta, cod_producto),
    CONSTRAINT ck_ofertas_proveedor_precio_unitario CHECK (precio_unitario > 0),
    CONSTRAINT ck_ofertas_proveedor_cantidad_minima CHECK (cantidad_minima >= 0),
    CONSTRAINT ck_ofertas_proveedor_plazo_entrega_dias CHECK (plazo_entrega_dias >= 0),
    CONSTRAINT ck_ofertas_proveedor_estado CHECK (estado IN ('ACTIVO', 'INACTIVO')),
    CONSTRAINT ck_ofertas_proveedor_regla1 CHECK (fecha_fin >= fecha_inicio),
    CONSTRAINT fk_ofertas_proveedor_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores (ruc)
);
COMMENT ON TABLE compras.ofertas_proveedor IS 'Condiciones con que un proveedor vende un producto.';
CREATE INDEX IF NOT EXISTS ix_ofertas_proveedor_ruc ON compras.ofertas_proveedor (ruc);
CREATE INDEX IF NOT EXISTS ix_ofertas_proveedor_cod_producto ON compras.ofertas_proveedor (cod_producto);
CREATE TABLE IF NOT EXISTS compras.umbrales_aprobacion (
    cod_umbral                   VARCHAR(20) NOT NULL,
    importe                      NUMERIC(12,2) NOT NULL,
    fecha_vigencia               DATE NOT NULL,
    CONSTRAINT pk_umbrales_aprobacion PRIMARY KEY (cod_umbral),
    CONSTRAINT ck_umbrales_aprobacion_importe CHECK (importe > 0)
);
COMMENT ON TABLE compras.umbrales_aprobacion IS 'Importe a partir del cual una orden requiere aprobación.';
CREATE TABLE IF NOT EXISTS compras.ordenes_compra (
    cod_orden                    VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    entrega_prevista             DATE NOT NULL,
    cond_pago                    VARCHAR(255) NOT NULL,
    importe_total                NUMERIC(12,2) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'BORRADOR',
    fecha_envio                  TIMESTAMP,
    referencia_envio             VARCHAR(100),
    fecha_cancelacion            TIMESTAMP,
    motivo_cancelacion           VARCHAR(255),
    ruc                          CHAR(11) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    cod_umbral                   VARCHAR(20),
    CONSTRAINT pk_ordenes_compra PRIMARY KEY (cod_orden),
    CONSTRAINT uq_ordenes_compra_cod_orden_ruc UNIQUE (cod_orden, ruc),
    CONSTRAINT ck_ordenes_compra_importe_total CHECK (importe_total >= 0),
    CONSTRAINT ck_ordenes_compra_estado CHECK (estado IN ('BORRADOR', 'PENDIENTE_APROBACION', 'RECHAZADA', 'LISTA_ENVIO', 'ENVIADA', 'PARCIALMENTE_RECIBIDA', 'RECIBIDA', 'CERRADA', 'CANCELADA')),
    CONSTRAINT ck_ordenes_compra_regla1 CHECK (estado NOT IN ('ENVIADA', 'PARCIALMENTE_RECIBIDA', 'RECIBIDA', 'CERRADA') OR fecha_envio IS NOT NULL),
    CONSTRAINT ck_ordenes_compra_regla2 CHECK (estado <> 'CANCELADA' OR (fecha_cancelacion IS NOT NULL AND motivo_cancelacion IS NOT NULL)),
    CONSTRAINT fk_ordenes_compra_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores (ruc),
    CONSTRAINT fk_ordenes_compra_umbrales_aprobacion_cod_umbral FOREIGN KEY (cod_umbral) REFERENCES compras.umbrales_aprobacion (cod_umbral)
);
COMMENT ON TABLE compras.ordenes_compra IS 'Pedido formal a un proveedor para un almacén.';
CREATE INDEX IF NOT EXISTS ix_ordenes_compra_ruc ON compras.ordenes_compra (ruc);
CREATE INDEX IF NOT EXISTS ix_ordenes_compra_cod_almacen ON compras.ordenes_compra (cod_almacen);
CREATE INDEX IF NOT EXISTS ix_ordenes_compra_cod_umbral ON compras.ordenes_compra (cod_umbral);
CREATE INDEX IF NOT EXISTS ix_ordenes_compra_estado_fecha ON compras.ordenes_compra (estado, fecha);
CREATE TABLE IF NOT EXISTS compras.lineas_compra (
    cod_orden                    VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad                     INTEGER NOT NULL,
    precio_unitario              NUMERIC(12,2) NOT NULL,
    cantidad_recibida_conforme   INTEGER NOT NULL DEFAULT 0,
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_oferta                   VARCHAR(20),
    CONSTRAINT pk_lineas_compra PRIMARY KEY (cod_orden, num_linea),
    CONSTRAINT ck_lineas_compra_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_lineas_compra_precio_unitario CHECK (precio_unitario > 0),
    CONSTRAINT ck_lineas_compra_regla1 CHECK (cantidad_recibida_conforme BETWEEN 0 AND cantidad),
    CONSTRAINT fk_lineas_compra_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra (cod_orden),
    CONSTRAINT fk_lineas_compra_ofertas_proveedor_cod_oferta_cod_producto FOREIGN KEY (cod_oferta, cod_producto) REFERENCES compras.ofertas_proveedor (cod_oferta, cod_producto)
);
COMMENT ON TABLE compras.lineas_compra IS 'Productos de una orden de compra.';
COMMENT ON COLUMN compras.lineas_compra.cantidad_recibida_conforme IS 'Derivado: suma de cantidades conformes recibidas.';
CREATE INDEX IF NOT EXISTS ix_lineas_compra_cod_producto ON compras.lineas_compra (cod_producto);
CREATE INDEX IF NOT EXISTS ix_lineas_compra_cod_oferta_cod_producto ON compras.lineas_compra (cod_oferta, cod_producto);
CREATE TABLE IF NOT EXISTS compras.solicitudes_reposicion (
    cod_solicitud                VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    motivo                       VARCHAR(255) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    motivo_descarte              VARCHAR(255),
    cantidad_solicitada          INTEGER NOT NULL,
    cantidad_comprometida        INTEGER NOT NULL DEFAULT 0,
    cantidad_recibida            INTEGER NOT NULL DEFAULT 0,
    cantidad_pendiente           INTEGER GENERATED ALWAYS AS (cantidad_solicitada - cantidad_recibida) STORED,
    cod_producto                 VARCHAR(20) NOT NULL,
    cod_almacen                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_solicitudes_reposicion PRIMARY KEY (cod_solicitud),
    CONSTRAINT ck_solicitudes_reposicion_estado CHECK (estado IN ('PENDIENTE', 'PARCIALMENTE_EN_COMPRA', 'EN_COMPRA', 'PARCIALMENTE_ATENDIDA', 'ATENDIDA', 'DESCARTADA')),
    CONSTRAINT ck_solicitudes_reposicion_cantidad_solicitada CHECK (cantidad_solicitada > 0),
    CONSTRAINT ck_solicitudes_reposicion_regla1 CHECK (cantidad_comprometida BETWEEN 0 AND cantidad_solicitada),
    CONSTRAINT ck_solicitudes_reposicion_regla2 CHECK (cantidad_recibida BETWEEN 0 AND cantidad_solicitada)
);
COMMENT ON TABLE compras.solicitudes_reposicion IS 'Necesidad de reabastecer una existencia.';
COMMENT ON COLUMN compras.solicitudes_reposicion.cantidad_comprometida IS 'Derivado: suma de asignaciones.';
COMMENT ON COLUMN compras.solicitudes_reposicion.cantidad_recibida IS 'Derivado.';
CREATE INDEX IF NOT EXISTS ix_solicitudes_reposicion_cod_producto_cod_almacen ON compras.solicitudes_reposicion (cod_producto, cod_almacen);
CREATE TABLE IF NOT EXISTS compras.asignaciones_reposicion (
    cod_orden                    VARCHAR(20) NOT NULL,
    num_linea_compra             INTEGER NOT NULL,
    cod_solicitud                VARCHAR(20) NOT NULL,
    cantidad_comprometida        INTEGER NOT NULL,
    CONSTRAINT pk_asignaciones_reposicion PRIMARY KEY (cod_orden, num_linea_compra, cod_solicitud),
    CONSTRAINT ck_asignaciones_reposicion_cantidad_comprometida CHECK (cantidad_comprometida > 0),
    CONSTRAINT fk_asignaciones_reposicion_lineas_compra_cod_orden_num_linea_co FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra (cod_orden, num_linea),
    CONSTRAINT fk_asignaciones_reposicion_solicitudes_reposicion_cod_solicitud FOREIGN KEY (cod_solicitud) REFERENCES compras.solicitudes_reposicion (cod_solicitud)
);
COMMENT ON TABLE compras.asignaciones_reposicion IS 'Relación N:M ASIGNA con la cantidad comprometida.';
CREATE INDEX IF NOT EXISTS ix_asignaciones_reposicion_cod_solicitud ON compras.asignaciones_reposicion (cod_solicitud);
CREATE TABLE IF NOT EXISTS compras.decisiones_aprobacion (
    cod_decision                 VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resultado                    VARCHAR(30) NOT NULL,
    motivo                       VARCHAR(255),
    cod_orden                    VARCHAR(20) NOT NULL,
    cod_usuario                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_decisiones_aprobacion PRIMARY KEY (cod_decision),
    CONSTRAINT ck_decisiones_aprobacion_resultado CHECK (resultado IN ('APROBADA', 'RECHAZADA')),
    CONSTRAINT ck_decisiones_aprobacion_regla1 CHECK (resultado <> 'RECHAZADA' OR motivo IS NOT NULL),
    CONSTRAINT fk_decisiones_aprobacion_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra (cod_orden)
);
COMMENT ON TABLE compras.decisiones_aprobacion IS 'Aprobaciones o rechazos de órdenes.';
CREATE INDEX IF NOT EXISTS ix_decisiones_aprobacion_cod_orden ON compras.decisiones_aprobacion (cod_orden);
CREATE INDEX IF NOT EXISTS ix_decisiones_aprobacion_cod_usuario ON compras.decisiones_aprobacion (cod_usuario);
CREATE TABLE IF NOT EXISTS compras.recepciones_compra (
    cod_recepcion                VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cod_orden                    VARCHAR(20) NOT NULL,
    CONSTRAINT pk_recepciones_compra PRIMARY KEY (cod_recepcion),
    CONSTRAINT uq_recepciones_compra_cod_recepcion_cod_orden UNIQUE (cod_recepcion, cod_orden),
    CONSTRAINT fk_recepciones_compra_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra (cod_orden)
);
COMMENT ON TABLE compras.recepciones_compra IS 'Llegada total o parcial de mercadería.';
CREATE INDEX IF NOT EXISTS ix_recepciones_compra_cod_orden ON compras.recepciones_compra (cod_orden);
CREATE TABLE IF NOT EXISTS compras.detalle_recepcion_compra (
    cod_recepcion                VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad_recibida            INTEGER NOT NULL,
    cantidad_conforme            INTEGER NOT NULL,
    cantidad_defectuosa          INTEGER NOT NULL,
    cod_orden                    VARCHAR(20) NOT NULL,
    num_linea_compra             INTEGER NOT NULL,
    CONSTRAINT pk_detalle_recepcion_compra PRIMARY KEY (cod_recepcion, num_linea),
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_recibida CHECK (cantidad_recibida > 0),
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_conforme CHECK (cantidad_conforme >= 0),
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_defectuosa CHECK (cantidad_defectuosa >= 0),
    CONSTRAINT ck_detalle_recepcion_compra_regla1 CHECK (cantidad_recibida = cantidad_conforme + cantidad_defectuosa),
    CONSTRAINT fk_detalle_recepcion_compra_recepciones_compra_cod_recepcion_co FOREIGN KEY (cod_recepcion, cod_orden) REFERENCES compras.recepciones_compra (cod_recepcion, cod_orden),
    CONSTRAINT fk_detalle_recepcion_compra_lineas_compra_cod_orden_num_linea_c FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra (cod_orden, num_linea)
);
COMMENT ON TABLE compras.detalle_recepcion_compra IS 'Cantidades recibidas por línea.';
CREATE INDEX IF NOT EXISTS ix_detalle_recepcion_compra_cod_recepcion_cod_orden ON compras.detalle_recepcion_compra (cod_recepcion, cod_orden);
CREATE INDEX IF NOT EXISTS ix_detalle_recepcion_compra_cod_orden_num_linea_compra ON compras.detalle_recepcion_compra (cod_orden, num_linea_compra);
CREATE TABLE IF NOT EXISTS compras.incidencias_recepcion (
    cod_incidencia               VARCHAR(20) NOT NULL,
    descripcion                  TEXT NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cod_recepcion                VARCHAR(20) NOT NULL,
    num_linea_recepcion          INTEGER NOT NULL,
    CONSTRAINT pk_incidencias_recepcion PRIMARY KEY (cod_incidencia),
    CONSTRAINT uq_incidencias_recepcion_cod_recepcion_num_linea_recepcion UNIQUE (cod_recepcion, num_linea_recepcion),
    CONSTRAINT fk_incidencias_recepcion_detalle_recepcion_compra_cod_recepcion FOREIGN KEY (cod_recepcion, num_linea_recepcion) REFERENCES compras.detalle_recepcion_compra (cod_recepcion, num_linea)
);
COMMENT ON TABLE compras.incidencias_recepcion IS 'Mercadería defectuosa reportada (sin stock).';
-- ===== Reglas de negocio del módulo (triggers) =====
-- R-C1. Orden: importe derivado de sus líneas, estado de recepción derivado y aprobación obligatoria sobre el umbral
CREATE OR REPLACE FUNCTION compras.fn_ordenes_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_ped INTEGER;
    v_rec INTEGER;
BEGIN
    SELECT coalesce(sum(cantidad * precio_unitario), 0) INTO NEW.importe_total FROM compras.lineas_compra WHERE cod_orden = NEW.cod_orden;
    IF TG_OP = 'UPDATE' AND OLD.estado <> 'BORRADOR' AND (NEW.ruc, NEW.cod_almacen) IS DISTINCT FROM (OLD.ruc, OLD.cod_almacen) THEN
        RAISE EXCEPTION 'El proveedor y el almacén de la orden % no cambian después del borrador', NEW.cod_orden;
    END IF;
    IF NEW.estado <> 'BORRADOR' AND NEW.cod_umbral IS NULL THEN
        SELECT cod_umbral INTO NEW.cod_umbral FROM compras.umbrales_aprobacion
        WHERE fecha_vigencia <= NEW.fecha::date ORDER BY fecha_vigencia DESC LIMIT 1;
    END IF;
    IF NEW.estado IN ('LISTA_ENVIO', 'ENVIADA', 'PARCIALMENTE_RECIBIDA', 'RECIBIDA', 'CERRADA')
       AND EXISTS (SELECT 1 FROM compras.umbrales_aprobacion u WHERE u.cod_umbral = NEW.cod_umbral AND NEW.importe_total >= u.importe)
       AND NOT EXISTS (SELECT 1 FROM compras.decisiones_aprobacion d WHERE d.cod_orden = NEW.cod_orden AND d.resultado = 'APROBADA') THEN
        RAISE EXCEPTION 'La orden % supera el umbral de aprobación y no tiene una decisión APROBADA', NEW.cod_orden;
    END IF;
    SELECT coalesce(sum(cantidad), 0), coalesce(sum(cantidad_recibida_conforme), 0) INTO v_ped, v_rec
    FROM compras.lineas_compra WHERE cod_orden = NEW.cod_orden;
    IF v_rec > 0 AND NEW.estado NOT IN ('CERRADA', 'CANCELADA') THEN
        NEW.estado := CASE WHEN v_rec >= v_ped THEN 'RECIBIDA' ELSE 'PARCIALMENTE_RECIBIDA' END;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_ordenes_compra_reglas
    BEFORE INSERT OR UPDATE ON compras.ordenes_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_ordenes_reglas();
CREATE OR REPLACE FUNCTION compras.fn_decisiones_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        RAISE EXCEPTION 'Las decisiones de aprobación no se modifican';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM compras.ordenes_compra WHERE cod_orden = NEW.cod_orden AND estado = 'PENDIENTE_APROBACION') THEN
        RAISE EXCEPTION 'La orden % no está pendiente de aprobación', NEW.cod_orden;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_decisiones_aprobacion_reglas
    BEFORE INSERT OR UPDATE ON compras.decisiones_aprobacion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_decisiones_reglas();
CREATE OR REPLACE FUNCTION compras.fn_decisiones_aplicar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE compras.ordenes_compra SET estado = CASE WHEN NEW.resultado = 'APROBADA' THEN 'LISTA_ENVIO' ELSE 'RECHAZADA' END
    WHERE cod_orden = NEW.cod_orden;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_decisiones_aprobacion_aplicar
    AFTER INSERT ON compras.decisiones_aprobacion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_decisiones_aplicar();
-- R-C2. Líneas: solo se editan mientras la orden está en borrador; lo recibido conforme se deriva de las recepciones
CREATE OR REPLACE FUNCTION compras.fn_lineas_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF EXISTS (SELECT 1 FROM compras.ordenes_compra WHERE cod_orden = OLD.cod_orden AND estado <> 'BORRADOR') THEN
            RAISE EXCEPTION 'Las líneas de la orden % solo se modifican en borrador', OLD.cod_orden;
        END IF;
        RETURN OLD;
    END IF;
    IF (TG_OP = 'INSERT' OR (NEW.cantidad, NEW.precio_unitario, NEW.cod_producto, NEW.cod_oferta, NEW.cod_orden)
                              IS DISTINCT FROM (OLD.cantidad, OLD.precio_unitario, OLD.cod_producto, OLD.cod_oferta, OLD.cod_orden))
       AND EXISTS (SELECT 1 FROM compras.ordenes_compra WHERE cod_orden = NEW.cod_orden AND estado <> 'BORRADOR') THEN
        RAISE EXCEPTION 'Las líneas de la orden % solo se modifican en borrador', NEW.cod_orden;
    END IF;
    SELECT coalesce(sum(cantidad_conforme), 0) INTO NEW.cantidad_recibida_conforme
    FROM compras.detalle_recepcion_compra WHERE cod_orden = NEW.cod_orden AND num_linea_compra = NEW.num_linea;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_lineas_compra_reglas
    BEFORE INSERT OR UPDATE OR DELETE ON compras.lineas_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_lineas_reglas();
CREATE OR REPLACE FUNCTION compras.fn_lineas_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE compras.ordenes_compra SET estado = estado
    WHERE cod_orden = CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_orden ELSE NEW.cod_orden END;
    UPDATE compras.solicitudes_reposicion s SET estado = s.estado
    FROM compras.asignaciones_reposicion a
    WHERE a.cod_solicitud = s.cod_solicitud
      AND a.cod_orden = CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_orden ELSE NEW.cod_orden END
      AND a.num_linea_compra = CASE WHEN TG_OP = 'DELETE' THEN OLD.num_linea ELSE NEW.num_linea END;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_lineas_compra_propagar
    AFTER INSERT OR UPDATE OR DELETE ON compras.lineas_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_lineas_propagar();
-- R-C3. Oferta de la línea: del proveedor de la orden (el producto lo garantiza la FK compuesta)
CREATE OR REPLACE FUNCTION compras.fn_validar_oferta_linea() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.cod_oferta IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM compras.ofertas_proveedor o
        JOIN compras.ordenes_compra oc ON oc.cod_orden = NEW.cod_orden
        WHERE o.cod_oferta = NEW.cod_oferta AND o.ruc = oc.ruc) THEN
        RAISE EXCEPTION 'La oferta % no pertenece al proveedor de la orden %', NEW.cod_oferta, NEW.cod_orden;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_lineas_compra_oferta
    BEFORE INSERT OR UPDATE OF cod_oferta, cod_orden, cod_producto ON compras.lineas_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_validar_oferta_linea();
CREATE OR REPLACE FUNCTION compras.fn_ofertas_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF (NEW.ruc, NEW.cod_producto) IS DISTINCT FROM (OLD.ruc, OLD.cod_producto)
       AND EXISTS (SELECT 1 FROM compras.lineas_compra WHERE cod_oferta = OLD.cod_oferta) THEN
        RAISE EXCEPTION 'La oferta % ya se usa en órdenes: su proveedor y producto no cambian', OLD.cod_oferta;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_ofertas_proveedor_reglas
    BEFORE UPDATE ON compras.ofertas_proveedor
    FOR EACH ROW EXECUTE FUNCTION compras.fn_ofertas_reglas();
-- R-C4. Asignaciones: mismo producto y almacén que la solicitud, sin superar la línea; actualizan la solicitud
CREATE OR REPLACE FUNCTION compras.fn_validar_asignacion() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_libre INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM compras.lineas_compra l
        JOIN compras.ordenes_compra o ON o.cod_orden = l.cod_orden
        JOIN compras.solicitudes_reposicion s ON s.cod_solicitud = NEW.cod_solicitud
        WHERE l.cod_orden = NEW.cod_orden AND l.num_linea = NEW.num_linea_compra
          AND l.cod_producto = s.cod_producto AND o.cod_almacen = s.cod_almacen) THEN
        RAISE EXCEPTION 'La solicitud % no corresponde al producto o al almacén de la línea %-%', NEW.cod_solicitud, NEW.cod_orden, NEW.num_linea_compra;
    END IF;
    SELECT l.cantidad - coalesce((SELECT sum(a.cantidad_comprometida) FROM compras.asignaciones_reposicion a
                                  WHERE a.cod_orden = NEW.cod_orden AND a.num_linea_compra = NEW.num_linea_compra
                                    AND a.cod_solicitud <> NEW.cod_solicitud), 0)
    INTO v_libre FROM compras.lineas_compra l WHERE l.cod_orden = NEW.cod_orden AND l.num_linea = NEW.num_linea_compra;
    IF NEW.cantidad_comprometida > v_libre THEN
        RAISE EXCEPTION 'La línea %-% solo tiene % unidades sin asignar', NEW.cod_orden, NEW.num_linea_compra, v_libre;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_asignaciones_reposicion_coherencia
    BEFORE INSERT OR UPDATE ON compras.asignaciones_reposicion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_validar_asignacion();
CREATE OR REPLACE FUNCTION compras.fn_asignaciones_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE compras.solicitudes_reposicion SET estado = estado
    WHERE cod_solicitud IN (CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_solicitud ELSE OLD.cod_solicitud END,
                            CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_solicitud ELSE NEW.cod_solicitud END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_asignaciones_reposicion_propagar
    AFTER INSERT OR UPDATE OR DELETE ON compras.asignaciones_reposicion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_asignaciones_propagar();
-- R-C5. Solicitud: cantidades comprometida y recibida derivadas de asignaciones y recepciones; estado derivado
CREATE OR REPLACE FUNCTION compras.fn_solicitudes_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND (NEW.cod_producto, NEW.cod_almacen) IS DISTINCT FROM (OLD.cod_producto, OLD.cod_almacen)
       AND EXISTS (SELECT 1 FROM compras.asignaciones_reposicion WHERE cod_solicitud = OLD.cod_solicitud) THEN
        RAISE EXCEPTION 'La solicitud % ya está asignada: su producto y almacén no cambian', OLD.cod_solicitud;
    END IF;
    SELECT coalesce(sum(cantidad_comprometida), 0) INTO NEW.cantidad_comprometida
    FROM compras.asignaciones_reposicion WHERE cod_solicitud = NEW.cod_solicitud;
    -- lo recibido conforme de cada línea se reparte entre sus solicitudes en orden de código
    SELECT coalesce(sum(LEAST(a.cantidad_comprometida, GREATEST(0, l.cantidad_recibida_conforme - coalesce((
               SELECT sum(a2.cantidad_comprometida) FROM compras.asignaciones_reposicion a2
               WHERE a2.cod_orden = a.cod_orden AND a2.num_linea_compra = a.num_linea_compra AND a2.cod_solicitud < a.cod_solicitud), 0)))), 0)
    INTO NEW.cantidad_recibida
    FROM compras.asignaciones_reposicion a JOIN compras.lineas_compra l ON l.cod_orden = a.cod_orden AND l.num_linea = a.num_linea_compra
    WHERE a.cod_solicitud = NEW.cod_solicitud;
    IF NEW.estado = 'DESCARTADA' THEN
        IF NEW.motivo_descarte IS NULL OR NEW.cantidad_comprometida > 0 THEN
            RAISE EXCEPTION 'Solo se descarta una solicitud sin asignaciones y con motivo (%)', NEW.cod_solicitud;
        END IF;
    ELSE
        NEW.estado := CASE WHEN NEW.cantidad_recibida >= NEW.cantidad_solicitada THEN 'ATENDIDA'
                           WHEN NEW.cantidad_recibida > 0 THEN 'PARCIALMENTE_ATENDIDA'
                           WHEN NEW.cantidad_comprometida >= NEW.cantidad_solicitada THEN 'EN_COMPRA'
                           WHEN NEW.cantidad_comprometida > 0 THEN 'PARCIALMENTE_EN_COMPRA'
                           ELSE 'PENDIENTE' END;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_solicitudes_reposicion_reglas
    BEFORE INSERT OR UPDATE ON compras.solicitudes_reposicion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_solicitudes_reglas();
-- R-C6. Recepciones: solo de órdenes enviadas, una vez registradas no se modifican; actualizan líneas, orden y solicitudes
CREATE OR REPLACE FUNCTION compras.fn_detalle_recepcion_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION 'El detalle de una recepción no se modifica ni se borra';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM compras.recepciones_compra r JOIN compras.ordenes_compra o ON o.cod_orden = r.cod_orden
                   WHERE r.cod_recepcion = NEW.cod_recepcion AND o.estado IN ('ENVIADA', 'PARCIALMENTE_RECIBIDA')) THEN
        RAISE EXCEPTION 'La recepción % corresponde a una orden que no está enviada', NEW.cod_recepcion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_recepcion_compra_reglas
    BEFORE INSERT OR UPDATE OR DELETE ON compras.detalle_recepcion_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_detalle_recepcion_reglas();
CREATE OR REPLACE FUNCTION compras.fn_detalle_recepcion_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE compras.lineas_compra SET cantidad_recibida_conforme = cantidad_recibida_conforme
    WHERE cod_orden = NEW.cod_orden AND num_linea = NEW.num_linea_compra;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_recepcion_compra_propagar
    AFTER INSERT ON compras.detalle_recepcion_compra
    FOR EACH ROW EXECUTE FUNCTION compras.fn_detalle_recepcion_propagar();
CREATE OR REPLACE FUNCTION compras.fn_incidencias_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM compras.detalle_recepcion_compra
                   WHERE cod_recepcion = NEW.cod_recepcion AND num_linea = NEW.num_linea_recepcion AND cantidad_defectuosa > 0) THEN
        RAISE EXCEPTION 'Solo se reporta una incidencia en una línea recibida con unidades defectuosas';
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_incidencias_recepcion_reglas
    BEFORE INSERT OR UPDATE ON compras.incidencias_recepcion
    FOR EACH ROW EXECUTE FUNCTION compras.fn_incidencias_reglas();
-- Permisos que el dueño del módulo concede a otros módulos para sus FK (lectura y referencia, sin modificación)
GRANT SELECT, REFERENCES ON compras.detalle_recepcion_compra TO rol_m2_inventario;
GRANT SELECT, REFERENCES ON compras.lineas_compra TO rol_m4_finanzas;
GRANT SELECT, REFERENCES ON compras.ordenes_compra TO rol_m4_finanzas;
GRANT SELECT, REFERENCES ON compras.proveedores TO rol_m4_finanzas;
-- Inventario valida sus movimientos de compra contra la línea y la orden (solo lectura)
GRANT SELECT ON compras.lineas_compra, compras.ordenes_compra TO rol_m2_inventario;
RESET ROLE;
Módulo 4 — Finanzas y Pagos (Piero): 04_m4_finanzas.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 04 · M4 FINANZAS Y PAGOS · responsable: Piero Alcántara Rodriguez (rol rol_m4_finanzas)
-- Ejecutar con el usuario rol_m4_finanzas. Desde el SQL Editor de Supabase, la línea SET ROLE cambia al rol del estudiante.
-- Crea las tablas del esquema finanzas con sus PK, UNIQUE, CHECK y las FK internas del módulo.
-- Las FK hacia otros módulos se agregan después con 06_fk_entre_modulos.sql.
SET ROLE rol_m4_finanzas;
CREATE TABLE IF NOT EXISTS finanzas.cuentas_bancarias (
    cod_cuenta_bancaria          VARCHAR(20) NOT NULL,
    banco                        VARCHAR(100) NOT NULL,
    numero                       VARCHAR(34) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    nombre_identificador         VARCHAR(100) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVA',
    CONSTRAINT pk_cuentas_bancarias PRIMARY KEY (cod_cuenta_bancaria),
    CONSTRAINT uq_cuentas_bancarias_banco_numero UNIQUE (banco, numero),
    CONSTRAINT ck_cuentas_bancarias_estado CHECK (estado IN ('ACTIVA', 'INACTIVA'))
);
COMMENT ON TABLE finanzas.cuentas_bancarias IS 'Cuentas bancarias de la empresa.';
CREATE TABLE IF NOT EXISTS finanzas.operaciones_financieras (
    cod_operacion                VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    importe                      NUMERIC(12,2) NOT NULL,
    sentido                      VARCHAR(30) NOT NULL,
    metodo                       VARCHAR(50) NOT NULL,
    referencia                   VARCHAR(100),
    tipo_operacion               VARCHAR(30) NOT NULL,
    cod_cuenta_bancaria          VARCHAR(20),
    CONSTRAINT pk_operaciones_financieras PRIMARY KEY (cod_operacion),
    CONSTRAINT ck_operaciones_financieras_importe CHECK (importe >= 0),
    CONSTRAINT ck_operaciones_financieras_sentido CHECK (sentido IN ('INGRESO', 'EGRESO')),
    CONSTRAINT ck_operaciones_financieras_tipo_operacion CHECK (tipo_operacion IN ('TRANSACCION_PAGO', 'ABONO_REEMBOLSO', 'PAGO_PROVEEDOR', 'OTRO')),
    CONSTRAINT fk_operaciones_financieras_cuentas_bancarias_cod_cuenta_bancari FOREIGN KEY (cod_cuenta_bancaria) REFERENCES finanzas.cuentas_bancarias (cod_cuenta_bancaria)
);
COMMENT ON TABLE finanzas.operaciones_financieras IS 'Superentidad de todo dinero que entra o sale.';
COMMENT ON COLUMN finanzas.operaciones_financieras.tipo_operacion IS 'Discriminador de la jerarquía (t,e).';
CREATE INDEX IF NOT EXISTS ix_operaciones_financieras_cod_cuenta_bancaria ON finanzas.operaciones_financieras (cod_cuenta_bancaria);
CREATE TABLE IF NOT EXISTS finanzas.transacciones_pago (
    cod_operacion                VARCHAR(20) NOT NULL,
    canal                        VARCHAR(50) NOT NULL,
    id_externo                   VARCHAR(100),
    estado                       VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    cod_pedido                   VARCHAR(20) NOT NULL,
    CONSTRAINT pk_transacciones_pago PRIMARY KEY (cod_operacion),
    CONSTRAINT ck_transacciones_pago_estado CHECK (estado IN ('PENDIENTE', 'PAGADO', 'RECHAZADO')),
    CONSTRAINT fk_transacciones_pago_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion)
);
COMMENT ON TABLE finanzas.transacciones_pago IS 'Subentidad: cobro de un pedido.';
CREATE INDEX IF NOT EXISTS ix_transacciones_pago_cod_pedido ON finanzas.transacciones_pago (cod_pedido);
CREATE TABLE IF NOT EXISTS finanzas.reembolsos (
    cod_reembolso                VARCHAR(20) NOT NULL,
    origen                       VARCHAR(30) NOT NULL,
    importe_original             NUMERIC(12,2) NOT NULL,
    importe_reembolsado          NUMERIC(12,2) NOT NULL DEFAULT 0,
    saldo_pendiente              NUMERIC(12,2) GENERATED ALWAYS AS (importe_original - importe_reembolsado) STORED,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    cod_pedido                   VARCHAR(20) NOT NULL,
    cod_devolucion               VARCHAR(20),
    CONSTRAINT pk_reembolsos PRIMARY KEY (cod_reembolso),
    CONSTRAINT uq_reembolsos_cod_devolucion UNIQUE (cod_devolucion),
    CONSTRAINT ck_reembolsos_origen CHECK (origen IN ('CANCELACION', 'DEVOLUCION', 'OTRO')),
    CONSTRAINT ck_reembolsos_importe_original CHECK (importe_original > 0),
    CONSTRAINT ck_reembolsos_estado CHECK (estado IN ('PENDIENTE', 'PARCIALMENTE_REEMBOLSADO', 'REEMBOLSADO')),
    CONSTRAINT ck_reembolsos_regla1 CHECK (importe_reembolsado BETWEEN 0 AND importe_original),
    CONSTRAINT ck_reembolsos_regla2 CHECK ((origen = 'DEVOLUCION') = (cod_devolucion IS NOT NULL))
);
COMMENT ON TABLE finanzas.reembolsos IS 'Deuda de dinero con el cliente.';
COMMENT ON COLUMN finanzas.reembolsos.importe_reembolsado IS 'Derivado.';
CREATE INDEX IF NOT EXISTS ix_reembolsos_cod_pedido ON finanzas.reembolsos (cod_pedido);
CREATE INDEX IF NOT EXISTS ix_reembolsos_cod_devolucion_cod_pedido ON finanzas.reembolsos (cod_devolucion, cod_pedido);
CREATE TABLE IF NOT EXISTS finanzas.abonos_reembolso (
    cod_operacion                VARCHAR(20) NOT NULL,
    cod_reembolso                VARCHAR(20) NOT NULL,
    CONSTRAINT pk_abonos_reembolso PRIMARY KEY (cod_operacion),
    CONSTRAINT fk_abonos_reembolso_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion),
    CONSTRAINT fk_abonos_reembolso_reembolsos_cod_reembolso FOREIGN KEY (cod_reembolso) REFERENCES finanzas.reembolsos (cod_reembolso)
);
COMMENT ON TABLE finanzas.abonos_reembolso IS 'Subentidad: devolución de dinero ejecutada.';
CREATE INDEX IF NOT EXISTS ix_abonos_reembolso_cod_reembolso ON finanzas.abonos_reembolso (cod_reembolso);
CREATE TABLE IF NOT EXISTS finanzas.facturas_proveedor (
    cod_factura_proveedor        VARCHAR(20) NOT NULL,
    archivo                      VARCHAR(255),
    numero                       VARCHAR(30) NOT NULL,
    fecha_emision                DATE NOT NULL,
    fecha_vencimiento            DATE NOT NULL,
    subtotal                     NUMERIC(12,2) NOT NULL,
    impuestos                    NUMERIC(12,2) NOT NULL DEFAULT 0,
    total                        NUMERIC(12,2) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'REGISTRADA',
    diferencias                  TEXT,
    motivo_rechazo               VARCHAR(255),
    ruc                          CHAR(11) NOT NULL,
    cod_orden                    VARCHAR(20) NOT NULL,
    CONSTRAINT pk_facturas_proveedor PRIMARY KEY (cod_factura_proveedor),
    CONSTRAINT uq_facturas_proveedor_ruc_numero UNIQUE (ruc, numero),
    CONSTRAINT uq_facturas_proveedor_cod_factura_proveedor_cod_orden UNIQUE (cod_factura_proveedor, cod_orden),
    CONSTRAINT ck_facturas_proveedor_subtotal CHECK (subtotal >= 0),
    CONSTRAINT ck_facturas_proveedor_total CHECK (total >= 0),
    CONSTRAINT ck_facturas_proveedor_estado CHECK (estado IN ('REGISTRADA', 'OBSERVADA', 'VALIDADA', 'RECHAZADA')),
    CONSTRAINT ck_facturas_proveedor_regla1 CHECK (fecha_vencimiento >= fecha_emision),
    CONSTRAINT ck_facturas_proveedor_regla2 CHECK (total = subtotal + impuestos)
);
COMMENT ON TABLE finanzas.facturas_proveedor IS 'Facturas recibidas de proveedores.';
CREATE INDEX IF NOT EXISTS ix_facturas_proveedor_ruc ON finanzas.facturas_proveedor (ruc);
CREATE INDEX IF NOT EXISTS ix_facturas_proveedor_cod_orden_ruc ON finanzas.facturas_proveedor (cod_orden, ruc);
CREATE TABLE IF NOT EXISTS finanzas.detalle_factura (
    cod_factura_proveedor        VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad                     NUMERIC(10,2) NOT NULL,
    precio                       NUMERIC(12,2) NOT NULL,
    cod_orden                    VARCHAR(20) NOT NULL,
    num_linea_compra             INTEGER NOT NULL,
    CONSTRAINT pk_detalle_factura PRIMARY KEY (cod_factura_proveedor, num_linea),
    CONSTRAINT ck_detalle_factura_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalle_factura_precio CHECK (precio >= 0),
    CONSTRAINT fk_detalle_factura_facturas_proveedor_cod_factura_proveedor_cod FOREIGN KEY (cod_factura_proveedor, cod_orden) REFERENCES finanzas.facturas_proveedor (cod_factura_proveedor, cod_orden)
);
COMMENT ON TABLE finanzas.detalle_factura IS 'Líneas facturadas por el proveedor.';
CREATE INDEX IF NOT EXISTS ix_detalle_factura_cod_factura_proveedor_cod_orden ON finanzas.detalle_factura (cod_factura_proveedor, cod_orden);
CREATE INDEX IF NOT EXISTS ix_detalle_factura_cod_orden_num_linea_compra ON finanzas.detalle_factura (cod_orden, num_linea_compra);
CREATE TABLE IF NOT EXISTS finanzas.cuentas_por_pagar (
    cod_cuenta_pagar             VARCHAR(20) NOT NULL,
    importe                      NUMERIC(12,2) NOT NULL,
    vencimiento                  DATE NOT NULL,
    saldo_pendiente              NUMERIC(12,2) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    cod_factura_proveedor        VARCHAR(20) NOT NULL,
    CONSTRAINT pk_cuentas_por_pagar PRIMARY KEY (cod_cuenta_pagar),
    CONSTRAINT uq_cuentas_por_pagar_cod_factura_proveedor UNIQUE (cod_factura_proveedor),
    CONSTRAINT ck_cuentas_por_pagar_importe CHECK (importe > 0),
    CONSTRAINT ck_cuentas_por_pagar_estado CHECK (estado IN ('PENDIENTE', 'PARCIALMENTE_PAGADA', 'PAGADA')),
    CONSTRAINT ck_cuentas_por_pagar_regla1 CHECK (saldo_pendiente BETWEEN 0 AND importe),
    CONSTRAINT fk_cuentas_por_pagar_facturas_proveedor_cod_factura_proveedor FOREIGN KEY (cod_factura_proveedor) REFERENCES finanzas.facturas_proveedor (cod_factura_proveedor)
);
COMMENT ON TABLE finanzas.cuentas_por_pagar IS 'Deudas con proveedores.';
COMMENT ON COLUMN finanzas.cuentas_por_pagar.saldo_pendiente IS 'Derivado: importe menos pagos.';
CREATE TABLE IF NOT EXISTS finanzas.pagos_proveedor (
    cod_operacion                VARCHAR(20) NOT NULL,
    cod_cuenta_pagar             VARCHAR(20) NOT NULL,
    CONSTRAINT pk_pagos_proveedor PRIMARY KEY (cod_operacion),
    CONSTRAINT fk_pagos_proveedor_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion),
    CONSTRAINT fk_pagos_proveedor_cuentas_por_pagar_cod_cuenta_pagar FOREIGN KEY (cod_cuenta_pagar) REFERENCES finanzas.cuentas_por_pagar (cod_cuenta_pagar)
);
COMMENT ON TABLE finanzas.pagos_proveedor IS 'Subentidad: pago de una cuenta por pagar.';
CREATE INDEX IF NOT EXISTS ix_pagos_proveedor_cod_cuenta_pagar ON finanzas.pagos_proveedor (cod_cuenta_pagar);
CREATE TABLE IF NOT EXISTS finanzas.otros_movimientos_financieros (
    cod_operacion                VARCHAR(20) NOT NULL,
    categoria                    VARCHAR(50) NOT NULL,
    concepto                     VARCHAR(255) NOT NULL,
    observacion                  TEXT,
    CONSTRAINT pk_otros_movimientos_financieros PRIMARY KEY (cod_operacion),
    CONSTRAINT fk_otros_movimientos_financieros_operaciones_financieras_cod_op FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion)
);
COMMENT ON TABLE finanzas.otros_movimientos_financieros IS 'Subentidad: ingresos y egresos de otros conceptos.';
CREATE TABLE IF NOT EXISTS finanzas.comprobantes (
    cod_comprobante              VARCHAR(20) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    serie                        VARCHAR(10) NOT NULL,
    numero                       VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    subtotal                     NUMERIC(12,2) NOT NULL,
    descuentos                   NUMERIC(12,2) NOT NULL DEFAULT 0,
    impuestos                    NUMERIC(12,2) NOT NULL DEFAULT 0,
    total                        NUMERIC(12,2) NOT NULL,
    cod_pedido                   VARCHAR(20) NOT NULL,
    cod_comprobante_ref          VARCHAR(20),
    CONSTRAINT pk_comprobantes PRIMARY KEY (cod_comprobante),
    CONSTRAINT uq_comprobantes_tipo_serie_numero UNIQUE (tipo, serie, numero),
    CONSTRAINT uq_comprobantes_cod_comprobante_cod_pedido UNIQUE (cod_comprobante, cod_pedido),
    CONSTRAINT ck_comprobantes_tipo CHECK (tipo IN ('BOLETA', 'FACTURA', 'NOTA_CREDITO')),
    CONSTRAINT ck_comprobantes_subtotal CHECK (subtotal >= 0),
    CONSTRAINT ck_comprobantes_total CHECK (total >= 0),
    CONSTRAINT ck_comprobantes_regla1 CHECK ((tipo = 'NOTA_CREDITO') = (cod_comprobante_ref IS NOT NULL)),
    CONSTRAINT ck_comprobantes_regla2 CHECK (total = subtotal + impuestos),
    CONSTRAINT ck_comprobantes_regla3 CHECK (cod_comprobante_ref IS NULL OR cod_comprobante_ref <> cod_comprobante),
    CONSTRAINT fk_comprobantes_comprobantes_cod_comprobante_ref_cod_pedido FOREIGN KEY (cod_comprobante_ref, cod_pedido) REFERENCES finanzas.comprobantes (cod_comprobante, cod_pedido)
);
COMMENT ON TABLE finanzas.comprobantes IS 'Boletas, facturas y notas de crédito de venta.';
CREATE INDEX IF NOT EXISTS ix_comprobantes_cod_pedido ON finanzas.comprobantes (cod_pedido);
CREATE INDEX IF NOT EXISTS ix_comprobantes_cod_comprobante_ref_cod_pedido ON finanzas.comprobantes (cod_comprobante_ref, cod_pedido);
CREATE TABLE IF NOT EXISTS finanzas.detalle_comprobante (
    cod_comprobante              VARCHAR(20) NOT NULL,
    num_linea                    INTEGER NOT NULL,
    cantidad                     NUMERIC(10,2) NOT NULL,
    precio                       NUMERIC(12,2) NOT NULL,
    descuento                    NUMERIC(12,2) NOT NULL DEFAULT 0,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_detalle_comprobante PRIMARY KEY (cod_comprobante, num_linea),
    CONSTRAINT ck_detalle_comprobante_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalle_comprobante_precio CHECK (precio >= 0),
    CONSTRAINT fk_detalle_comprobante_comprobantes_cod_comprobante FOREIGN KEY (cod_comprobante) REFERENCES finanzas.comprobantes (cod_comprobante)
);
COMMENT ON TABLE finanzas.detalle_comprobante IS 'Productos facturados en el comprobante.';
CREATE INDEX IF NOT EXISTS ix_detalle_comprobante_cod_producto ON finanzas.detalle_comprobante (cod_producto);
CREATE TABLE IF NOT EXISTS finanzas.importaciones_bancarias (
    cod_importacion              VARCHAR(20) NOT NULL,
    fecha_desde                  DATE NOT NULL,
    fecha_hasta                  DATE NOT NULL,
    fecha_carga                  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resultado_validacion         VARCHAR(100) NOT NULL,
    cod_cuenta_bancaria          VARCHAR(20) NOT NULL,
    CONSTRAINT pk_importaciones_bancarias PRIMARY KEY (cod_importacion),
    CONSTRAINT ck_importaciones_bancarias_regla1 CHECK (fecha_hasta >= fecha_desde),
    CONSTRAINT fk_importaciones_bancarias_cuentas_bancarias_cod_cuenta_bancari FOREIGN KEY (cod_cuenta_bancaria) REFERENCES finanzas.cuentas_bancarias (cod_cuenta_bancaria)
);
COMMENT ON TABLE finanzas.importaciones_bancarias IS 'Cargas de extractos bancarios.';
CREATE INDEX IF NOT EXISTS ix_importaciones_bancarias_cod_cuenta_bancaria ON finanzas.importaciones_bancarias (cod_cuenta_bancaria);
CREATE TABLE IF NOT EXISTS finanzas.movimientos_bancarios (
    cod_movimiento_bancario      VARCHAR(20) NOT NULL,
    fecha                        TIMESTAMP NOT NULL,
    concepto                     VARCHAR(255) NOT NULL,
    importe                      NUMERIC(12,2) NOT NULL,
    sentido                      VARCHAR(30) NOT NULL,
    referencia                   VARCHAR(100),
    estado_conciliacion          VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    cod_importacion              VARCHAR(20) NOT NULL,
    CONSTRAINT pk_movimientos_bancarios PRIMARY KEY (cod_movimiento_bancario),
    CONSTRAINT ck_movimientos_bancarios_importe CHECK (importe >= 0),
    CONSTRAINT ck_movimientos_bancarios_sentido CHECK (sentido IN ('INGRESO', 'EGRESO')),
    CONSTRAINT ck_movimientos_bancarios_estado_conciliacion CHECK (estado_conciliacion IN ('PENDIENTE', 'CONCILIADO', 'PARCIAL', 'CON_DIFERENCIA')),
    CONSTRAINT fk_movimientos_bancarios_importaciones_bancarias_cod_importacio FOREIGN KEY (cod_importacion) REFERENCES finanzas.importaciones_bancarias (cod_importacion)
);
COMMENT ON TABLE finanzas.movimientos_bancarios IS 'Líneas del extracto bancario.';
CREATE INDEX IF NOT EXISTS ix_movimientos_bancarios_cod_importacion ON finanzas.movimientos_bancarios (cod_importacion);
CREATE INDEX IF NOT EXISTS ix_movimientos_bancarios_estado_conciliacion_fecha ON finanzas.movimientos_bancarios (estado_conciliacion, fecha);
CREATE TABLE IF NOT EXISTS finanzas.conciliaciones (
    cod_conciliacion             VARCHAR(20) NOT NULL,
    importe_conciliado           NUMERIC(12,2) NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'VIGENTE',
    motivo_reversion             VARCHAR(255),
    cod_movimiento_bancario      VARCHAR(20) NOT NULL,
    cod_operacion                VARCHAR(20) NOT NULL,
    CONSTRAINT pk_conciliaciones PRIMARY KEY (cod_conciliacion),
    CONSTRAINT ck_conciliaciones_importe_conciliado CHECK (importe_conciliado > 0),
    CONSTRAINT ck_conciliaciones_estado CHECK (estado IN ('VIGENTE', 'REVERTIDA')),
    CONSTRAINT ck_conciliaciones_regla1 CHECK (estado <> 'REVERTIDA' OR motivo_reversion IS NOT NULL),
    CONSTRAINT fk_conciliaciones_movimientos_bancarios_cod_movimiento_bancario FOREIGN KEY (cod_movimiento_bancario) REFERENCES finanzas.movimientos_bancarios (cod_movimiento_bancario),
    CONSTRAINT fk_conciliaciones_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion)
);
COMMENT ON TABLE finanzas.conciliaciones IS 'Entidad asociativa CONCILIA con historial.';
CREATE INDEX IF NOT EXISTS ix_conciliaciones_cod_movimiento_bancario ON finanzas.conciliaciones (cod_movimiento_bancario);
CREATE INDEX IF NOT EXISTS ix_conciliaciones_cod_operacion ON finanzas.conciliaciones (cod_operacion);
CREATE TABLE IF NOT EXISTS finanzas.diferencias_conciliacion (
    cod_diferencia               VARCHAR(20) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    saldo_diferencia             NUMERIC(12,2) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ABIERTA',
    forma_resolucion             VARCHAR(100),
    motivo_resolucion            VARCHAR(255),
    fecha_resolucion             TIMESTAMP,
    cod_movimiento_bancario      VARCHAR(20),
    cod_operacion                VARCHAR(20),
    CONSTRAINT pk_diferencias_conciliacion PRIMARY KEY (cod_diferencia),
    CONSTRAINT ck_diferencias_conciliacion_tipo CHECK (tipo IN ('SOLO_BANCO', 'SOLO_ERP', 'DIFERENCIA_IMPORTE', 'DIFERENCIA_CUENTA')),
    CONSTRAINT ck_diferencias_conciliacion_estado CHECK (estado IN ('ABIERTA', 'RESUELTA')),
    CONSTRAINT ck_diferencias_conciliacion_regla1 CHECK (num_nonnulls(cod_movimiento_bancario, cod_operacion) >= 1),
    CONSTRAINT fk_diferencias_conciliacion_movimientos_bancarios_cod_movimient FOREIGN KEY (cod_movimiento_bancario) REFERENCES finanzas.movimientos_bancarios (cod_movimiento_bancario),
    CONSTRAINT fk_diferencias_conciliacion_operaciones_financieras_cod_operaci FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras (cod_operacion)
);
COMMENT ON TABLE finanzas.diferencias_conciliacion IS 'Descuadres detectados al conciliar.';
CREATE INDEX IF NOT EXISTS ix_diferencias_conciliacion_cod_movimiento_bancario ON finanzas.diferencias_conciliacion (cod_movimiento_bancario);
CREATE INDEX IF NOT EXISTS ix_diferencias_conciliacion_cod_operacion ON finanzas.diferencias_conciliacion (cod_operacion);
-- ===== Reglas de negocio del módulo (triggers) =====
-- R-F1. Jerarquía de operaciones: cada subtipo coincide con tipo_operacion; los datos base no cambian una vez usados
CREATE OR REPLACE FUNCTION finanzas.fn_transacciones_pago_subtipo() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
               AND (o.tipo_operacion <> 'TRANSACCION_PAGO' OR o.sentido <> 'INGRESO')) THEN
        RAISE EXCEPTION 'La operación % debe ser de tipo TRANSACCION_PAGO con sentido INGRESO', NEW.cod_operacion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_transacciones_pago_subtipo
    BEFORE INSERT OR UPDATE ON finanzas.transacciones_pago
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_subtipo();
CREATE OR REPLACE FUNCTION finanzas.fn_abonos_reembolso_subtipo() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
               AND (o.tipo_operacion <> 'ABONO_REEMBOLSO' OR o.sentido <> 'EGRESO')) THEN
        RAISE EXCEPTION 'La operación % debe ser de tipo ABONO_REEMBOLSO con sentido EGRESO', NEW.cod_operacion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_abonos_reembolso_subtipo
    BEFORE INSERT OR UPDATE ON finanzas.abonos_reembolso
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_abonos_reembolso_subtipo();
CREATE OR REPLACE FUNCTION finanzas.fn_pagos_proveedor_subtipo() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
               AND (o.tipo_operacion <> 'PAGO_PROVEEDOR' OR o.sentido <> 'EGRESO')) THEN
        RAISE EXCEPTION 'La operación % debe ser de tipo PAGO_PROVEEDOR con sentido EGRESO', NEW.cod_operacion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pagos_proveedor_subtipo
    BEFORE INSERT OR UPDATE ON finanzas.pagos_proveedor
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_pagos_proveedor_subtipo();
CREATE OR REPLACE FUNCTION finanzas.fn_otros_movimientos_financieros_subtipo() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
               AND (o.tipo_operacion <> 'OTRO')) THEN
        RAISE EXCEPTION 'La operación % debe ser de tipo OTRO', NEW.cod_operacion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_otros_movimientos_financieros_subtipo
    BEFORE INSERT OR UPDATE ON finanzas.otros_movimientos_financieros
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_otros_movimientos_financieros_subtipo();
CREATE OR REPLACE FUNCTION finanzas.fn_operaciones_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF (NEW.tipo_operacion, NEW.importe, NEW.sentido, NEW.cod_cuenta_bancaria) IS DISTINCT FROM
       (OLD.tipo_operacion, OLD.importe, OLD.sentido, OLD.cod_cuenta_bancaria)
       AND (EXISTS (SELECT 1 FROM finanzas.transacciones_pago WHERE cod_operacion = OLD.cod_operacion)
            OR EXISTS (SELECT 1 FROM finanzas.abonos_reembolso WHERE cod_operacion = OLD.cod_operacion)
            OR EXISTS (SELECT 1 FROM finanzas.pagos_proveedor WHERE cod_operacion = OLD.cod_operacion)
            OR EXISTS (SELECT 1 FROM finanzas.otros_movimientos_financieros WHERE cod_operacion = OLD.cod_operacion)
            OR EXISTS (SELECT 1 FROM finanzas.conciliaciones WHERE cod_operacion = OLD.cod_operacion)) THEN
        RAISE EXCEPTION 'La operación % ya está registrada en su subtipo: tipo, importe, sentido y cuenta no cambian', OLD.cod_operacion;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_operaciones_financieras_reglas
    BEFORE UPDATE ON finanzas.operaciones_financieras
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_operaciones_reglas();
-- R-F2. Cobros: no superan el total del pedido y actualizan su estado de pago (Ventas lo recalcula)
CREATE OR REPLACE FUNCTION finanzas.fn_transacciones_pago_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_prev NUMERIC;
    v_imp NUMERIC;
BEGIN
    IF NEW.estado = 'PAGADO' THEN
        SELECT coalesce(sum(o.importe), 0) INTO v_prev FROM finanzas.transacciones_pago t
        JOIN finanzas.operaciones_financieras o ON o.cod_operacion = t.cod_operacion
        WHERE t.cod_pedido = NEW.cod_pedido AND t.estado = 'PAGADO' AND t.cod_operacion <> NEW.cod_operacion;
        SELECT importe INTO v_imp FROM finanzas.operaciones_financieras WHERE cod_operacion = NEW.cod_operacion;
        IF v_prev + v_imp > (SELECT total FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido) THEN
            RAISE EXCEPTION 'Los cobros aprobados del pedido % superan su total', NEW.cod_pedido;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_transacciones_pago_reglas
    BEFORE INSERT OR UPDATE ON finanzas.transacciones_pago
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_reglas();
CREATE OR REPLACE FUNCTION finanzas.fn_transacciones_pago_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE ventas.pedidos SET estado_pago = estado_pago
    WHERE cod_pedido IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_pedido ELSE NEW.cod_pedido END,
                         CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_pedido ELSE OLD.cod_pedido END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_transacciones_pago_propagar
    AFTER INSERT OR UPDATE OR DELETE ON finanzas.transacciones_pago
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_propagar();
-- R-F3. Cuentas por pagar y reembolsos: saldos y estados derivados de los pagos y abonos registrados
CREATE OR REPLACE FUNCTION finanzas.fn_cuentas_por_pagar_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_pag NUMERIC;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM finanzas.facturas_proveedor f WHERE f.cod_factura_proveedor = NEW.cod_factura_proveedor
                   AND f.estado = 'VALIDADA' AND f.total = NEW.importe) THEN
        RAISE EXCEPTION 'La cuenta por pagar % debe corresponder a una factura VALIDADA y por su mismo total', NEW.cod_cuenta_pagar;
    END IF;
    SELECT coalesce(sum(o.importe), 0) INTO v_pag FROM finanzas.pagos_proveedor p
    JOIN finanzas.operaciones_financieras o ON o.cod_operacion = p.cod_operacion WHERE p.cod_cuenta_pagar = NEW.cod_cuenta_pagar;
    NEW.saldo_pendiente := NEW.importe - v_pag;
    NEW.estado := CASE WHEN v_pag = 0 THEN 'PENDIENTE' WHEN NEW.saldo_pendiente > 0 THEN 'PARCIALMENTE_PAGADA' ELSE 'PAGADA' END;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_cuentas_por_pagar_reglas
    BEFORE INSERT OR UPDATE ON finanzas.cuentas_por_pagar
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_cuentas_por_pagar_reglas();
CREATE OR REPLACE FUNCTION finanzas.fn_pagos_proveedor_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE finanzas.cuentas_por_pagar SET estado = estado
    WHERE cod_cuenta_pagar IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_cuenta_pagar ELSE NEW.cod_cuenta_pagar END,
                               CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_cuenta_pagar ELSE OLD.cod_cuenta_pagar END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_pagos_proveedor_propagar
    AFTER INSERT OR UPDATE OR DELETE ON finanzas.pagos_proveedor
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_pagos_proveedor_propagar();
CREATE OR REPLACE FUNCTION finanzas.fn_reembolsos_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.importe_original > (SELECT total FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido) THEN
        RAISE EXCEPTION 'El reembolso % supera el total del pedido %', NEW.cod_reembolso, NEW.cod_pedido;
    END IF;
    SELECT coalesce(sum(o.importe), 0) INTO NEW.importe_reembolsado FROM finanzas.abonos_reembolso a
    JOIN finanzas.operaciones_financieras o ON o.cod_operacion = a.cod_operacion WHERE a.cod_reembolso = NEW.cod_reembolso;
    NEW.estado := CASE WHEN NEW.importe_reembolsado = 0 THEN 'PENDIENTE'
                       WHEN NEW.importe_reembolsado < NEW.importe_original THEN 'PARCIALMENTE_REEMBOLSADO' ELSE 'REEMBOLSADO' END;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_reembolsos_reglas
    BEFORE INSERT OR UPDATE ON finanzas.reembolsos
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_reembolsos_reglas();
CREATE OR REPLACE FUNCTION finanzas.fn_abonos_reembolso_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE finanzas.reembolsos SET estado = estado
    WHERE cod_reembolso IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_reembolso ELSE NEW.cod_reembolso END,
                            CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_reembolso ELSE OLD.cod_reembolso END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_abonos_reembolso_propagar
    AFTER INSERT OR UPDATE OR DELETE ON finanzas.abonos_reembolso
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_abonos_reembolso_propagar();
-- R-F4. Facturas de proveedor: el detalle no supera lo recibido conforme ni el subtotal facturado
CREATE OR REPLACE FUNCTION finanzas.fn_detalle_factura_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_fact NUMERIC;
    v_sum NUMERIC;
BEGIN
    SELECT coalesce(sum(cantidad), 0) INTO v_fact FROM finanzas.detalle_factura
    WHERE cod_orden = NEW.cod_orden AND num_linea_compra = NEW.num_linea_compra
      AND NOT (cod_factura_proveedor = NEW.cod_factura_proveedor AND num_linea = NEW.num_linea);
    IF v_fact + NEW.cantidad > (SELECT cantidad_recibida_conforme FROM compras.lineas_compra
                                WHERE cod_orden = NEW.cod_orden AND num_linea = NEW.num_linea_compra) THEN
        RAISE EXCEPTION 'Se factura más de lo recibido conforme en la línea %-%', NEW.cod_orden, NEW.num_linea_compra;
    END IF;
    SELECT coalesce(sum(cantidad * precio), 0) INTO v_sum FROM finanzas.detalle_factura
    WHERE cod_factura_proveedor = NEW.cod_factura_proveedor AND num_linea <> NEW.num_linea;
    IF v_sum + NEW.cantidad * NEW.precio > (SELECT subtotal FROM finanzas.facturas_proveedor WHERE cod_factura_proveedor = NEW.cod_factura_proveedor) THEN
        RAISE EXCEPTION 'El detalle de la factura % supera su subtotal', NEW.cod_factura_proveedor;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_factura_reglas
    BEFORE INSERT OR UPDATE ON finanzas.detalle_factura
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_detalle_factura_reglas();
-- R-F5. Comprobantes: de pedidos pagados y por su total; notas de crédito sobre una boleta o factura y sin exceder su total
CREATE OR REPLACE FUNCTION finanzas.fn_comprobantes_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_nc NUMERIC;
BEGIN
    IF NEW.tipo IN ('BOLETA', 'FACTURA') THEN
        IF NOT EXISTS (SELECT 1 FROM ventas.pedidos p WHERE p.cod_pedido = NEW.cod_pedido AND p.estado_pago = 'PAGADO' AND p.total = NEW.total) THEN
            RAISE EXCEPTION 'El comprobante % debe emitirse por el total de un pedido pagado (%)', NEW.cod_comprobante, NEW.cod_pedido;
        END IF;
        IF EXISTS (SELECT 1 FROM finanzas.comprobantes WHERE cod_pedido = NEW.cod_pedido AND tipo IN ('BOLETA', 'FACTURA')
                   AND cod_comprobante <> NEW.cod_comprobante) THEN
            RAISE EXCEPTION 'El pedido % ya tiene una boleta o factura emitida', NEW.cod_pedido;
        END IF;
    ELSE
        IF NOT EXISTS (SELECT 1 FROM finanzas.comprobantes WHERE cod_comprobante = NEW.cod_comprobante_ref AND tipo IN ('BOLETA', 'FACTURA')) THEN
            RAISE EXCEPTION 'La nota de crédito % debe referenciar una boleta o factura', NEW.cod_comprobante;
        END IF;
        SELECT coalesce(sum(total), 0) INTO v_nc FROM finanzas.comprobantes
        WHERE cod_comprobante_ref = NEW.cod_comprobante_ref AND cod_comprobante <> NEW.cod_comprobante;
        IF v_nc + NEW.total > (SELECT total FROM finanzas.comprobantes WHERE cod_comprobante = NEW.cod_comprobante_ref) THEN
            RAISE EXCEPTION 'Las notas de crédito de % superan su total', NEW.cod_comprobante_ref;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_comprobantes_reglas
    BEFORE INSERT OR UPDATE ON finanzas.comprobantes
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_comprobantes_reglas();
CREATE OR REPLACE FUNCTION finanzas.fn_detalle_comprobante_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    c finanzas.comprobantes%ROWTYPE;
    v_prev NUMERIC;
    v_lim NUMERIC;
BEGIN
    SELECT * INTO c FROM finanzas.comprobantes WHERE cod_comprobante = NEW.cod_comprobante;
    SELECT coalesce(sum(cantidad), 0) INTO v_prev FROM finanzas.detalle_comprobante
    WHERE cod_comprobante = NEW.cod_comprobante AND cod_producto = NEW.cod_producto AND num_linea <> NEW.num_linea;
    IF c.tipo IN ('BOLETA', 'FACTURA') THEN
        SELECT coalesce(sum(cantidad_solicitada), 0) INTO v_lim FROM ventas.detalle_pedido
        WHERE cod_pedido = c.cod_pedido AND cod_producto = NEW.cod_producto;
    ELSE
        SELECT coalesce(sum(cantidad), 0) INTO v_lim FROM finanzas.detalle_comprobante
        WHERE cod_comprobante = c.cod_comprobante_ref AND cod_producto = NEW.cod_producto;
    END IF;
    IF v_prev + NEW.cantidad > v_lim THEN
        RAISE EXCEPTION 'El producto % no figura en el pedido o comprobante de origen en la cantidad indicada (máximo %)', NEW.cod_producto, v_lim;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_detalle_comprobante_reglas
    BEFORE INSERT OR UPDATE ON finanzas.detalle_comprobante
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_detalle_comprobante_reglas();
-- R-F6. Conciliación: misma cuenta y sentido, sin exceder importes; el estado del movimiento bancario se deriva
CREATE OR REPLACE FUNCTION finanzas.fn_conciliaciones_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    mb RECORD;
    op RECORD;
BEGIN
    SELECT m.importe, m.sentido, i.cod_cuenta_bancaria INTO mb
    FROM finanzas.movimientos_bancarios m JOIN finanzas.importaciones_bancarias i ON i.cod_importacion = m.cod_importacion
    WHERE m.cod_movimiento_bancario = NEW.cod_movimiento_bancario;
    SELECT importe, sentido, cod_cuenta_bancaria INTO op FROM finanzas.operaciones_financieras WHERE cod_operacion = NEW.cod_operacion;
    IF mb.sentido <> op.sentido OR op.cod_cuenta_bancaria IS DISTINCT FROM mb.cod_cuenta_bancaria THEN
        RAISE EXCEPTION 'El movimiento % y la operación % no tienen la misma cuenta y sentido', NEW.cod_movimiento_bancario, NEW.cod_operacion;
    END IF;
    IF NEW.estado = 'VIGENTE' THEN
        IF (SELECT coalesce(sum(importe_conciliado), 0) FROM finanzas.conciliaciones WHERE cod_movimiento_bancario = NEW.cod_movimiento_bancario
              AND estado = 'VIGENTE' AND cod_conciliacion <> NEW.cod_conciliacion) + NEW.importe_conciliado > mb.importe THEN
            RAISE EXCEPTION 'Lo conciliado supera el importe del movimiento bancario %', NEW.cod_movimiento_bancario;
        END IF;
        IF (SELECT coalesce(sum(importe_conciliado), 0) FROM finanzas.conciliaciones WHERE cod_operacion = NEW.cod_operacion
              AND estado = 'VIGENTE' AND cod_conciliacion <> NEW.cod_conciliacion) + NEW.importe_conciliado > op.importe THEN
            RAISE EXCEPTION 'Lo conciliado supera el importe de la operación %', NEW.cod_operacion;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_conciliaciones_reglas
    BEFORE INSERT OR UPDATE ON finanzas.conciliaciones
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliaciones_reglas();
CREATE OR REPLACE FUNCTION finanzas.fn_movimientos_bancarios_estado() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_conc NUMERIC;
BEGIN
    SELECT coalesce(sum(importe_conciliado), 0) INTO v_conc FROM finanzas.conciliaciones
    WHERE cod_movimiento_bancario = NEW.cod_movimiento_bancario AND estado = 'VIGENTE';
    NEW.estado_conciliacion := CASE
        WHEN EXISTS (SELECT 1 FROM finanzas.diferencias_conciliacion d WHERE d.cod_movimiento_bancario = NEW.cod_movimiento_bancario
                     AND d.estado = 'ABIERTA') THEN 'CON_DIFERENCIA'
        WHEN v_conc = 0 THEN 'PENDIENTE' WHEN v_conc < NEW.importe THEN 'PARCIAL' ELSE 'CONCILIADO' END;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_movimientos_bancarios_estado
    BEFORE INSERT OR UPDATE ON finanzas.movimientos_bancarios
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_movimientos_bancarios_estado();
CREATE OR REPLACE FUNCTION finanzas.fn_conciliacion_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE finanzas.movimientos_bancarios SET estado_conciliacion = estado_conciliacion
    WHERE cod_movimiento_bancario IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_movimiento_bancario ELSE NEW.cod_movimiento_bancario END,
                                      CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_movimiento_bancario ELSE OLD.cod_movimiento_bancario END);
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_conciliaciones_propagar
    AFTER INSERT OR UPDATE OR DELETE ON finanzas.conciliaciones
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliacion_propagar();
CREATE OR REPLACE TRIGGER tg_diferencias_conciliacion_propagar
    AFTER INSERT OR UPDATE OR DELETE ON finanzas.diferencias_conciliacion
    FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliacion_propagar();
-- Ventas deriva el estado de pago del pedido desde los cobros (solo lectura)
GRANT SELECT ON finanzas.transacciones_pago, finanzas.operaciones_financieras TO rol_m1_ventas;
RESET ROLE;
Módulo 5 — Clientes y CRM (Diego): 05_m5_crm.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 05 · M5 CLIENTES Y CRM · responsable: Diego Jara Tirado (rol rol_m5_crm)
-- Ejecutar con el usuario rol_m5_crm. Desde el SQL Editor de Supabase, la línea SET ROLE cambia al rol del estudiante.
-- Crea las tablas del esquema crm con sus PK, UNIQUE, CHECK y las FK internas del módulo.
-- Las FK hacia otros módulos se agregan después con 06_fk_entre_modulos.sql.
SET ROLE rol_m5_crm;
CREATE TABLE IF NOT EXISTS crm.canales_comunicacion (
    cod_canal                    VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(50) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT pk_canales_comunicacion PRIMARY KEY (cod_canal),
    CONSTRAINT uq_canales_comunicacion_nombre UNIQUE (nombre),
    CONSTRAINT ck_canales_comunicacion_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
COMMENT ON TABLE crm.canales_comunicacion IS 'Catálogo de canales (Correo, SMS, WhatsApp, Llamada).';
CREATE TABLE IF NOT EXISTS crm.clientes (
    cod_cliente                  VARCHAR(20) NOT NULL,
    tipo_cliente                 VARCHAR(30) NOT NULL,
    tipo_documento               VARCHAR(10) NOT NULL,
    numero_documento             VARCHAR(15) NOT NULL,
    nombre_razon_social          VARCHAR(150) NOT NULL,
    correo                       VARCHAR(150),
    telefono                     VARCHAR(20),
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVO',
    fecha_bloqueo                TIMESTAMP,
    motivo_bloqueo               VARCHAR(255),
    cod_canal_preferido          VARCHAR(20),
    CONSTRAINT pk_clientes PRIMARY KEY (cod_cliente),
    CONSTRAINT uq_clientes_tipo_documento_numero_documento UNIQUE (tipo_documento, numero_documento),
    CONSTRAINT uq_clientes_correo UNIQUE (correo),
    CONSTRAINT ck_clientes_tipo_cliente CHECK (tipo_cliente IN ('PERSONA_NATURAL', 'EMPRESA')),
    CONSTRAINT ck_clientes_tipo_documento CHECK (tipo_documento IN ('DNI', 'RUC', 'CE', 'PASAPORTE')),
    CONSTRAINT ck_clientes_estado CHECK (estado IN ('ACTIVO', 'BLOQUEADO')),
    CONSTRAINT ck_clientes_regla1 CHECK (estado <> 'BLOQUEADO' OR motivo_bloqueo IS NOT NULL),
    CONSTRAINT fk_clientes_canales_comunicacion_cod_canal_preferido FOREIGN KEY (cod_canal_preferido) REFERENCES crm.canales_comunicacion (cod_canal)
);
COMMENT ON TABLE crm.clientes IS 'Personas o empresas que compran.';
CREATE INDEX IF NOT EXISTS ix_clientes_cod_canal_preferido ON crm.clientes (cod_canal_preferido);
CREATE TABLE IF NOT EXISTS crm.direcciones_cliente (
    cod_cliente                  VARCHAR(20) NOT NULL,
    num_direccion                INTEGER NOT NULL,
    calle                        VARCHAR(150) NOT NULL,
    numero                       VARCHAR(10) NOT NULL,
    distrito                     VARCHAR(100) NOT NULL,
    ciudad                       VARCHAR(100) NOT NULL,
    referencia                   VARCHAR(150),
    es_principal                 BOOLEAN NOT NULL DEFAULT FALSE,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ACTIVA',
    CONSTRAINT pk_direcciones_cliente PRIMARY KEY (cod_cliente, num_direccion),
    CONSTRAINT ck_direcciones_cliente_estado CHECK (estado IN ('ACTIVA', 'INACTIVA')),
    CONSTRAINT fk_direcciones_cliente_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes (cod_cliente)
);
COMMENT ON TABLE crm.direcciones_cliente IS 'Direcciones registradas por el cliente.';
CREATE UNIQUE INDEX IF NOT EXISTS ux_direccion_principal ON crm.direcciones_cliente (cod_cliente) WHERE es_principal;
CREATE TABLE IF NOT EXISTS crm.preferencias_contacto (
    cod_cliente                  VARCHAR(20) NOT NULL,
    cod_canal                    VARCHAR(20) NOT NULL,
    acepta                       BOOLEAN NOT NULL,
    origen                       VARCHAR(50) NOT NULL,
    fecha_hora                   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_preferencias_contacto PRIMARY KEY (cod_cliente, cod_canal),
    CONSTRAINT fk_preferencias_contacto_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes (cod_cliente),
    CONSTRAINT fk_preferencias_contacto_canales_comunicacion_cod_canal FOREIGN KEY (cod_canal) REFERENCES crm.canales_comunicacion (cod_canal)
);
COMMENT ON TABLE crm.preferencias_contacto IS 'Relación N:M AUTORIZA: consentimiento por canal.';
CREATE INDEX IF NOT EXISTS ix_preferencias_contacto_cod_canal ON crm.preferencias_contacto (cod_canal);
CREATE TABLE IF NOT EXISTS crm.tickets (
    cod_ticket                   VARCHAR(20) NOT NULL,
    tipo                         VARCHAR(30) NOT NULL,
    canal_origen                 VARCHAR(30) NOT NULL,
    prioridad                    VARCHAR(30) NOT NULL,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'ABIERTO',
    fecha_creacion               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_ultima_actualizacion   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_cierre                 TIMESTAMP,
    asunto                       VARCHAR(150) NOT NULL,
    descripcion                  TEXT NOT NULL,
    cod_cliente                  VARCHAR(20) NOT NULL,
    cod_pedido                   VARCHAR(20),
    CONSTRAINT pk_tickets PRIMARY KEY (cod_ticket),
    CONSTRAINT ck_tickets_prioridad CHECK (prioridad IN ('BAJA', 'MEDIA', 'ALTA', 'CRITICA')),
    CONSTRAINT ck_tickets_estado CHECK (estado IN ('ABIERTO', 'EN_ATENCION', 'EN_ESPERA', 'RESUELTO', 'CERRADO')),
    CONSTRAINT fk_tickets_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes (cod_cliente),
    CONSTRAINT fk_tickets_canales_comunicacion_canal_origen FOREIGN KEY (canal_origen) REFERENCES crm.canales_comunicacion (nombre)
);
COMMENT ON TABLE crm.tickets IS 'Casos de atención al cliente.';
CREATE INDEX IF NOT EXISTS ix_tickets_cod_cliente ON crm.tickets (cod_cliente);
CREATE INDEX IF NOT EXISTS ix_tickets_cod_pedido_cod_cliente ON crm.tickets (cod_pedido, cod_cliente);
CREATE INDEX IF NOT EXISTS ix_tickets_canal_origen ON crm.tickets (canal_origen);
CREATE INDEX IF NOT EXISTS ix_tickets_estado_prioridad ON crm.tickets (estado, prioridad);
CREATE TABLE IF NOT EXISTS crm.asignaciones_ticket (
    cod_ticket                   VARCHAR(20) NOT NULL,
    num_asignacion               INTEGER NOT NULL,
    fecha_asignacion             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cod_usuario                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_asignaciones_ticket PRIMARY KEY (cod_ticket, num_asignacion),
    CONSTRAINT fk_asignaciones_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets (cod_ticket)
);
COMMENT ON TABLE crm.asignaciones_ticket IS 'Historial de responsables del ticket.';
CREATE INDEX IF NOT EXISTS ix_asignaciones_ticket_cod_usuario ON crm.asignaciones_ticket (cod_usuario);
CREATE TABLE IF NOT EXISTS crm.seguimientos_ticket (
    cod_ticket                   VARCHAR(20) NOT NULL,
    num_seguimiento              INTEGER NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    comentario                   TEXT NOT NULL,
    accion                       VARCHAR(100) NOT NULL,
    estado_nuevo                 VARCHAR(30) NOT NULL,
    cod_usuario                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_seguimientos_ticket PRIMARY KEY (cod_ticket, num_seguimiento),
    CONSTRAINT ck_seguimientos_ticket_regla1 CHECK (estado_nuevo IN ('ABIERTO', 'EN_ATENCION', 'EN_ESPERA', 'RESUELTO', 'CERRADO')),
    CONSTRAINT fk_seguimientos_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets (cod_ticket)
);
COMMENT ON TABLE crm.seguimientos_ticket IS 'Avances anotados en el ticket.';
CREATE INDEX IF NOT EXISTS ix_seguimientos_ticket_cod_usuario ON crm.seguimientos_ticket (cod_usuario);
CREATE TABLE IF NOT EXISTS crm.resoluciones_ticket (
    cod_ticket                   VARCHAR(20) NOT NULL,
    num_resolucion               INTEGER NOT NULL,
    fecha                        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    descripcion_solucion         TEXT NOT NULL,
    operaciones_relacionadas     TEXT,
    cod_usuario                  VARCHAR(20) NOT NULL,
    CONSTRAINT pk_resoluciones_ticket PRIMARY KEY (cod_ticket, num_resolucion),
    CONSTRAINT fk_resoluciones_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets (cod_ticket)
);
COMMENT ON TABLE crm.resoluciones_ticket IS 'Soluciones registradas para el ticket.';
CREATE INDEX IF NOT EXISTS ix_resoluciones_ticket_cod_usuario ON crm.resoluciones_ticket (cod_usuario);
CREATE TABLE IF NOT EXISTS crm.campanias (
    cod_campania                 VARCHAR(20) NOT NULL,
    nombre                       VARCHAR(100) NOT NULL,
    objetivo                     TEXT NOT NULL,
    contenido                    TEXT,
    estado                       VARCHAR(30) NOT NULL DEFAULT 'BORRADOR',
    fecha_inicio                 TIMESTAMP NOT NULL,
    fecha_fin                    TIMESTAMP NOT NULL,
    fecha_cancelacion            TIMESTAMP,
    motivo_cancelacion           VARCHAR(255),
    cod_canal                    VARCHAR(20) NOT NULL,
    cod_promocion                VARCHAR(20),
    codigo_cupon                 VARCHAR(30),
    CONSTRAINT pk_campanias PRIMARY KEY (cod_campania),
    CONSTRAINT ck_campanias_estado CHECK (estado IN ('BORRADOR', 'PROGRAMADA', 'EN_EJECUCION', 'FINALIZADA', 'CANCELADA')),
    CONSTRAINT ck_campanias_regla1 CHECK (fecha_fin >= fecha_inicio),
    CONSTRAINT ck_campanias_regla2 CHECK (estado <> 'CANCELADA' OR motivo_cancelacion IS NOT NULL),
    CONSTRAINT fk_campanias_canales_comunicacion_cod_canal FOREIGN KEY (cod_canal) REFERENCES crm.canales_comunicacion (cod_canal)
);
COMMENT ON TABLE crm.campanias IS 'Acciones de marketing.';
CREATE INDEX IF NOT EXISTS ix_campanias_cod_canal ON crm.campanias (cod_canal);
CREATE INDEX IF NOT EXISTS ix_campanias_cod_promocion ON crm.campanias (cod_promocion);
CREATE INDEX IF NOT EXISTS ix_campanias_codigo_cupon ON crm.campanias (codigo_cupon);
CREATE TABLE IF NOT EXISTS crm.campania_producto (
    cod_campania                 VARCHAR(20) NOT NULL,
    cod_producto                 VARCHAR(20) NOT NULL,
    CONSTRAINT pk_campania_producto PRIMARY KEY (cod_campania, cod_producto),
    CONSTRAINT fk_campania_producto_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias (cod_campania)
);
COMMENT ON TABLE crm.campania_producto IS 'Relación N:M DESTACA.';
CREATE INDEX IF NOT EXISTS ix_campania_producto_cod_producto ON crm.campania_producto (cod_producto);
CREATE TABLE IF NOT EXISTS crm.envios_campania (
    cod_campania                 VARCHAR(20) NOT NULL,
    cod_cliente                  VARCHAR(20) NOT NULL,
    fecha_hora                   TIMESTAMP,
    estado_envio                 VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE',
    respuesta_canal              VARCHAR(255),
    CONSTRAINT pk_envios_campania PRIMARY KEY (cod_campania, cod_cliente),
    CONSTRAINT ck_envios_campania_estado_envio CHECK (estado_envio IN ('PENDIENTE', 'ENVIADO', 'FALLIDO')),
    CONSTRAINT fk_envios_campania_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias (cod_campania),
    CONSTRAINT fk_envios_campania_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes (cod_cliente)
);
COMMENT ON TABLE crm.envios_campania IS 'Envío de una campaña a un cliente.';
CREATE INDEX IF NOT EXISTS ix_envios_campania_cod_cliente ON crm.envios_campania (cod_cliente);
-- ===== Reglas de negocio del módulo (triggers) =====
-- R-R1. Ticket: su estado es el del último seguimiento; la fecha de cierre se registra al cerrarse
CREATE OR REPLACE FUNCTION crm.fn_tickets_estado() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_est VARCHAR;
BEGIN
    SELECT estado_nuevo INTO v_est FROM crm.seguimientos_ticket WHERE cod_ticket = NEW.cod_ticket ORDER BY num_seguimiento DESC LIMIT 1;
    IF v_est IS NOT NULL THEN
        NEW.estado := v_est;
    END IF;
    IF NEW.estado = 'CERRADO' AND NEW.fecha_cierre IS NULL THEN
        NEW.fecha_cierre := NEW.fecha_ultima_actualizacion;
    ELSIF NEW.estado <> 'CERRADO' THEN
        NEW.fecha_cierre := NULL;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_tickets_estado
    BEFORE INSERT OR UPDATE ON crm.tickets
    FOR EACH ROW EXECUTE FUNCTION crm.fn_tickets_estado();
CREATE OR REPLACE FUNCTION crm.fn_seguimientos_propagar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    UPDATE crm.tickets SET fecha_ultima_actualizacion = NEW.fecha WHERE cod_ticket = NEW.cod_ticket;
    RETURN NULL;
END;
$$;
CREATE OR REPLACE TRIGGER tg_seguimientos_ticket_propagar
    AFTER INSERT ON crm.seguimientos_ticket
    FOR EACH ROW EXECUTE FUNCTION crm.fn_seguimientos_propagar();
-- R-R2. Consentimiento: no se envían campañas por canales que el cliente no aceptó ni a clientes bloqueados;
--       el canal preferido nunca es un canal rechazado
CREATE OR REPLACE FUNCTION crm.fn_envios_campania_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.estado_envio IN ('PENDIENTE', 'ENVIADO') THEN
        IF NOT EXISTS (SELECT 1 FROM crm.campanias c JOIN crm.preferencias_contacto p ON p.cod_canal = c.cod_canal
                       WHERE c.cod_campania = NEW.cod_campania AND p.cod_cliente = NEW.cod_cliente AND p.acepta) THEN
            RAISE EXCEPTION 'El cliente % no aceptó recibir comunicaciones por el canal de la campaña %', NEW.cod_cliente, NEW.cod_campania;
        END IF;
        IF EXISTS (SELECT 1 FROM crm.clientes WHERE cod_cliente = NEW.cod_cliente AND estado = 'BLOQUEADO') THEN
            RAISE EXCEPTION 'El cliente % está bloqueado', NEW.cod_cliente;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_envios_campania_reglas
    BEFORE INSERT OR UPDATE ON crm.envios_campania
    FOR EACH ROW EXECUTE FUNCTION crm.fn_envios_campania_reglas();
CREATE OR REPLACE FUNCTION crm.fn_preferencias_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NOT NEW.acepta AND EXISTS (SELECT 1 FROM crm.clientes WHERE cod_cliente = NEW.cod_cliente AND cod_canal_preferido = NEW.cod_canal) THEN
        RAISE EXCEPTION 'El canal % es el preferido del cliente %: cambie primero el canal preferido', NEW.cod_canal, NEW.cod_cliente;
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_preferencias_contacto_reglas
    BEFORE INSERT OR UPDATE ON crm.preferencias_contacto
    FOR EACH ROW EXECUTE FUNCTION crm.fn_preferencias_reglas();
CREATE OR REPLACE FUNCTION crm.fn_clientes_reglas() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
    IF NEW.cod_canal_preferido IS NOT NULL AND EXISTS (SELECT 1 FROM crm.preferencias_contacto
            WHERE cod_cliente = NEW.cod_cliente AND cod_canal = NEW.cod_canal_preferido AND NOT acepta) THEN
        RAISE EXCEPTION 'El cliente % rechazó el canal %: no puede ser su canal preferido', NEW.cod_cliente, NEW.cod_canal_preferido;
    END IF;
    IF NEW.estado = 'BLOQUEADO' AND NEW.fecha_bloqueo IS NULL THEN
        NEW.fecha_bloqueo := now();
    END IF;
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER tg_clientes_reglas
    BEFORE INSERT OR UPDATE ON crm.clientes
    FOR EACH ROW EXECUTE FUNCTION crm.fn_clientes_reglas();
-- Permisos que el dueño del módulo concede a otros módulos para sus FK (lectura y referencia, sin modificación)
GRANT SELECT, REFERENCES ON crm.campanias TO rol_m1_ventas;
GRANT SELECT, REFERENCES ON crm.clientes TO rol_m1_ventas;
GRANT SELECT, REFERENCES ON crm.direcciones_cliente TO rol_m1_ventas;
RESET ROLE;
Claves foráneas entre módulos: 06_fk_entre_modulos.sql
-- ERP Novatech · Sistemas de Información Integrados (UPAO 2026-20)
-- Motor: PostgreSQL (Supabase). Generado desde el modelo relacional del ERP.
-- 06 · FK ENTRE MÓDULOS
-- Ejecutar cuando los cinco estudiantes hayan creado sus tablas (scripts 01 a 05).
-- Cada bloque lo ejecuta el dueño de la tabla que contiene la FK.
-- M1 Pedidos y Ventas · Marisella Davalos Alfaro
SET ROLE rol_m1_ventas;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_opciones_entrega_almacenes_cod_almacen') THEN
    ALTER TABLE ventas.opciones_entrega ADD CONSTRAINT fk_opciones_entrega_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes (cod_almacen);
END IF; END $$;  -- VINCULA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_pedidos_clientes_cod_cliente') THEN
    ALTER TABLE ventas.pedidos ADD CONSTRAINT fk_pedidos_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes (cod_cliente);
END IF; END $$;  -- REALIZA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_pedidos_direcciones_cliente_cod_cliente_num_direccion') THEN
    ALTER TABLE ventas.pedidos ADD CONSTRAINT fk_pedidos_direcciones_cliente_cod_cliente_num_direccion FOREIGN KEY (cod_cliente, num_direccion) REFERENCES crm.direcciones_cliente (cod_cliente, num_direccion);
END IF; END $$;  -- SE ENTREGA EN
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_pedidos_almacenes_cod_almacen') THEN
    ALTER TABLE ventas.pedidos ADD CONSTRAINT fk_pedidos_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes (cod_almacen);
END IF; END $$;  -- DESPACHA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_pedidos_campanias_cod_campania') THEN
    ALTER TABLE ventas.pedidos ADD CONSTRAINT fk_pedidos_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias (cod_campania);
END IF; END $$;  -- ATRIBUYE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_detalle_pedido_productos_cod_producto') THEN
    ALTER TABLE ventas.detalle_pedido ADD CONSTRAINT fk_detalle_pedido_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- FIGURA EN
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_promocion_producto_productos_cod_producto') THEN
    ALTER TABLE ventas.promocion_producto ADD CONSTRAINT fk_promocion_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- ALCANZA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_promocion_categoria_categorias_cod_categoria') THEN
    ALTER TABLE ventas.promocion_categoria ADD CONSTRAINT fk_promocion_categoria_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias (cod_categoria);
END IF; END $$;  -- ABARCA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_cupon_producto_productos_cod_producto') THEN
    ALTER TABLE ventas.cupon_producto ADD CONSTRAINT fk_cupon_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- RESTRINGE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_cupon_categoria_categorias_cod_categoria') THEN
    ALTER TABLE ventas.cupon_categoria ADD CONSTRAINT fk_cupon_categoria_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias (cod_categoria);
END IF; END $$;  -- LIMITA
RESET ROLE;
-- M2 Inventario y Almacén · Gabriel Leyva Valqui
SET ROLE rol_m2_inventario;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_reservas_detalle_pedido_cod_pedido_num_linea_cod_producto') THEN
    ALTER TABLE inventario.reservas ADD CONSTRAINT fk_reservas_detalle_pedido_cod_pedido_num_linea_cod_producto FOREIGN KEY (cod_pedido, num_linea, cod_producto) REFERENCES ventas.detalle_pedido (cod_pedido, num_linea, cod_producto);
END IF; END $$;  -- RESERVA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_despachos_pedidos_cod_pedido') THEN
    ALTER TABLE inventario.despachos ADD CONSTRAINT fk_despachos_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido);
END IF; END $$;  -- SE DESPACHA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_recepciones_devolucion_detalle_devolucion_cod_devolucion_num') THEN
    ALTER TABLE inventario.recepciones_devolucion ADD CONSTRAINT fk_recepciones_devolucion_detalle_devolucion_cod_devolucion_num FOREIGN KEY (cod_devolucion, num_linea) REFERENCES ventas.detalle_devolucion (cod_devolucion, num_linea);
END IF; END $$;  -- RECIBE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_movimientos_inventario_detalle_recepcion_compra_cod_recepcio') THEN
    ALTER TABLE inventario.movimientos_inventario ADD CONSTRAINT fk_movimientos_inventario_detalle_recepcion_compra_cod_recepcio FOREIGN KEY (cod_recepcion_compra, num_linea_recepcion) REFERENCES compras.detalle_recepcion_compra (cod_recepcion, num_linea);
END IF; END $$;  -- INGRESA
RESET ROLE;
-- M3 Abastecimiento y Proveedores · Alejandro Valentino Rodriguez Gonzales
SET ROLE rol_m3_compras;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_ofertas_proveedor_productos_cod_producto') THEN
    ALTER TABLE compras.ofertas_proveedor ADD CONSTRAINT fk_ofertas_proveedor_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- ES OFERTADO
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_ordenes_compra_almacenes_cod_almacen') THEN
    ALTER TABLE compras.ordenes_compra ADD CONSTRAINT fk_ordenes_compra_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes (cod_almacen);
END IF; END $$;  -- RECIBE EN
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_lineas_compra_productos_cod_producto') THEN
    ALTER TABLE compras.lineas_compra ADD CONSTRAINT fk_lineas_compra_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- SE COMPRA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_solicitudes_reposicion_existencias_cod_producto_cod_almacen') THEN
    ALTER TABLE compras.solicitudes_reposicion ADD CONSTRAINT fk_solicitudes_reposicion_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias (cod_producto, cod_almacen);
END IF; END $$;  -- REPONE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_decisiones_aprobacion_usuarios_cod_usuario') THEN
    ALTER TABLE compras.decisiones_aprobacion ADD CONSTRAINT fk_decisiones_aprobacion_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario);
END IF; END $$;  -- DECIDE
RESET ROLE;
-- M4 Finanzas y Pagos · Piero Alcántara Rodriguez
SET ROLE rol_m4_finanzas;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_transacciones_pago_pedidos_cod_pedido') THEN
    ALTER TABLE finanzas.transacciones_pago ADD CONSTRAINT fk_transacciones_pago_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido);
END IF; END $$;  -- COBRA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_reembolsos_pedidos_cod_pedido') THEN
    ALTER TABLE finanzas.reembolsos ADD CONSTRAINT fk_reembolsos_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido);
END IF; END $$;  -- OBLIGA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_reembolsos_solicitudes_devolucion_cod_devolucion_cod_pedido') THEN
    ALTER TABLE finanzas.reembolsos ADD CONSTRAINT fk_reembolsos_solicitudes_devolucion_cod_devolucion_cod_pedido FOREIGN KEY (cod_devolucion, cod_pedido) REFERENCES ventas.solicitudes_devolucion (cod_devolucion, cod_pedido);
END IF; END $$;  -- SUSTENTA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_facturas_proveedor_proveedores_ruc') THEN
    ALTER TABLE finanzas.facturas_proveedor ADD CONSTRAINT fk_facturas_proveedor_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores (ruc);
END IF; END $$;  -- EMITE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_facturas_proveedor_ordenes_compra_cod_orden_ruc') THEN
    ALTER TABLE finanzas.facturas_proveedor ADD CONSTRAINT fk_facturas_proveedor_ordenes_compra_cod_orden_ruc FOREIGN KEY (cod_orden, ruc) REFERENCES compras.ordenes_compra (cod_orden, ruc);
END IF; END $$;  -- SE FACTURA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_detalle_factura_lineas_compra_cod_orden_num_linea_compra') THEN
    ALTER TABLE finanzas.detalle_factura ADD CONSTRAINT fk_detalle_factura_lineas_compra_cod_orden_num_linea_compra FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra (cod_orden, num_linea);
END IF; END $$;  -- ES FACTURADO
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_comprobantes_pedidos_cod_pedido') THEN
    ALTER TABLE finanzas.comprobantes ADD CONSTRAINT fk_comprobantes_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos (cod_pedido);
END IF; END $$;  -- SE EMITE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_detalle_comprobante_productos_cod_producto') THEN
    ALTER TABLE finanzas.detalle_comprobante ADD CONSTRAINT fk_detalle_comprobante_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- SE DESCRIBE
RESET ROLE;
-- M5 Clientes y CRM · Diego Jara Tirado
SET ROLE rol_m5_crm;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_tickets_pedidos_cod_pedido_cod_cliente') THEN
    ALTER TABLE crm.tickets ADD CONSTRAINT fk_tickets_pedidos_cod_pedido_cod_cliente FOREIGN KEY (cod_pedido, cod_cliente) REFERENCES ventas.pedidos (cod_pedido, cod_cliente);
END IF; END $$;  -- SE RECLAMA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_asignaciones_ticket_usuarios_cod_usuario') THEN
    ALTER TABLE crm.asignaciones_ticket ADD CONSTRAINT fk_asignaciones_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario);
END IF; END $$;  -- RECIBE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_seguimientos_ticket_usuarios_cod_usuario') THEN
    ALTER TABLE crm.seguimientos_ticket ADD CONSTRAINT fk_seguimientos_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario);
END IF; END $$;  -- ANOTA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_resoluciones_ticket_usuarios_cod_usuario') THEN
    ALTER TABLE crm.resoluciones_ticket ADD CONSTRAINT fk_resoluciones_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios (cod_usuario);
END IF; END $$;  -- REDACTA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_campanias_promociones_cod_promocion') THEN
    ALTER TABLE crm.campanias ADD CONSTRAINT fk_campanias_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones (cod_promocion);
END IF; END $$;  -- PROMOCIONA
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_campanias_cupones_codigo_cupon') THEN
    ALTER TABLE crm.campanias ADD CONSTRAINT fk_campanias_cupones_codigo_cupon FOREIGN KEY (codigo_cupon) REFERENCES ventas.cupones (codigo);
END IF; END $$;  -- OFRECE
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_campania_producto_productos_cod_producto') THEN
    ALTER TABLE crm.campania_producto ADD CONSTRAINT fk_campania_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos (cod_producto);
END IF; END $$;  -- DESTACA
RESET ROLE;
