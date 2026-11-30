-- ERP Novatech · Prototipo desplegado (Netlify + Supabase)
-- Agrega SOLO datos y una tabla de credenciales. No modifica ni borra registros existentes.
-- Todas las inserciones pasan por los triggers y restricciones del modelo del grupo.

-- 1. Credenciales de acceso (hash bcrypt; la contraseña nunca se guarda en claro)
CREATE TABLE IF NOT EXISTS seguridad.credenciales (
    cod_usuario      VARCHAR(20) PRIMARY KEY REFERENCES seguridad.usuarios (cod_usuario),
    hash_clave       TEXT NOT NULL,
    intentos_fallidos INTEGER NOT NULL DEFAULT 0,
    bloqueado_hasta  TIMESTAMPTZ,
    actualizado      TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMENT ON TABLE seguridad.credenciales IS 'Hash bcrypt de la contraseña y control de intentos (RNF-042).';
ALTER TABLE seguridad.credenciales ENABLE ROW LEVEL SECURITY;  -- sin políticas: invisible para la API pública de Supabase

-- 2. Roles funcionales que faltaban (los existentes se conservan)
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion) VALUES
 ('ROL-ADM', 'Administrador', 'Gestiona usuarios, permisos y supervisa el sistema'),
 ('ROL-ALM', 'Almacenero', 'Gestiona entradas, salidas, preparación y despacho'),
 ('ROL-COM', 'Personal de compras', 'Gestiona proveedores y órdenes de compra'),
 ('ROL-FIN', 'Personal financiero', 'Gestiona cobros, comprobantes y conciliación'),
 ('ROL-CRM', 'Atención al cliente', 'Gestiona clientes, consentimientos y tickets')
ON CONFLICT (cod_rol) DO NOTHING;

-- 3. Usuarios de demostración
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo) VALUES
 ('USR-004', 'Sofía', 'Paredes Lima', 'sofia.paredes@novatech.pe'),
 ('USR-005', 'Jorge', 'Alva Rojas', 'jorge.alva@novatech.pe'),
 ('USR-006', 'Patricia', 'Gómez León', 'patricia.gomez@novatech.pe'),
 ('USR-007', 'Renato', 'Cruz Díaz', 'renato.cruz@novatech.pe')
ON CONFLICT (cod_usuario) DO NOTHING;

INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol) VALUES
 ('USR-003', 'ROL-FIN'), ('USR-004', 'ROL-ADM'), ('USR-005', 'ROL-ALM'), ('USR-006', 'ROL-COM'), ('USR-007', 'ROL-CRM')
ON CONFLICT DO NOTHING;

-- Contraseña de demostración para todas las cuentas: Novatech2026
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave)
SELECT cod_usuario, '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS' FROM seguridad.usuarios
ON CONFLICT (cod_usuario) DO NOTHING;

-- 4. Catálogo: más productos (el stock inicial entra con movimientos, como exige el modelo)
INSERT INTO inventario.categorias (cod_categoria, nombre) VALUES ('CAT-PER', 'Periféricos'), ('CAT-MON', 'Monitores')
ON CONFLICT DO NOTHING;
INSERT INTO inventario.productos (cod_producto, sku, nombre, unidad_medida, precio_venta, cod_categoria) VALUES
 ('PRD-003', 'PER-TEC-MEC', 'Teclado mecánico', 'UND', 219.00, 'CAT-PER'),
 ('PRD-004', 'PER-MOU-ERG', 'Mouse ergonómico', 'UND', 89.00, 'CAT-PER'),
 ('PRD-005', 'MON-24-FHD', 'Monitor 24 pulgadas', 'UND', 689.00, 'CAT-MON')
ON CONFLICT DO NOTHING;
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico) VALUES
 ('PRD-003', 'ALM-TRU', 0), ('PRD-004', 'ALM-TRU', 0), ('PRD-005', 'ALM-TRU', 0), ('PRD-003', 'ALM-LIM', 0)
ON CONFLICT DO NOTHING;
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen)
SELECT v.* FROM (VALUES
 ('MOV-P0001', 'ENTRADA', 12, 'Carga inicial del prototipo', 'MANUAL', 'PRD-003', 'ALM-TRU'),
 ('MOV-P0002', 'ENTRADA', 8, 'Carga inicial del prototipo', 'MANUAL', 'PRD-005', 'ALM-TRU'),
 ('MOV-P0003', 'ENTRADA', 25, 'Carga inicial del prototipo', 'MANUAL', 'PRD-003', 'ALM-LIM')
) v(a,b,c,d,e,f,g)
WHERE NOT EXISTS (SELECT 1 FROM inventario.movimientos_inventario m WHERE m.cod_movimiento = v.a);

-- 5. Clientes
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, motivo_bloqueo, cod_canal_preferido) VALUES
 ('CLI-003', 'PERSONA_NATURAL', 'DNI', '71234598', 'Luis Paredes Soto', 'luis.paredes@mail.com', '987554210', 'BLOQUEADO', 'Pagos rechazados reiterados', 'CAN-MAIL'),
 ('CLI-004', 'PERSONA_NATURAL', 'DNI', '47851236', 'Rosa Medina Vargas', 'rosa.medina@mail.com', '949778812', 'ACTIVO', NULL, 'CAN-MAIL')
ON CONFLICT DO NOTHING;
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, es_principal) VALUES
 ('CLI-004', 1, 'Av. España', '1450', 'Trujillo', 'Trujillo', true)
ON CONFLICT DO NOTHING;

-- 6. Un pedido de la tienda virtual pendiente de pago (para el flujo de cobro)
INSERT INTO ventas.pedidos (cod_pedido, modalidad_entrega, estado_pedido, canal_origen, id_externo, subtotal, total, cod_cliente, num_direccion, cod_almacen)
VALUES ('PED-0003', 'DOMICILIO', 'PENDIENTE_PAGO', 'TIENDA_WEB', 'WEB-10293', 278.80, 278.80, 'CLI-004', 1, 'ALM-TRU')
ON CONFLICT DO NOTHING;
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cod_producto) VALUES
 ('PED-0003', 1, 1, 219.00, 'PRD-003'), ('PED-0003', 2, 2, 29.90, 'PRD-002')
ON CONFLICT DO NOTHING;

-- 7. Solicitudes de reposición generadas por la IA (el modelo es simulado en el prototipo)
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, motivo, cantidad_solicitada, cod_producto, cod_almacen) VALUES
 ('SOL-0002', 'Recomendación de IA: demanda prevista 52 u. en 14 días; stock 39; plazo del proveedor 5 días (modelo PRO-v1.3)', 30, 'PRD-001', 'ALM-TRU'),
 ('SOL-0003', 'Recomendación de IA: stock bajo el mínimo y demanda prevista 22 u. en 14 días (modelo PRO-v1.3)', 20, 'PRD-003', 'ALM-TRU'),
 ('SOL-0004', 'Manual: producto sin stock en Trujillo', 15, 'PRD-004', 'ALM-TRU')
ON CONFLICT DO NOTHING;
INSERT INTO compras.ofertas_proveedor (cod_oferta, precio_unitario, cantidad_minima, plazo_entrega_dias, cond_pago, fecha_inicio, fecha_fin, ruc, cod_producto) VALUES
 ('OFE-003', 135.00, 5, 10, 'Crédito 30 días', '2026-10-01', '2026-12-31', '20512345678', 'PRD-003'),
 ('OFE-004', 51.00, 5, 5, 'Crédito 30 días', '2026-10-01', '2026-12-31', '20512345678', 'PRD-004')
ON CONFLICT DO NOTHING;

-- 8. Movimientos bancarios nuevos por conciliar
INSERT INTO finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, resultado_validacion, cod_cuenta_bancaria)
VALUES ('IMP-0002', '2026-11-15', '2026-11-30', 'Válida', 'CTA-BCP-01') ON CONFLICT DO NOTHING;
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, cod_importacion) VALUES
 ('MBK-0003', '2026-11-29', 'Abono transferencia R. MEDINA', 278.80, 'INGRESO', 'TRF-55120', 'IMP-0002'),
 ('MBK-0004', '2026-11-29', 'Comisión mantenimiento de cuenta', 18.00, 'EGRESO', NULL, 'IMP-0002')
ON CONFLICT DO NOTHING;
