-- =====================================================================
-- ERP Novatech · Script de población de la base de datos (datos)
-- Sistemas de Información Integrados · UPAO 2026-20 · generado el 2026-11-30
-- INSERT de todos los registros de la base desplegada, en orden de dependencias.
--
-- Los triggers del modelo validan cada fila y calculan valores derivados; para
-- cargar una copia exacta se desactivan durante la carga (requiere superusuario):
SET session_replication_role = replica;
-- Para poblar respetando todas las reglas, usar en su lugar
-- 03_procedimiento_poblacion.sql (CALL poblacion.sp_poblar_novatech).
-- Las contraseñas de los usuarios de demostración están guardadas como hash bcrypt.
-- =====================================================================
--
-- PostgreSQL database dump
--



-- Dumped from database version 17.11
-- Dumped by pg_dump version 18.4

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = on;

--
-- Data for Name: proveedores; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.proveedores (ruc, razon_social, estado, nombre_contacto, correo, telefono, calle, numero, distrito, ciudad, cond_pago, cond_entrega) VALUES ('20512345678', 'Distribuidora TecnoSur S.A.C.', 'ACTIVO', 'Jorge Paredes', 'ventas@tecnosur.pe', '014567890', 'Av. Argentina', '2100', 'Lima', 'Lima', 'Crédito 30 días', 'Entrega en almacén');
INSERT INTO compras.proveedores (ruc, razon_social, estado, nombre_contacto, correo, telefono, calle, numero, distrito, ciudad, cond_pago, cond_entrega) VALUES ('20598765432', 'Importaciones Andinas E.I.R.L.', 'ACTIVO', 'Lucía Torres', 'compras@andinas.pe', '044223344', 'Av. España', '1450', 'Trujillo', 'Trujillo', 'Contado', 'Recojo en local');


--
-- Data for Name: categorias; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.categorias (cod_categoria, nombre, descripcion, estado) VALUES ('CAT-AUD', 'Audio', NULL, 'ACTIVO');
INSERT INTO inventario.categorias (cod_categoria, nombre, descripcion, estado) VALUES ('CAT-ACC', 'Accesorios', NULL, 'ACTIVO');
INSERT INTO inventario.categorias (cod_categoria, nombre, descripcion, estado) VALUES ('CAT-PER', 'Periféricos', NULL, 'ACTIVO');
INSERT INTO inventario.categorias (cod_categoria, nombre, descripcion, estado) VALUES ('CAT-MON', 'Monitores', NULL, 'ACTIVO');
INSERT INTO inventario.categorias (cod_categoria, nombre, descripcion, estado) VALUES ('CAT-0001', 'Almacenamiento', 'Discos y memorias', 'ACTIVO');


--
-- Data for Name: productos; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-001', 'AUD-BT-500', 'Audífonos Bluetooth 500', NULL, 'UND', 189.90, 'ACTIVO', 'CAT-AUD');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-002', 'ACC-CBL-USBC', 'Cable USB-C 1 m', NULL, 'UND', 29.90, 'ACTIVO', 'CAT-ACC');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-003', 'PER-TEC-MEC', 'Teclado mecánico', NULL, 'UND', 219.00, 'ACTIVO', 'CAT-PER');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-004', 'PER-MOU-ERG', 'Mouse ergonómico', NULL, 'UND', 89.00, 'ACTIVO', 'CAT-PER');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-005', 'MON-24-FHD', 'Monitor 24 pulgadas', NULL, 'UND', 689.00, 'ACTIVO', 'CAT-MON');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-006', 'ALM-SSD-1TB', 'SSD NVMe 1 TB', NULL, 'UND', 349.00, 'ACTIVO', 'CAT-0001');
INSERT INTO inventario.productos (cod_producto, sku, nombre, descripcion, unidad_medida, precio_venta, estado, cod_categoria) VALUES ('PRD-007', 'PER-CAM-FHD', 'Webcam Full HD', 'Cámara 1080p con micrófono', 'UND', 159.90, 'ACTIVO', 'CAT-PER');


--
-- Data for Name: ofertas_proveedor; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.ofertas_proveedor (cod_oferta, precio_unitario, cantidad_minima, plazo_entrega_dias, cond_pago, estado, fecha_inicio, fecha_fin, ruc, cod_producto) VALUES ('OFE-001', 110.00, 10, 5, 'Crédito 30 días', 'ACTIVO', '2026-10-01', '2026-12-31', '20512345678', 'PRD-001');
INSERT INTO compras.ofertas_proveedor (cod_oferta, precio_unitario, cantidad_minima, plazo_entrega_dias, cond_pago, estado, fecha_inicio, fecha_fin, ruc, cod_producto) VALUES ('OFE-002', 108.50, 5, 7, 'Contado', 'ACTIVO', '2026-10-01', '2026-12-31', '20598765432', 'PRD-001');
INSERT INTO compras.ofertas_proveedor (cod_oferta, precio_unitario, cantidad_minima, plazo_entrega_dias, cond_pago, estado, fecha_inicio, fecha_fin, ruc, cod_producto) VALUES ('OFE-003', 135.00, 5, 10, 'Crédito 30 días', 'ACTIVO', '2026-10-01', '2026-12-31', '20512345678', 'PRD-003');
INSERT INTO compras.ofertas_proveedor (cod_oferta, precio_unitario, cantidad_minima, plazo_entrega_dias, cond_pago, estado, fecha_inicio, fecha_fin, ruc, cod_producto) VALUES ('OFE-004', 51.00, 5, 5, 'Crédito 30 días', 'ACTIVO', '2026-10-01', '2026-12-31', '20512345678', 'PRD-004');


--
-- Data for Name: umbrales_aprobacion; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.umbrales_aprobacion (cod_umbral, importe, fecha_vigencia) VALUES ('UMB-001', 2000.00, '2026-10-01');


--
-- Data for Name: almacenes; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.almacenes (cod_almacen, nombre, estado, es_punto_retiro, calle, numero, distrito, ciudad, referencia, horario_retiro, instrucciones_retiro) VALUES ('ALM-TRU', 'Almacén Central Trujillo', 'ACTIVO', true, 'Av. España', '1450', 'Trujillo', 'Trujillo', NULL, 'Lun-Sáb 9:00-18:00', NULL);
INSERT INTO inventario.almacenes (cod_almacen, nombre, estado, es_punto_retiro, calle, numero, distrito, ciudad, referencia, horario_retiro, instrucciones_retiro) VALUES ('ALM-LIM', 'Almacén Lima Norte', 'ACTIVO', false, 'Av. Naranjal', '320', 'Los Olivos', 'Lima', NULL, NULL, NULL);


--
-- Data for Name: ordenes_compra; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0002', '2026-11-01 09:30:00', '2026-11-20', 'Contado', 542.50, 'BORRADOR', NULL, NULL, NULL, NULL, '20598765432', 'ALM-LIM', NULL);
INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0001', '2026-11-01 09:00:00', '2026-11-10', 'Crédito 30 días', 2200.00, 'PARCIALMENTE_RECIBIDA', '2026-11-01 12:00:00', 'Correo OC-0001 a TecnoSur', NULL, NULL, '20512345678', 'ALM-LIM', 'UMB-001');
INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0004', '2026-11-30 19:32:00.511464', '2026-12-05', 'Crédito 30 días', 765.00, 'CERRADA', '2026-11-30 19:32:03.363655', 'Correo a ventas@tecnosur', NULL, NULL, '20512345678', 'ALM-TRU', 'UMB-001');
INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0003', '2026-11-30 18:49:20.976082', '2026-12-10', 'Crédito 30 días', 3300.00, 'PARCIALMENTE_RECIBIDA', '2026-11-30 19:36:54.973217', 'Correo a ventas@tecnosur.pe del 30/11', NULL, NULL, '20512345678', 'ALM-TRU', 'UMB-001');
INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0005', '2026-11-30 19:53:02.460388', '2026-12-12', 'Contado', 868.00, 'LISTA_ENVIO', NULL, NULL, NULL, NULL, '20598765432', 'ALM-LIM', 'UMB-001');
INSERT INTO compras.ordenes_compra (cod_orden, fecha, entrega_prevista, cond_pago, importe_total, estado, fecha_envio, referencia_envio, fecha_cancelacion, motivo_cancelacion, ruc, cod_almacen, cod_umbral) VALUES ('OC-0006', '2026-11-30 21:03:17.126448', '2026-12-07', 'Crédito 30 días', 1100.00, 'BORRADOR', NULL, NULL, NULL, NULL, '20512345678', 'ALM-TRU', NULL);


--
-- Data for Name: lineas_compra; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0002', 1, 5, 108.50, 0, 'PRD-001', 'OFE-002');
INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0001', 1, 20, 110.00, 19, 'PRD-001', 'OFE-001');
INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0004', 1, 15, 51.00, 12, 'PRD-004', 'OFE-004');
INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0003', 1, 30, 110.00, 28, 'PRD-001', 'OFE-001');
INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0005', 1, 8, 108.50, 0, 'PRD-001', 'OFE-002');
INSERT INTO compras.lineas_compra (cod_orden, num_linea, cantidad, precio_unitario, cantidad_recibida_conforme, cod_producto, cod_oferta) VALUES ('OC-0006', 1, 10, 110.00, 0, 'PRD-001', 'OFE-001');


--
-- Data for Name: existencias; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-002', 'ALM-LIM', 20, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-001', 'ALM-LIM', 34, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-006', 'ALM-LIM', 0, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-007', 'ALM-LIM', 0, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-003', 'ALM-LIM', 20, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-005', 'ALM-TRU', 7, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-002', 'ALM-TRU', 86, 0, 3);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-001', 'ALM-TRU', 60, 0, 3);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-006', 'ALM-TRU', 11, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-003', 'ALM-TRU', 8, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-004', 'ALM-TRU', 20, 0, 0);
INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico, stock_reserva_temporal, stock_reserva_confirmada) VALUES ('PRD-007', 'ALM-TRU', 7, 0, 2);


--
-- Data for Name: solicitudes_reposicion; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0001', '2026-11-01 08:00:00', 'Stock bajo el punto de reorden', 'PARCIALMENTE_ATENDIDA', NULL, 20, 20, 19, 'PRD-001', 'ALM-LIM');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0002', '2026-11-30 18:36:11.490227', 'Recomendación de IA: demanda prevista 52 u. en 14 días; stock 39; plazo del proveedor 5 días (modelo PRO-v1.3)', 'PENDIENTE', NULL, 30, 0, 0, 'PRD-001', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0003', '2026-11-30 18:36:11.490227', 'Recomendación de IA: stock bajo el mínimo y demanda prevista 22 u. en 14 días (modelo PRO-v1.3)', 'PENDIENTE', NULL, 20, 0, 0, 'PRD-003', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0004', '2026-11-30 18:36:11.490227', 'Manual: producto sin stock en Trujillo', 'PENDIENTE', NULL, 15, 0, 0, 'PRD-004', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0005', '2026-11-30 19:31:59.597796', 'Manual: Mouse sin stock en Trujillo', 'PARCIALMENTE_ATENDIDA', NULL, 15, 15, 12, 'PRD-004', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0006', '2026-11-30 19:53:39.700264', 'Recomendación de IA: Demanda prevista 313.6 u. en 4 semanas + mínimo 50 − disponible 95 − en compra 0 − ya solicitado 0 = 269 u. (modelo RSK-v1.2 sobre PRO-v1.4)', 'PENDIENTE', NULL, 269, 0, 0, 'PRD-002', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0007', '2026-11-30 19:53:39.700264', 'Recomendación de IA: Demanda prevista 83.6 u. en 4 semanas + mínimo 15 − disponible 17 − en compra 0 − ya solicitado 20 = 62 u. (modelo RSK-v1.2 sobre PRO-v1.4)', 'PENDIENTE', NULL, 62, 0, 0, 'PRD-003', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0008', '2026-11-30 19:53:39.700264', 'Recomendación de IA: Demanda prevista 50.4 u. en 4 semanas + mínimo 10 − disponible 12 − en compra 0 − ya solicitado 15 = 34 u. (modelo RSK-v1.2 sobre PRO-v1.4)', 'PENDIENTE', NULL, 34, 0, 0, 'PRD-004', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0009', '2026-11-30 19:53:39.700264', 'Recomendación de IA: Demanda prevista 0.4 u. en 4 semanas + mínimo 10 − disponible 0 − en compra 0 − ya solicitado 0 = 11 u. (modelo RSK-v1.2 sobre PRO-v1.4)', 'DESCARTADA', 'Generada por un error del modelo en pruebas: producto sin historial de ventas', 11, 0, 0, 'PRD-006', 'ALM-TRU');
INSERT INTO compras.solicitudes_reposicion (cod_solicitud, fecha, motivo, estado, motivo_descarte, cantidad_solicitada, cantidad_comprometida, cantidad_recibida, cod_producto, cod_almacen) VALUES ('SOL-0010', '2026-11-30 19:53:39.700264', 'Recomendación de IA: Demanda prevista 0.4 u. en 4 semanas + mínimo 10 − disponible 0 − en compra 0 − ya solicitado 0 = 11 u. (modelo RSK-v1.2 sobre PRO-v1.4)', 'DESCARTADA', 'Generada por un error del modelo en pruebas: producto sin historial de ventas', 11, 0, 0, 'PRD-007', 'ALM-TRU');


--
-- Data for Name: asignaciones_reposicion; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.asignaciones_reposicion (cod_orden, num_linea_compra, cod_solicitud, cantidad_comprometida) VALUES ('OC-0001', 1, 'SOL-0001', 20);
INSERT INTO compras.asignaciones_reposicion (cod_orden, num_linea_compra, cod_solicitud, cantidad_comprometida) VALUES ('OC-0004', 1, 'SOL-0005', 15);


--
-- Data for Name: usuarios; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-001', 'Ana', 'Quispe Torres', 'ana.quispe@novatech.pe', 'ACTIVO', '2026-11-02 04:37:15.975734');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-002', 'Luis', 'Mendoza Ríos', 'luis.mendoza@novatech.pe', 'ACTIVO', '2026-11-02 04:37:15.975734');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-003', 'Carla', 'Vega Salas', 'carla.vega@novatech.pe', 'ACTIVO', '2026-11-02 04:37:15.975734');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-004', 'Sofía', 'Paredes Lima', 'sofia.paredes@novatech.pe', 'ACTIVO', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-005', 'Jorge', 'Alva Rojas', 'jorge.alva@novatech.pe', 'ACTIVO', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-006', 'Patricia', 'Gómez León', 'patricia.gomez@novatech.pe', 'ACTIVO', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-007', 'Renato', 'Cruz Díaz', 'renato.cruz@novatech.pe', 'ACTIVO', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuarios (cod_usuario, nombres, apellidos, correo, estado, fecha_creacion) VALUES ('USR-008', 'Lucía', 'Torres Vela', 'lucia.torres@novatech.pe', 'ACTIVO', '2026-11-30 19:17:00.186847');


--
-- Data for Name: decisiones_aprobacion; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.decisiones_aprobacion (cod_decision, fecha, resultado, motivo, cod_orden, cod_usuario) VALUES ('DEC-0001', '2026-11-01 11:00:00', 'APROBADA', NULL, 'OC-0001', 'USR-002');
INSERT INTO compras.decisiones_aprobacion (cod_decision, fecha, resultado, motivo, cod_orden, cod_usuario) VALUES ('DEC-0002', '2026-11-30 18:49:23.62965', 'APROBADA', 'Stock crítico para campaña', 'OC-0003', 'USR-006');


--
-- Data for Name: recepciones_compra; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.recepciones_compra (cod_recepcion, fecha, cod_orden) VALUES ('REC-0001', '2026-11-06 10:00:00', 'OC-0001');
INSERT INTO compras.recepciones_compra (cod_recepcion, fecha, cod_orden) VALUES ('REC-0002', '2026-11-30 19:32:05.174525', 'OC-0004');
INSERT INTO compras.recepciones_compra (cod_recepcion, fecha, cod_orden) VALUES ('REC-0003', '2026-11-30 19:37:06.896414', 'OC-0003');


--
-- Data for Name: detalle_recepcion_compra; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.detalle_recepcion_compra (cod_recepcion, num_linea, cantidad_recibida, cantidad_conforme, cantidad_defectuosa, cod_orden, num_linea_compra) VALUES ('REC-0001', 1, 20, 19, 1, 'OC-0001', 1);
INSERT INTO compras.detalle_recepcion_compra (cod_recepcion, num_linea, cantidad_recibida, cantidad_conforme, cantidad_defectuosa, cod_orden, num_linea_compra) VALUES ('REC-0002', 1, 15, 12, 3, 'OC-0004', 1);
INSERT INTO compras.detalle_recepcion_compra (cod_recepcion, num_linea, cantidad_recibida, cantidad_conforme, cantidad_defectuosa, cod_orden, num_linea_compra) VALUES ('REC-0003', 1, 30, 28, 2, 'OC-0003', 1);


--
-- Data for Name: incidencias_recepcion; Type: TABLE DATA; Schema: compras; Owner: -
--

INSERT INTO compras.incidencias_recepcion (cod_incidencia, descripcion, fecha, cod_recepcion, num_linea_recepcion) VALUES ('INC-0001', 'Una unidad con la caja dañada.', '2026-11-02 04:37:15.975734', 'REC-0001', 1);
INSERT INTO compras.incidencias_recepcion (cod_incidencia, descripcion, fecha, cod_recepcion, num_linea_recepcion) VALUES ('INC-0002', '3 unidades con la caja abierta y el cable dañado', '2026-11-30 19:32:05.174525', 'REC-0002', 1);
INSERT INTO compras.incidencias_recepcion (cod_incidencia, descripcion, fecha, cod_recepcion, num_linea_recepcion) VALUES ('INC-0003', 'Dos audífonos con el estuche roto', '2026-11-30 19:37:06.896414', 'REC-0003', 1);


--
-- Data for Name: canales_comunicacion; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.canales_comunicacion (cod_canal, nombre, estado) VALUES ('CAN-MAIL', 'Correo', 'ACTIVO');
INSERT INTO crm.canales_comunicacion (cod_canal, nombre, estado) VALUES ('CAN-WSP', 'WhatsApp', 'ACTIVO');
INSERT INTO crm.canales_comunicacion (cod_canal, nombre, estado) VALUES ('CAN-SMS', 'SMS', 'ACTIVO');


--
-- Data for Name: cupones; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.cupones (codigo, acumulable, estado, tipo_beneficio, valor_beneficio, fecha_hora_inicio, fecha_hora_fin, limite_total, limite_por_cliente, usos_contabilizados, monto_minimo) VALUES ('BIENVENIDA15', true, 'ACTIVO', 'IMPORTE_FIJO', 15.00, '2026-11-01 00:00:00', '2026-12-31 23:59:00', 500, 1, 2, NULL);
INSERT INTO ventas.cupones (codigo, acumulable, estado, tipo_beneficio, valor_beneficio, fecha_hora_inicio, fecha_hora_fin, limite_total, limite_por_cliente, usos_contabilizados, monto_minimo) VALUES ('NAVIDAD25', false, 'ACTIVO', 'PORCENTUAL', 10.00, '2026-12-01 00:00:00', '2026-12-26 23:59:00', 200, 1, 0, NULL);


--
-- Data for Name: promociones; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.promociones (cod_promocion, nombre, descripcion, prioridad, acumulable, estado, tipo_beneficio, valor_beneficio, fecha_hora_inicio, fecha_hora_fin, monto_minimo, cantidad_minima) VALUES ('PRM-001', 'Semana del audio', NULL, 1, true, 'ACTIVA', 'PORCENTUAL', 10.00, '2026-11-01 00:00:00', '2026-11-08 23:59:00', NULL, NULL);
INSERT INTO ventas.promociones (cod_promocion, nombre, descripcion, prioridad, acumulable, estado, tipo_beneficio, valor_beneficio, fecha_hora_inicio, fecha_hora_fin, monto_minimo, cantidad_minima) VALUES ('PRO-0001', 'Semana del periférico', NULL, 1, true, 'ACTIVA', 'PORCENTUAL', 10.00, '2026-11-30 00:00:00', '2026-12-20 23:59:00', NULL, NULL);


--
-- Data for Name: campanias; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.campanias (cod_campania, nombre, objetivo, contenido, estado, fecha_inicio, fecha_fin, fecha_cancelacion, motivo_cancelacion, cod_canal, cod_promocion, codigo_cupon) VALUES ('CMP-001', 'Lanzamiento audio noviembre', 'Impulsar la categoría Audio', NULL, 'EN_EJECUCION', '2026-11-01 00:00:00', '2026-11-08 00:00:00', NULL, NULL, 'CAN-WSP', 'PRM-001', NULL);
INSERT INTO crm.campanias (cod_campania, nombre, objetivo, contenido, estado, fecha_inicio, fecha_fin, fecha_cancelacion, motivo_cancelacion, cod_canal, cod_promocion, codigo_cupon) VALUES ('CAM-0001', 'Navidad periféricos', 'Impulsar teclados y mouse en diciembre', '10 % en periféricos con NAVIDAD25', 'FINALIZADA', '2026-11-30 00:00:00', '2026-12-25 00:00:00', NULL, NULL, 'CAN-MAIL', NULL, 'NAVIDAD25');


--
-- Data for Name: clientes; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-001', 'PERSONA_NATURAL', 'DNI', '45871236', 'María Fernández Ruiz', 'maria.fernandez@mail.com', '949112233', 'ACTIVO', NULL, NULL, 'CAN-WSP');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-002', 'EMPRESA', 'RUC', '20481234567', 'Comercial Andina S.A.C.', 'compras@andina.pe', '044223344', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-003', 'PERSONA_NATURAL', 'DNI', '71234598', 'Luis Paredes Soto', 'luis.paredes@mail.com', '987554210', 'BLOQUEADO', '2026-11-30 18:36:11.490227', 'Pagos rechazados reiterados', 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-004', 'PERSONA_NATURAL', 'DNI', '47851236', 'Rosa Medina Vargas', 'rosa.medina@mail.com', '949778812', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-005', 'PERSONA_NATURAL', 'DNI', '41237788', 'Jorge Ríos Castro', 'jrios@mail.com', '987111222', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-006', 'PERSONA_NATURAL', 'DNI', '70112233', 'Carmen Salas Ruiz', 'carmen.salas@mail.com', '955100200', 'ACTIVO', NULL, NULL, NULL);
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-007', 'PERSONA_NATURAL', 'DNI', '70998877', 'Diego Salas Mori', 'diego.salas@mail.com', NULL, 'ACTIVO', NULL, NULL, NULL);
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-008', 'PERSONA_NATURAL', 'DNI', '72521861', 'Cliente de la tienda web', 'cliente1861@mail.com', '955000111', 'ACTIVO', NULL, NULL, NULL);
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-009', 'PERSONA_NATURAL', 'DNI', '62724351', 'Olga Torres Núñez', 'olga.torres4351@mail.com', '914486445', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-010', 'PERSONA_NATURAL', 'DNI', '63198931', 'Teresa Espinoza Alva', 'teresa.espinoza8931@mail.com', '923131074', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-011', 'PERSONA_NATURAL', 'DNI', '60212336', 'Javier Jiménez García', 'javier.jimenez2336@mail.com', '985561391', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-012', 'PERSONA_NATURAL', 'DNI', '66950702', 'Teresa Huamán Mendoza', 'teresa.huaman0702@mail.com', '960504942', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-013', 'PERSONA_NATURAL', 'DNI', '66990055', 'Karina Ortiz Ibáñez', 'karina.ortiz0055@mail.com', '982168506', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-014', 'PERSONA_NATURAL', 'DNI', '66623969', 'Bruno García García', 'bruno.garcia3969@mail.com', '985778982', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-015', 'PERSONA_NATURAL', 'DNI', '68732559', 'Víctor Mendoza Ortiz', 'victor.mendoza2559@mail.com', '975800130', 'ACTIVO', NULL, NULL, 'CAN-MAIL');
INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, estado, fecha_bloqueo, motivo_bloqueo, cod_canal_preferido) VALUES ('CLI-016', 'PERSONA_NATURAL', 'DNI', '65725003', 'Bruno Salazar Núñez', 'bruno.salazar5003@mail.com', '929408544', 'ACTIVO', NULL, NULL, 'CAN-MAIL');


--
-- Data for Name: direcciones_cliente; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-001', 1, 'Jr. Pizarro', '512', 'Trujillo', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-004', 1, 'Av. España', '1450', 'Trujillo', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-006', 1, 'Av. Larco 1200, Trujillo', 's/n', 'Trujillo', 'Trujillo', NULL, false, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-008', 1, 'Av. Larco 845, Trujillo', 's/n', 'Trujillo', 'Trujillo', NULL, false, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-009', 1, 'Av. Húsares de Junín', '838', 'Huanchaco', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-010', 1, 'Av. Húsares de Junín', '119', 'Víctor Larco', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-011', 1, 'Av. Larco', '1514', 'El Porvenir', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-012', 1, 'Av. Mansiche', '1417', 'Víctor Larco', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-013', 1, 'Av. América Norte', '1791', 'La Esperanza', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-014', 1, 'Av. España', '1102', 'La Esperanza', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-015', 1, 'Jr. Orbegoso', '142', 'Trujillo', 'Trujillo', NULL, true, 'ACTIVA');
INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, referencia, es_principal, estado) VALUES ('CLI-016', 1, 'Av. América Norte', '986', 'Trujillo', 'Trujillo', NULL, true, 'ACTIVA');


--
-- Data for Name: opciones_entrega; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.opciones_entrega (cod_opcion, nombre, modalidad, zona_cobertura, importe, monto_min_gratuidad, estado, cod_almacen) VALUES ('OPC-DOM-TRU', 'Delivery Trujillo', 'DOMICILIO', 'Trujillo urbano', 10.00, 200.00, 'ACTIVO', NULL);
INSERT INTO ventas.opciones_entrega (cod_opcion, nombre, modalidad, zona_cobertura, importe, monto_min_gratuidad, estado, cod_almacen) VALUES ('OPC-RET-TRU', 'Retiro en almacén Trujillo', 'RETIRO', 'Trujillo', 0.00, NULL, 'ACTIVO', 'ALM-TRU');


--
-- Data for Name: pedidos; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0002', '2026-11-01 16:30:00', 'RETIRO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'INTERNO', NULL, 59.80, 0.00, 0.00, 9.12, 59.80, NULL, NULL, 'CLI-002', NULL, 'OPC-RET-TRU', 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0001', '2026-11-01 12:00:00', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, NULL, '2026-11-03 15:00:00', 'Recibido por la titular', 'TIENDA_WEB', 'WEB-88231', 189.90, 33.99, 10.00, 25.31, 165.91, NULL, NULL, 'CLI-001', 1, 'OPC-DOM-TRU', 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0003', '2026-11-30 18:36:11.490227', 'DOMICILIO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-10293', 278.80, 0.00, 0.00, 0.00, 278.80, NULL, NULL, 'CLI-004', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0005', '2026-11-30 19:52:42.515709', 'RETIRO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'INTERNO', NULL, 467.90, 46.79, 0.00, 0.00, 421.11, NULL, NULL, 'CLI-002', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0004', '2026-11-30 18:48:07.724327', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-30 18:49:04.674424', '2026-11-30 19:52:49.107511', 'Recibió Rosa Medina, DNI verificado', 'INTERNO', NULL, 408.90, 15.00, 0.00, 0.00, 393.90, NULL, NULL, 'CLI-004', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0006', '2026-11-30 19:53:23.96939', 'DOMICILIO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-1796068403391', 249.70, 0.00, 0.00, 0.00, 249.70, NULL, NULL, 'CLI-006', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0007', '2026-11-30 21:01:30.269008', 'RETIRO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-PROD-1796072489699', 219.00, 0.00, 0.00, 0.00, 219.00, NULL, NULL, 'CLI-007', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0008', '2026-11-30 21:02:03.788437', 'DOMICILIO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-521861', 249.70, 0.00, 0.00, 0.00, 249.70, NULL, NULL, 'CLI-008', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0010', '2026-11-03 16:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-04 16:11:44.52928', '2026-11-06 16:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 1864.80, 0.00, 0.00, 0.00, 1864.80, NULL, NULL, 'CLI-014', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0011', '2026-11-24 13:11:44.52928', 'RETIRO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0011', 89.70, 0.00, 0.00, 0.00, 89.70, NULL, NULL, 'CLI-004', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0009', '2026-10-13 16:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-10-14 16:11:44.52928', '2026-10-16 16:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0009', 1444.70, 0.00, 0.00, 0.00, 1444.70, NULL, NULL, 'CLI-001', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0012', '2026-09-25 16:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-09-26 16:11:44.52928', '2026-09-28 16:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0012', 716.90, 0.00, 0.00, 0.00, 716.90, NULL, NULL, 'CLI-005', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0013', '2026-09-08 13:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-09-09 13:11:44.52928', '2026-09-11 13:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0013', 1038.70, 0.00, 0.00, 0.00, 1038.70, NULL, NULL, 'CLI-010', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0014', '2026-10-28 18:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-10-29 18:11:44.52928', '2026-10-31 18:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 747.40, 0.00, 0.00, 0.00, 747.40, NULL, NULL, 'CLI-012', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0015', '2026-11-05 19:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-06 19:11:44.52928', '2026-11-08 19:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 319.80, 0.00, 0.00, 0.00, 319.80, NULL, NULL, 'CLI-006', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0016', '2026-10-21 17:11:44.52928', 'DOMICILIO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0016', 2354.80, 0.00, 0.00, 0.00, 2354.80, NULL, NULL, 'CLI-010', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0017', '2026-11-26 20:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-27 20:11:44.52928', '2026-11-29 20:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 747.70, 0.00, 0.00, 0.00, 747.70, NULL, NULL, 'CLI-014', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0018', '2026-11-18 18:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-19 18:11:44.52928', '2026-11-21 18:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 1455.80, 0.00, 0.00, 0.00, 1455.80, NULL, NULL, 'CLI-008', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0019', '2026-10-17 20:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-10-18 20:11:44.52928', '2026-10-20 20:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0019', 568.70, 0.00, 0.00, 0.00, 568.70, NULL, NULL, 'CLI-008', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0020', '2026-10-07 17:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-10-08 17:11:44.52928', '2026-10-10 17:11:44.52928', 'Recibido por el titular', 'INTERNO', NULL, 778.70, 0.00, 0.00, 0.00, 778.70, NULL, NULL, 'CLI-009', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0021', '2026-09-07 16:11:44.52928', 'RETIRO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0021', 467.90, 0.00, 0.00, 0.00, 467.90, NULL, NULL, 'CLI-007', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0022', '2026-10-05 20:11:44.52928', 'DOMICILIO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0022', 736.50, 0.00, 0.00, 0.00, 736.50, NULL, NULL, 'CLI-010', 1, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0023', '2026-09-04 12:11:44.52928', 'RETIRO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0023', 267.00, 0.00, 0.00, 0.00, 267.00, NULL, NULL, 'CLI-007', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0024', '2026-11-05 19:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-06 19:11:44.52928', '2026-11-08 19:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0024', 438.00, 0.00, 0.00, 0.00, 438.00, NULL, NULL, 'CLI-008', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0025', '2026-10-31 13:11:44.52928', 'RETIRO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0025', 378.90, 0.00, 0.00, 0.00, 378.90, NULL, NULL, 'CLI-007', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0026', '2026-11-08 21:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-09 21:11:44.52928', '2026-11-11 21:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0026', 1378.00, 0.00, 0.00, 0.00, 1378.00, NULL, NULL, 'CLI-012', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0027', '2026-10-07 21:11:44.52928', 'RETIRO', 'CONFIRMADO', 'PAGADO', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0027', 979.20, 0.00, 0.00, 0.00, 979.20, NULL, NULL, 'CLI-012', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0028', '2026-11-09 15:11:44.52928', 'RETIRO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-10 15:11:44.52928', '2026-11-12 15:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0028', 426.90, 0.00, 0.00, 0.00, 426.90, NULL, NULL, 'CLI-001', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0029', '2026-10-06 20:11:44.52928', 'RETIRO', 'DESPACHADO', 'PAGADO', NULL, '2026-10-07 20:11:44.52928', NULL, NULL, 'TIENDA_WEB', 'WEB-P0029', 698.00, 0.00, 0.00, 0.00, 698.00, NULL, NULL, 'CLI-008', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0030', '2026-10-10 13:11:44.52928', 'RETIRO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'INTERNO', NULL, 727.90, 0.00, 0.00, 0.00, 727.90, NULL, NULL, 'CLI-005', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0031', '2026-09-04 13:11:44.52928', 'RETIRO', 'PENDIENTE_PAGO', 'PENDIENTE', NULL, NULL, NULL, NULL, 'INTERNO', NULL, 89.00, 0.00, 0.00, 0.00, 89.00, NULL, NULL, 'CLI-005', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0032', '2026-09-14 20:11:44.52928', 'RETIRO', 'BORRADOR', 'PENDIENTE', NULL, NULL, NULL, NULL, 'TIENDA_WEB', 'WEB-P0032', 747.40, 0.00, 0.00, 0.00, 747.40, NULL, NULL, 'CLI-006', NULL, NULL, 'ALM-TRU', NULL);
INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, estado_pedido, estado_pago, observaciones, fecha_embalaje, fecha_entrega, referencia_entrega, canal_origen, id_externo, subtotal, descuento_total, costo_entrega, impuestos, total, fecha_cancelacion, motivo_cancelacion, cod_cliente, num_direccion, cod_opcion, cod_almacen, cod_campania) VALUES ('PED-0033', '2026-11-16 13:11:44.52928', 'DOMICILIO', 'ENTREGADO', 'PAGADO', NULL, '2026-11-17 13:11:44.52928', '2026-11-19 13:11:44.52928', 'Recibido por el titular', 'TIENDA_WEB', 'WEB-P0033', 1065.80, 0.00, 0.00, 0.00, 1065.80, NULL, NULL, 'CLI-004', 1, NULL, 'ALM-TRU', NULL);


--
-- Data for Name: tickets; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.tickets (cod_ticket, tipo, canal_origen, prioridad, estado, fecha_creacion, fecha_ultima_actualizacion, fecha_cierre, asunto, descripcion, cod_cliente, cod_pedido) VALUES ('TCK-0001', 'CONSULTA', 'WhatsApp', 'MEDIA', 'EN_ESPERA', '2026-11-02 11:00:00', '2026-11-02 11:30:00', NULL, 'Fecha de entrega', 'La clienta consulta cuándo llega su pedido.', 'CLI-001', 'PED-0001');
INSERT INTO crm.tickets (cod_ticket, tipo, canal_origen, prioridad, estado, fecha_creacion, fecha_ultima_actualizacion, fecha_cierre, asunto, descripcion, cod_cliente, cod_pedido) VALUES ('TCK-0002', 'CONSULTA', 'WhatsApp', 'MEDIA', 'RESUELTO', '2026-11-30 18:49:58.424272', '2026-11-30 19:53:15.937156', NULL, 'Consulta por entrega', 'La clienta pregunta cuándo llega su pedido.', 'CLI-004', 'PED-0004');


--
-- Data for Name: asignaciones_ticket; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.asignaciones_ticket (cod_ticket, num_asignacion, fecha_asignacion, cod_usuario) VALUES ('TCK-0001', 1, '2026-11-02 04:37:15.975734', 'USR-003');
INSERT INTO crm.asignaciones_ticket (cod_ticket, num_asignacion, fecha_asignacion, cod_usuario) VALUES ('TCK-0002', 1, '2026-11-30 19:53:13.907331', 'USR-007');


--
-- Data for Name: campania_producto; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.campania_producto (cod_campania, cod_producto) VALUES ('CMP-001', 'PRD-001');
INSERT INTO crm.campania_producto (cod_campania, cod_producto) VALUES ('CAM-0001', 'PRD-003');
INSERT INTO crm.campania_producto (cod_campania, cod_producto) VALUES ('CAM-0001', 'PRD-004');


--
-- Data for Name: envios_campania; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.envios_campania (cod_campania, cod_cliente, fecha_hora, estado_envio, respuesta_canal) VALUES ('CMP-001', 'CLI-001', '2026-11-01 10:00:00', 'ENVIADO', NULL);
INSERT INTO crm.envios_campania (cod_campania, cod_cliente, fecha_hora, estado_envio, respuesta_canal) VALUES ('CAM-0001', 'CLI-002', '2026-11-30 19:53:12.77994', 'ENVIADO', 'Entregado (envío simulado en el prototipo)');


--
-- Data for Name: preferencias_contacto; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-001', 'CAN-WSP', true, 'Formulario web', '2026-11-02 04:37:15.975734');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-001', 'CAN-MAIL', false, 'Formulario web', '2026-11-02 04:37:15.975734');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-002', 'CAN-MAIL', true, 'Contrato comercial', '2026-11-02 04:37:15.975734');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-001', 'CAN-SMS', true, 'Atención interna ERP', '2026-11-30 18:49:31.348704');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-009', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-009', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-010', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-010', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-011', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-011', 'CAN-WSP', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-012', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-012', 'CAN-WSP', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-013', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-013', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-014', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-014', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-015', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-015', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-016', 'CAN-MAIL', true, 'Procedimiento de población', '2026-11-30 21:11:44.52928');
INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) VALUES ('CLI-016', 'CAN-WSP', false, 'Procedimiento de población', '2026-11-30 21:11:44.52928');


--
-- Data for Name: resoluciones_ticket; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.resoluciones_ticket (cod_ticket, num_resolucion, fecha, descripcion_solucion, operaciones_relacionadas, cod_usuario) VALUES ('TCK-0002', 1, '2026-11-30 19:53:15.937156', 'Se explicó la garantía de 12 meses y se envió el certificado', NULL, 'USR-004');


--
-- Data for Name: seguimientos_ticket; Type: TABLE DATA; Schema: crm; Owner: -
--

INSERT INTO crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario) VALUES ('TCK-0001', 1, '2026-11-02 11:30:00', 'Se informó la fecha estimada de entrega.', 'Respuesta al cliente', 'EN_ESPERA', 'USR-003');
INSERT INTO crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario) VALUES ('TCK-0002', 1, '2026-11-30 18:49:59.331704', 'Su pedido salió con Olva, guía OLV-55821.', 'RESPUESTA', 'RESUELTO', 'USR-007');
INSERT INTO crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario) VALUES ('TCK-0002', 2, '2026-11-30 19:53:14.809394', 'El cliente indica que aún tiene dudas sobre la garantía', 'REAPERTURA', 'ABIERTO', 'USR-004');
INSERT INTO crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario) VALUES ('TCK-0002', 3, '2026-11-30 19:53:15.937156', 'Se explicó la garantía de 12 meses y se envió el certificado', 'RESOLUCION', 'RESUELTO', 'USR-004');


--
-- Data for Name: cuentas_bancarias; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.cuentas_bancarias (cod_cuenta_bancaria, banco, numero, tipo, nombre_identificador, estado) VALUES ('CTA-BCP-01', 'BCP', '570-2233445-0-12', 'CORRIENTE', 'Cuenta recaudadora', 'ACTIVA');


--
-- Data for Name: operaciones_financieras; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0001', '2026-11-01 12:05:00', 165.91, 'INGRESO', 'TARJETA', 'IZI-77812', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0002', '2026-11-07 09:00:00', 2090.00, 'EGRESO', 'TRANSFERENCIA', 'TRF-90011', 'PAGO_PROVEEDOR', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0003', '2026-11-30 18:48:58.083296', 393.90, 'INGRESO', 'TARJETA', 'IZI-90001', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0004', '2026-11-29 00:00:00', 18.00, 'EGRESO', 'DEBITO', 'Comisión bancaria de noviembre', 'OTRO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0005', '2026-11-30 19:33:04.328954', 300.00, 'EGRESO', 'TRANSFERENCIA', 'TRF-70011', 'PAGO_PROVEEDOR', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0006', '2026-11-30 19:33:07.193654', 422.16, 'EGRESO', 'TRANSFERENCIA', 'TRF-70012', 'PAGO_PROVEEDOR', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0007', '2026-11-30 19:33:08.485', 120.00, 'EGRESO', 'TARJETA', 'VISA-889', 'OTRO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0008', '2026-11-30 19:38:19.746058', 1500.00, 'EGRESO', 'TRANSFERENCIA', 'TRF-88120', 'PAGO_PROVEEDOR', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0009', '2026-11-30 19:52:55.464537', 210.97, 'EGRESO', 'TRANSFERENCIA', 'DEV-TRF-1001', 'ABONO_REEMBOLSO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0010', '2026-11-30 00:00:00', 7.50, 'EGRESO', 'DEBITO', 'ITF y portes', 'OTRO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0011', '2026-10-13 16:31:44.52928', 1444.70, 'INGRESO', 'TRANSFERENCIA', 'POB-0009', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0012', '2026-11-03 16:31:44.52928', 1864.80, 'INGRESO', 'BILLETERA', 'POB-0010', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0013', '2026-09-25 16:31:44.52928', 716.90, 'INGRESO', 'TARJETA', 'POB-0012', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0014', '2026-09-08 13:31:44.52928', 1038.70, 'INGRESO', 'TARJETA', 'POB-0013', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0015', '2026-10-28 18:31:44.52928', 747.40, 'INGRESO', 'BILLETERA', 'POB-0014', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0016', '2026-11-05 19:31:44.52928', 319.80, 'INGRESO', 'TARJETA', 'POB-0015', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0017', '2026-11-26 20:31:44.52928', 747.70, 'INGRESO', 'TARJETA', 'POB-0017', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0018', '2026-11-18 18:31:44.52928', 1455.80, 'INGRESO', 'BILLETERA', 'POB-0018', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0019', '2026-10-17 20:31:44.52928', 568.70, 'INGRESO', 'TRANSFERENCIA', 'POB-0019', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0020', '2026-10-07 17:31:44.52928', 778.70, 'INGRESO', 'TRANSFERENCIA', 'POB-0020', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0021', '2026-11-05 19:31:44.52928', 438.00, 'INGRESO', 'TRANSFERENCIA', 'POB-0024', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0022', '2026-11-08 21:31:44.52928', 1378.00, 'INGRESO', 'TRANSFERENCIA', 'POB-0026', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0023', '2026-10-07 21:31:44.52928', 979.20, 'INGRESO', 'TRANSFERENCIA', 'POB-0027', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0024', '2026-11-09 15:31:44.52928', 426.90, 'INGRESO', 'TARJETA', 'POB-0028', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0025', '2026-10-06 20:31:44.52928', 698.00, 'INGRESO', 'TRANSFERENCIA', 'POB-0029', 'TRANSACCION_PAGO', 'CTA-BCP-01');
INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria) VALUES ('OPF-0026', '2026-11-16 13:31:44.52928', 1065.80, 'INGRESO', 'BILLETERA', 'POB-0033', 'TRANSACCION_PAGO', 'CTA-BCP-01');


--
-- Data for Name: solicitudes_devolucion; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.solicitudes_devolucion (cod_devolucion, fecha, motivo, descripcion, estado, cod_pedido) VALUES ('DEV-0001', '2026-11-04 10:00:00', 'Producto con falla de fábrica', NULL, 'SOLICITADA', 'PED-0001');
INSERT INTO ventas.solicitudes_devolucion (cod_devolucion, fecha, motivo, descripcion, estado, cod_pedido) VALUES ('DEV-0002', '2026-11-30 19:52:50.239594', 'Producto defectuoso', 'El teclado tiene teclas que no responden', 'PROCESADA', 'PED-0004');


--
-- Data for Name: reembolsos; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.reembolsos (cod_reembolso, origen, importe_original, importe_reembolsado, estado, cod_pedido, cod_devolucion) VALUES ('RMB-0001', 'DEVOLUCION', 210.97, 210.97, 'REEMBOLSADO', 'PED-0004', 'DEV-0002');


--
-- Data for Name: abonos_reembolso; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.abonos_reembolso (cod_operacion, cod_reembolso) VALUES ('OPF-0009', 'RMB-0001');


--
-- Data for Name: comprobantes; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.comprobantes (cod_comprobante, tipo, serie, numero, fecha, subtotal, descuentos, impuestos, total, cod_pedido, cod_comprobante_ref) VALUES ('CMPV-0001', 'BOLETA', 'B001', '00000125', '2026-11-01 12:10:00', 140.60, 33.99, 25.31, 165.91, 'PED-0001', NULL);
INSERT INTO finanzas.comprobantes (cod_comprobante, tipo, serie, numero, fecha, subtotal, descuentos, impuestos, total, cod_pedido, cod_comprobante_ref) VALUES ('CPE-0001', 'BOLETA', 'B001', '000002', '2026-11-30 18:49:00.116789', 333.81, 15.00, 60.09, 393.90, 'PED-0004', NULL);


--
-- Data for Name: importaciones_bancarias; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, fecha_carga, resultado_validacion, cod_cuenta_bancaria) VALUES ('IMP-0001', '2026-11-01', '2026-11-07', '2026-11-02 04:37:15.975734', 'Válida', 'CTA-BCP-01');
INSERT INTO finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, fecha_carga, resultado_validacion, cod_cuenta_bancaria) VALUES ('IMP-0002', '2026-11-15', '2026-11-30', '2026-11-30 18:36:11.490227', 'Válida', 'CTA-BCP-01');
INSERT INTO finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, fecha_carga, resultado_validacion, cod_cuenta_bancaria) VALUES ('IMP-0003', '2026-11-30', '2026-11-30', '2026-11-30 19:53:28.693382', 'Válida: 2 movimientos · extracto_dic.csv', 'CTA-BCP-01');
INSERT INTO finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, fecha_carga, resultado_validacion, cod_cuenta_bancaria) VALUES ('IMP-0004', '2026-11-30', '2026-11-30', '2026-11-30 21:02:22.303931', 'Válida: 2 movimientos · extracto_prueba.csv', 'CTA-BCP-01');


--
-- Data for Name: movimientos_bancarios; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0001', '2026-11-02 00:00:00', 'Abono pasarela IZI', 165.91, 'INGRESO', 'IZI-77812', 'CONCILIADO', 'IMP-0001');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0002', '2026-11-07 00:00:00', 'Pago a proveedor TecnoSur', 2090.00, 'EGRESO', 'TRF-90011', 'CONCILIADO', 'IMP-0001');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0003', '2026-11-29 00:00:00', 'Abono transferencia R. MEDINA', 278.80, 'INGRESO', 'TRF-55120', 'PENDIENTE', 'IMP-0002');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0004', '2026-11-29 00:00:00', 'Comisión mantenimiento de cuenta', 18.00, 'EGRESO', NULL, 'CONCILIADO', 'IMP-0002');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0005', '2026-11-30 00:00:00', 'Abono pasarela IZI lote 9001', 393.90, 'INGRESO', 'IZI-90001', 'PENDIENTE', 'IMP-0003');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0006', '2026-11-30 00:00:00', 'ITF y portes', 7.50, 'EGRESO', NULL, 'CONCILIADO', 'IMP-0003');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0007', '2026-11-30 00:00:00', 'Abono transferencia D. SALAS', 219.00, 'INGRESO', 'TRF-77001', 'PENDIENTE', 'IMP-0004');
INSERT INTO finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, estado_conciliacion, cod_importacion) VALUES ('MBK-0008', '2026-11-30 00:00:00', 'Comisión mantenimiento diciembre', 15.00, 'EGRESO', NULL, 'PENDIENTE', 'IMP-0004');


--
-- Data for Name: conciliaciones; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.conciliaciones (cod_conciliacion, importe_conciliado, fecha, estado, motivo_reversion, cod_movimiento_bancario, cod_operacion) VALUES ('CON-0001', 165.91, '2026-11-02 04:37:15.975734', 'VIGENTE', NULL, 'MBK-0001', 'OPF-0001');
INSERT INTO finanzas.conciliaciones (cod_conciliacion, importe_conciliado, fecha, estado, motivo_reversion, cod_movimiento_bancario, cod_operacion) VALUES ('CON-0002', 2090.00, '2026-11-02 04:37:15.975734', 'VIGENTE', NULL, 'MBK-0002', 'OPF-0002');
INSERT INTO finanzas.conciliaciones (cod_conciliacion, importe_conciliado, fecha, estado, motivo_reversion, cod_movimiento_bancario, cod_operacion) VALUES ('CON-0003', 18.00, '2026-11-30 18:49:26.935555', 'VIGENTE', NULL, 'MBK-0004', 'OPF-0004');
INSERT INTO finanzas.conciliaciones (cod_conciliacion, importe_conciliado, fecha, estado, motivo_reversion, cod_movimiento_bancario, cod_operacion) VALUES ('CON-0004', 7.50, '2026-11-30 19:54:17.550377', 'VIGENTE', NULL, 'MBK-0006', 'OPF-0010');


--
-- Data for Name: facturas_proveedor; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.facturas_proveedor (cod_factura_proveedor, archivo, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, estado, diferencias, motivo_rechazo, ruc, cod_orden) VALUES ('FAC-0001', NULL, 'F001-00004521', '2026-11-06', '2026-12-06', 2090.00, 376.20, 2466.20, 'VALIDADA', NULL, NULL, '20512345678', 'OC-0001');
INSERT INTO finanzas.facturas_proveedor (cod_factura_proveedor, archivo, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, estado, diferencias, motivo_rechazo, ruc, cod_orden) VALUES ('FAC-0002', NULL, 'F001-7146755', '2026-11-30', '2026-12-30', 660.00, 118.80, 778.80, 'RECHAZADA', 'Línea 1 (PRD-004): precio facturado S/ 55.00 y en la orden S/ 51.00', 'Precio distinto al pactado en la orden', '20512345678', 'OC-0004');
INSERT INTO finanzas.facturas_proveedor (cod_factura_proveedor, archivo, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, estado, diferencias, motivo_rechazo, ruc, cod_orden) VALUES ('FAC-0003', NULL, 'F001-71735549', '2026-11-30', '2026-12-30', 660.00, 118.80, 778.80, 'RECHAZADA', 'Línea 1 (PRD-004): precio facturado S/ 55.00 y en la orden S/ 51.00', 'Precio distinto al pactado en la orden', '20512345678', 'OC-0004');
INSERT INTO finanzas.facturas_proveedor (cod_factura_proveedor, archivo, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, estado, diferencias, motivo_rechazo, ruc, cod_orden) VALUES ('FAC-0004', NULL, 'F001-7173554', '2026-11-30', '2026-12-30', 612.00, 110.16, 722.16, 'VALIDADA', NULL, NULL, '20512345678', 'OC-0004');
INSERT INTO finanzas.facturas_proveedor (cod_factura_proveedor, archivo, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, estado, diferencias, motivo_rechazo, ruc, cod_orden) VALUES ('FAC-0005', NULL, 'F002-00000981', '2026-11-30', '2026-12-30', 3080.00, 554.40, 3634.40, 'VALIDADA', NULL, NULL, '20512345678', 'OC-0003');


--
-- Data for Name: cuentas_por_pagar; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.cuentas_por_pagar (cod_cuenta_pagar, importe, vencimiento, saldo_pendiente, estado, cod_factura_proveedor) VALUES ('CXP-0001', 2466.20, '2026-12-06', 376.20, 'PARCIALMENTE_PAGADA', 'FAC-0001');
INSERT INTO finanzas.cuentas_por_pagar (cod_cuenta_pagar, importe, vencimiento, saldo_pendiente, estado, cod_factura_proveedor) VALUES ('CXP-0002', 722.16, '2026-12-30', 0.00, 'PAGADA', 'FAC-0004');
INSERT INTO finanzas.cuentas_por_pagar (cod_cuenta_pagar, importe, vencimiento, saldo_pendiente, estado, cod_factura_proveedor) VALUES ('CXP-0003', 3634.40, '2026-12-30', 2134.40, 'PARCIALMENTE_PAGADA', 'FAC-0005');


--
-- Data for Name: detalle_comprobante; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.detalle_comprobante (cod_comprobante, num_linea, cantidad, precio, descuento, cod_producto) VALUES ('CMPV-0001', 1, 1.00, 189.90, 33.99, 'PRD-001');


--
-- Data for Name: detalle_factura; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.detalle_factura (cod_factura_proveedor, num_linea, cantidad, precio, cod_orden, num_linea_compra) VALUES ('FAC-0001', 1, 19.00, 110.00, 'OC-0001', 1);
INSERT INTO finanzas.detalle_factura (cod_factura_proveedor, num_linea, cantidad, precio, cod_orden, num_linea_compra) VALUES ('FAC-0004', 1, 12.00, 51.00, 'OC-0004', 1);
INSERT INTO finanzas.detalle_factura (cod_factura_proveedor, num_linea, cantidad, precio, cod_orden, num_linea_compra) VALUES ('FAC-0005', 1, 28.00, 110.00, 'OC-0003', 1);


--
-- Data for Name: diferencias_conciliacion; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.diferencias_conciliacion (cod_diferencia, tipo, saldo_diferencia, estado, forma_resolucion, motivo_resolucion, fecha_resolucion, cod_movimiento_bancario, cod_operacion) VALUES ('DIF-0001', 'SOLO_BANCO', 7.50, 'RESUELTA', 'REGISTRAR_OPERACION', 'Cargo de ITF del banco no registrado en el ERP', '2026-11-30 19:54:17.550377', 'MBK-0006', 'OPF-0010');


--
-- Data for Name: otros_movimientos_financieros; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.otros_movimientos_financieros (cod_operacion, categoria, concepto, observacion) VALUES ('OPF-0007', 'Servicios', 'Hosting y dominio', NULL);
INSERT INTO finanzas.otros_movimientos_financieros (cod_operacion, categoria, concepto, observacion) VALUES ('OPF-0010', 'Gastos bancarios', 'ITF y portes', 'Cargo de ITF del banco no registrado en el ERP');


--
-- Data for Name: pagos_proveedor; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.pagos_proveedor (cod_operacion, cod_cuenta_pagar) VALUES ('OPF-0002', 'CXP-0001');
INSERT INTO finanzas.pagos_proveedor (cod_operacion, cod_cuenta_pagar) VALUES ('OPF-0005', 'CXP-0002');
INSERT INTO finanzas.pagos_proveedor (cod_operacion, cod_cuenta_pagar) VALUES ('OPF-0006', 'CXP-0002');
INSERT INTO finanzas.pagos_proveedor (cod_operacion, cod_cuenta_pagar) VALUES ('OPF-0008', 'CXP-0003');


--
-- Data for Name: transacciones_pago; Type: TABLE DATA; Schema: finanzas; Owner: -
--

INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0001', 'Pasarela web', 'IZI-77812', 'PAGADO', 'PED-0001');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0003', 'ERP · registro manual', 'IZI-90001', 'PAGADO', 'PED-0004');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0011', 'Pasarela web', 'POB-0009', 'PAGADO', 'PED-0009');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0012', 'Pasarela web', 'POB-0010', 'PAGADO', 'PED-0010');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0013', 'Pasarela web', 'POB-0012', 'PAGADO', 'PED-0012');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0014', 'Pasarela web', 'POB-0013', 'PAGADO', 'PED-0013');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0015', 'Pasarela web', 'POB-0014', 'PAGADO', 'PED-0014');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0016', 'Pasarela web', 'POB-0015', 'PAGADO', 'PED-0015');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0017', 'Pasarela web', 'POB-0017', 'PAGADO', 'PED-0017');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0018', 'Pasarela web', 'POB-0018', 'PAGADO', 'PED-0018');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0019', 'Pasarela web', 'POB-0019', 'PAGADO', 'PED-0019');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0020', 'Pasarela web', 'POB-0020', 'PAGADO', 'PED-0020');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0021', 'Pasarela web', 'POB-0024', 'PAGADO', 'PED-0024');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0022', 'Pasarela web', 'POB-0026', 'PAGADO', 'PED-0026');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0023', 'Pasarela web', 'POB-0027', 'PAGADO', 'PED-0027');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0024', 'Pasarela web', 'POB-0028', 'PAGADO', 'PED-0028');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0025', 'Pasarela web', 'POB-0029', 'PAGADO', 'PED-0029');
INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES ('OPF-0026', 'Pasarela web', 'POB-0033', 'PAGADO', 'PED-0033');


--
-- Data for Name: flujo_historico; Type: TABLE DATA; Schema: ia; Owner: -
--

INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-11-23', 13241.80, 10409.32);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-11-16', 13474.40, 9528.51);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-11-09', 12858.15, 15332.51);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-11-02', 11668.28, 7471.43);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-10-26', 10527.98, 6948.26);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-10-19', 10030.37, 7013.01);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-10-12', 10378.73, 7610.31);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-10-05', 11263.17, 8498.75);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-09-28', 12048.64, 9335.23);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-09-21', 12160.10, 9794.79);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-09-14', 11431.38, 9684.15);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-09-07', 10205.94, 9009.20);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-08-31', 9128.54, 7972.97);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-08-24', 8754.15, 6904.71);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-08-17', 9211.30, 6144.83);
INSERT INTO ia.flujo_historico (semana, ingresos, egresos) VALUES ('2026-08-10', 10124.11, 5926.03);


--
-- Data for Name: resultados; Type: TABLE DATA; Schema: ia; Owner: -
--

INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (1, '2026-11-30 19:53:09.399524', 'Audiencia recomendada CAM-0001', 'RFM por reglas', 'SEG-v1.0', '{"campania": "CAM-0001"}', '[{"cod": "CLI-002", "puntaje": 0.44}]', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (2, '2026-11-30 19:53:39.700264', 'Recomendación de compras', 'Reglas de cobertura de stock', 'RSK-v1.2', '{"productos": 5}', '{"detalle": [{"cod": "PRD-002", "nombre": "Cable USB-C 1 m", "almacen": "ALM-TRU", "cantidad": 269, "explicacion": "Demanda prevista 313.6 u. en 4 semanas + mínimo 50 − disponible 95 − en compra 0 − ya solicitado 0 = 269 u."}, {"cod": "PRD-003", "nombre": "Teclado mecánico", "almacen": "ALM-TRU", "cantidad": 62, "explicacion": "Demanda prevista 83.6 u. en 4 semanas + mínimo 15 − disponible 17 − en compra 0 − ya solicitado 20 = 62 u."}, {"cod": "PRD-004", "nombre": "Mouse ergonómico", "almacen": "ALM-TRU", "cantidad": 34, "explicacion": "Demanda prevista 50.4 u. en 4 semanas + mínimo 10 − disponible 12 − en compra 0 − ya solicitado 15 = 34 u."}, {"cod": "PRD-006", "nombre": "SSD NVMe 1 TB", "almacen": "ALM-TRU", "cantidad": 11, "explicacion": "Demanda prevista 0.4 u. en 4 semanas + mínimo 10 − disponible 0 − en compra 0 − ya solicitado 0 = 11 u."}, {"cod": "PRD-007", "nombre": "Webcam Full HD", "almacen": "ALM-TRU", "cantidad": 11, "explicacion": "Demanda prevista 0.4 u. en 4 semanas + mínimo 10 − disponible 0 − en compra 0 − ya solicitado 0 = 11 u."}], "solicitudes": ["SOL-0006", "SOL-0007", "SOL-0008", "SOL-0009", "SOL-0010"]}', 'USR-004', 'PENDIENTE', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (3, '2026-11-30 19:53:42.857396', 'Sugerencia de transferencias', 'Reglas de cobertura de stock', 'RSK-v1.2', '{}', '{"detalle": [{"cod": "PRD-003", "nombre": "Teclado mecánico", "origen": "ALM-LIM", "destino": "ALM-TRU", "cantidad": 12, "explicacion": "Almacén Lima Norte tiene 20 u. disponibles y el Almacén Central solo cubre 0.8 semanas; mover 12 u. evita una compra urgente.", "origenNombre": "Almacén Lima Norte"}], "sugerencias": ["SUG-0002"]}', 'USR-004', 'PENDIENTE', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (4, '2026-11-30 19:53:44.210601', 'Operación inusual OPF-0002', 'Puntaje z + reglas de control', 'ANO-v1.0', '{"operacion": "OPF-0002"}', '{"op": "OPF-0002", "tipo": "PAGO_PROVEEDOR", "importe": 2090, "puntaje": 0.15, "razones": ["Egreso registrado de madrugada (fuera del horario habitual)."], "sentido": "EGRESO"}', 'USR-004', 'PENDIENTE', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (5, '2026-11-30 19:53:44.550378', 'Pronóstico de ingresos y egresos', 'Holt sobre flujo semanal', 'FLU-v1.1', '{"semanas": 16, "horizonte": 4}', '{"neto": [2315.52, 2403.62, 2491.71, 2579.81], "alerta": null, "egresos": [11476.1, 11858.86, 12241.62, 12624.38], "ingresos": [13791.62, 14262.48, 14733.33, 15204.19]}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (6, '2026-11-30 19:53:44.890611', 'Segmentación de clientes', 'RFM por reglas', 'SEG-v1.0', '{"clientes": 6}', '[{"cod": "CLI-006", "segmento": "Nuevo"}, {"cod": "CLI-002", "segmento": "Sin compras"}, {"cod": "CLI-005", "segmento": "Sin compras"}, {"cod": "CLI-003", "segmento": "Bloqueado"}, {"cod": "CLI-001", "segmento": "Nuevo"}, {"cod": "CLI-004", "segmento": "Frecuente"}]', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (7, '2026-11-30 19:53:45.344555', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿Cómo va el PED-0004?"}', '{"fuentes": ["M1 Pedidos y Ventas", "M4 Cobros"], "respuesta": "El pedido PED-0004 de Rosa Medina Vargas está «Entregado», con pago pagado y un total de S/ 393.90. Se entregó el 30/11/2026."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (8, '2026-11-30 19:53:45.68481', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿Cuánto stock hay de teclado mecánico?"}', '{"fuentes": ["M2 Existencias"], "respuesta": "Teclado mecánico: 37 unidades disponibles (Almacén Central Trujillo: 17, Almacén Lima Norte: 20)."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (9, '2026-11-30 19:53:46.027042', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "pronóstico de audífonos"}', '{"fuentes": ["Modelo PRO-v1.4", "M1 Pedidos", "Histórico de demostración"], "respuesta": "Audífonos Bluetooth 500: 153 u. previstas en 4 semanas (error medio 5.2 u./semana)."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (10, '2026-11-30 19:53:46.366921', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿Cuánto vendimos?"}', '{"fuentes": ["M1 Pedidos y Ventas", "M4 Cobros"], "respuesta": "En los últimos 30 días se cobraron 2 pedido(s) por S/ 559.81."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (11, '2026-11-30 19:53:46.706873', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "cuentas por pagar vencidas"}', '{"fuentes": ["M4 Cuentas por pagar"], "respuesta": "El saldo por pagar a proveedores es S/ 2510.60; 0 cuenta(s) están vencidas."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (12, '2026-11-30 19:53:47.04765', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "tickets abiertos"}', '{"fuentes": ["M5 Tickets"], "respuesta": "Tickets por estado: Resuelto 1, En espera 1."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (13, '2026-11-30 19:53:47.276261', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "hola"}', '{"fuentes": [], "respuesta": "Puedo responder sobre: el estado de un pedido (por ejemplo «¿cómo va PED-0003?»), el stock de un producto, el pronóstico de demanda, las ventas de los últimos 30 días, las cuentas por pagar, los pedidos pendientes de pago y los tickets."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (14, '2026-11-30 19:53:48.487226', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "cuentas por pagar vencidas"}', '{"fuentes": [], "respuesta": "Tu rol no tiene acceso a la información de finanzas, así que no puedo responder eso."}', 'USR-001', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (15, '2026-11-30 19:54:19.921723', 'Pronóstico de ventas', 'Holt (suavizado exponencial con tendencia)', 'PRO-v1.4', '{"semanas": 16, "horizonte": 4}', '[{"cod": "PRD-001", "mae": 5.2, "maeIngenuo": 6.8, "pronostico": [35.8, 37.5, 39.2, 40.9]}, {"cod": "PRD-002", "mae": 22.4, "maeIngenuo": 23, "pronostico": [73.1, 76.6, 80.1, 83.6]}, {"cod": "PRD-003", "mae": 6.4, "maeIngenuo": 6.5, "pronostico": [19.7, 20.5, 21.2, 22]}, {"cod": "PRD-004", "mae": 4, "maeIngenuo": 5, "pronostico": [11.9, 12.3, 12.8, 13.2]}, {"cod": "PRD-005", "mae": 1.5, "maeIngenuo": 2, "pronostico": [2.2, 1.9, 1.7, 1.4]}, {"cod": "PRD-006", "mae": 0, "maeIngenuo": 0, "pronostico": [0, 0, 0, 0]}, {"cod": "PRD-007", "mae": 0, "maeIngenuo": 0, "pronostico": [0, 0, 0, 0]}]', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (16, '2026-11-30 20:03:50.687058', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿Cuánto stock hay de mouse ergonómico?"}', '{"fuentes": ["M2 Existencias"], "respuesta": "Mouse ergonómico: 12 unidades disponibles (Almacén Central Trujillo: 12)."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (17, '2026-11-30 20:03:54.834639', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿cómo va el PED-0005?"}', '{"fuentes": ["M1 Pedidos y Ventas", "M4 Cobros"], "respuesta": "El pedido PED-0005 de Comercial Andina S.A.C. está «Borrador», con pago pendiente y un total de S/ 421.11."}', 'USR-004', 'INFORMATIVA', NULL, NULL);
INSERT INTO ia.resultados (cod_resultado, fecha, funcion, modelo, version, entrada, salida, cod_usuario, revision, comentario_revision, revisado_por) OVERRIDING SYSTEM VALUE VALUES (18, '2026-11-30 21:01:31.911229', 'Asistente del ERP', 'Intenciones + consultas al ERP', 'AST-v1.0', '{"pregunta": "¿cuánto stock hay de monitor?"}', '{"fuentes": ["M2 Existencias"], "respuesta": "Monitor 24 pulgadas: 11 unidades disponibles (Almacén Central Trujillo: 11)."}', 'USR-004', 'INFORMATIVA', NULL, NULL);


--
-- Data for Name: ventas_historicas; Type: TABLE DATA; Schema: ia; Owner: -
--

INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-23', 'PRD-001', 39);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-23', 'PRD-002', 72);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-23', 'PRD-003', 16);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-23', 'PRD-004', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-23', 'PRD-005', 1);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-16', 'PRD-001', 32);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-16', 'PRD-002', 73);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-16', 'PRD-003', 22);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-16', 'PRD-004', 11);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-16', 'PRD-005', 4);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-09', 'PRD-001', 28);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-09', 'PRD-002', 65);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-09', 'PRD-003', 21);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-09', 'PRD-004', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-09', 'PRD-005', 5);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-02', 'PRD-001', 24);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-02', 'PRD-002', 50);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-02', 'PRD-003', 15);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-02', 'PRD-004', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-11-02', 'PRD-005', 2);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-26', 'PRD-001', 23);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-26', 'PRD-002', 42);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-26', 'PRD-003', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-26', 'PRD-004', 6);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-26', 'PRD-005', 1);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-19', 'PRD-001', 29);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-19', 'PRD-002', 50);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-19', 'PRD-003', 13);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-19', 'PRD-004', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-19', 'PRD-005', 4);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-12', 'PRD-001', 37);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-12', 'PRD-002', 63);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-12', 'PRD-003', 13);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-12', 'PRD-004', 13);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-12', 'PRD-005', 5);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-05', 'PRD-001', 35);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-05', 'PRD-002', 70);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-05', 'PRD-003', 13);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-05', 'PRD-004', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-10-05', 'PRD-005', 2);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-28', 'PRD-001', 28);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-28', 'PRD-002', 69);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-28', 'PRD-003', 17);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-28', 'PRD-004', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-28', 'PRD-005', 3);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-21', 'PRD-001', 23);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-21', 'PRD-002', 62);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-21', 'PRD-003', 18);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-21', 'PRD-004', 10);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-21', 'PRD-005', 6);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-14', 'PRD-001', 22);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-14', 'PRD-002', 49);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-14', 'PRD-003', 13);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-14', 'PRD-004', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-14', 'PRD-005', 4);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-07', 'PRD-001', 21);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-07', 'PRD-002', 41);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-07', 'PRD-003', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-07', 'PRD-004', 6);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-09-07', 'PRD-005', 1);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-31', 'PRD-001', 25);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-31', 'PRD-002', 47);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-31', 'PRD-003', 10);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-31', 'PRD-004', 7);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-31', 'PRD-005', 3);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-24', 'PRD-001', 31);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-24', 'PRD-002', 61);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-24', 'PRD-003', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-24', 'PRD-004', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-24', 'PRD-005', 6);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-17', 'PRD-001', 32);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-17', 'PRD-002', 68);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-17', 'PRD-003', 11);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-17', 'PRD-004', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-17', 'PRD-005', 4);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-10', 'PRD-001', 24);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-10', 'PRD-002', 65);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-10', 'PRD-003', 12);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-10', 'PRD-004', 9);
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad) VALUES ('2026-08-10', 'PRD-005', 3);


--
-- Data for Name: conteos_fisicos; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.conteos_fisicos (cod_conteo, fecha, cantidad_contada, stock_registrado, observacion, estado, cod_producto, cod_almacen) VALUES ('CNT-0001', '2026-11-30 19:52:59.072675', 95, 100, 'Conteo cíclico de fin de mes', 'CONFIRMADO', 'PRD-002', 'ALM-TRU');


--
-- Data for Name: despachos; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DSP-0001', '2026-11-02 09:00:00', 'Olva Courier', 'OLV-552310', 'PED-0001');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0001', '2026-11-30 18:49:05.353049', 'Olva Courier', 'OLV-55821', 'PED-0004');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0002', '2026-10-14 20:11:44.52928', 'Serpost', 'GUIA-0009', 'PED-0009');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0003', '2026-11-04 20:11:44.52928', 'Serpost', 'GUIA-0010', 'PED-0010');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0004', '2026-09-26 20:11:44.52928', 'Serpost', 'GUIA-0012', 'PED-0012');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0005', '2026-09-09 17:11:44.52928', 'Shalom', 'GUIA-0013', 'PED-0013');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0006', '2026-10-29 22:11:44.52928', 'Shalom', 'GUIA-0014', 'PED-0014');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0007', '2026-11-06 23:11:44.52928', 'Shalom', 'GUIA-0015', 'PED-0015');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0008', '2026-11-28 00:11:44.52928', 'Serpost', 'GUIA-0017', 'PED-0017');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0009', '2026-11-19 22:11:44.52928', 'Serpost', 'GUIA-0018', 'PED-0018');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0010', '2026-10-19 00:11:44.52928', 'Olva Courier', 'GUIA-0019', 'PED-0019');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0011', '2026-10-08 21:11:44.52928', 'Olva Courier', 'GUIA-0020', 'PED-0020');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0012', '2026-11-06 23:11:44.52928', 'Serpost', 'GUIA-0024', 'PED-0024');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0013', '2026-11-10 01:11:44.52928', 'Shalom', 'GUIA-0026', 'PED-0026');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0014', '2026-11-10 19:11:44.52928', 'Olva Courier', 'GUIA-0028', 'PED-0028');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0015', '2026-10-08 00:11:44.52928', 'Olva Courier', 'GUIA-0029', 'PED-0029');
INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido) VALUES ('DES-0016', '2026-11-17 17:11:44.52928', 'Serpost', 'GUIA-0033', 'PED-0033');


--
-- Data for Name: detalle_pedido; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0001', 1, 1, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0002', 1, 2, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0003', 1, 1, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0003', 2, 2, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0004', 1, 1, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0004', 2, 1, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0005', 1, 2, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0005', 2, 1, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0006', 1, 1, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0006', 2, 2, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0007', 1, 1, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0008', 1, 1, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0008', 2, 2, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0009', 1, 3, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0009', 2, 3, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0009', 3, 2, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0010', 1, 3, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0010', 2, 2, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0010', 3, 2, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0011', 1, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0012', 1, 2, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0012', 2, 1, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0012', 3, 1, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0013', 1, 1, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0013', 2, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0013', 3, 1, 689.00, 0, 'PRD-005');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0014', 1, 2, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0014', 2, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0014', 3, 3, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0015', 1, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0016', 1, 3, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0016', 2, 2, 689.00, 0, 'PRD-005');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0016', 3, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0017', 1, 3, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0017', 2, 2, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0018', 1, 3, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0018', 2, 1, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0018', 3, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0019', 1, 1, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0019', 2, 1, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0019', 3, 2, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0020', 1, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0020', 2, 1, 689.00, 0, 'PRD-005');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0021', 1, 1, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0021', 2, 2, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0022', 1, 2, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0022', 2, 3, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0022', 3, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0023', 1, 3, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0024', 1, 2, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0025', 1, 1, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0025', 2, 1, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0026', 1, 2, 689.00, 0, 'PRD-005');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0027', 1, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0027', 2, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0027', 3, 3, 189.90, 0, 'PRD-001');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0028', 1, 1, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0028', 2, 3, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0029', 1, 2, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0030', 1, 2, 349.00, 0, 'PRD-006');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0030', 2, 1, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0031', 1, 1, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0032', 1, 3, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0032', 2, 3, 29.90, 0, 'PRD-002');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0032', 3, 2, 89.00, 0, 'PRD-004');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0033', 1, 3, 219.00, 0, 'PRD-003');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0033', 2, 2, 159.90, 0, 'PRD-007');
INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cantidad_preparada, cod_producto) VALUES ('PED-0033', 3, 1, 89.00, 0, 'PRD-004');


--
-- Data for Name: detalle_devolucion; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.detalle_devolucion (cod_devolucion, num_linea, cantidad_solicitada, cantidad_recibida, cod_pedido, num_linea_pedido) VALUES ('DEV-0001', 1, 1, 0, 'PED-0001', 1);
INSERT INTO ventas.detalle_devolucion (cod_devolucion, num_linea, cantidad_solicitada, cantidad_recibida, cod_pedido, num_linea_pedido) VALUES ('DEV-0002', 1, 1, 1, 'PED-0004', 2);


--
-- Data for Name: recepciones_devolucion; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.recepciones_devolucion (cod_recepcion_dev, fecha, cantidad_recibida, condicion, cod_devolucion, num_linea, cod_almacen) VALUES ('RDV-0001', '2026-11-30 19:52:52.27254', 1, 'REINTEGRABLE', 'DEV-0002', 1, 'ALM-TRU');


--
-- Data for Name: sugerencias_transferencia; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.sugerencias_transferencia (cod_sugerencia, cantidad_sugerida, motivo, estado, cod_producto, cod_almacen_origen, cod_almacen_destino) VALUES ('SUG-0001', 20, 'Lima Norte sin stock de cables', 'ACEPTADA', 'PRD-002', 'ALM-TRU', 'ALM-LIM');
INSERT INTO inventario.sugerencias_transferencia (cod_sugerencia, cantidad_sugerida, motivo, estado, cod_producto, cod_almacen_origen, cod_almacen_destino) VALUES ('SUG-0002', 12, 'Almacén Lima Norte tiene 20 u. disponibles y el Almacén Central solo cubre 0.8 semanas; mover 12 u. evita una compra urgente.', 'PENDIENTE', 'PRD-003', 'ALM-LIM', 'ALM-TRU');


--
-- Data for Name: transferencias; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.transferencias (cod_transferencia, cantidad, fecha, referencia, motivo, estado, cod_producto, cod_almacen_origen, cod_almacen_destino, cod_sugerencia) VALUES ('TRF-0001', 20, '2026-11-02 04:37:15.975734', NULL, 'Reposición de cables en Lima', 'CONFIRMADA', 'PRD-002', 'ALM-TRU', 'ALM-LIM', 'SUG-0001');
INSERT INTO inventario.transferencias (cod_transferencia, cantidad, fecha, referencia, motivo, estado, cod_producto, cod_almacen_origen, cod_almacen_destino, cod_sugerencia) VALUES ('TRF-0002', 5, '2026-11-30 19:53:01.101443', NULL, 'Reforzar stock de Trujillo', 'CONFIRMADA', 'PRD-003', 'ALM-LIM', 'ALM-TRU', NULL);


--
-- Data for Name: movimientos_inventario; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-0001', 'ENTRADA', 40, '2026-11-02 04:37:15.975734', 'Inventario inicial', NULL, NULL, 40, 'MANUAL', 'PRD-001', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-0002', 'ENTRADA', 120, '2026-11-02 04:37:15.975734', 'Inventario inicial', NULL, NULL, 120, 'MANUAL', 'PRD-002', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-0003', 'ENTRADA', 15, '2026-11-02 04:37:15.975734', 'Inventario inicial', NULL, NULL, 15, 'MANUAL', 'PRD-001', 'ALM-LIM', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000004', 'SALIDA', 20, '2026-11-02 04:37:15.975734', 'Transferencia TRF-0001', NULL, NULL, 100, 'TRANSFERENCIA', 'PRD-002', 'ALM-TRU', 'TRF-0001', NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000005', 'ENTRADA', 20, '2026-11-02 04:37:15.975734', 'Transferencia TRF-0001', NULL, NULL, 20, 'TRANSFERENCIA', 'PRD-002', 'ALM-LIM', 'TRF-0001', NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000006', 'SALIDA', 1, '2026-11-02 04:37:15.975734', 'Despacho del pedido PED-0001', NULL, NULL, 39, 'DESPACHO', 'PRD-001', 'ALM-TRU', NULL, NULL, 'DSP-0001', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-0004', 'ENTRADA', 19, '2026-11-02 04:37:15.975734', 'Recepción REC-0001 de la orden OC-0001', NULL, NULL, 34, 'COMPRA', 'PRD-001', 'ALM-LIM', NULL, NULL, NULL, NULL, 'REC-0001', 1);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-P0001', 'ENTRADA', 12, '2026-11-30 18:36:11.490227', 'Carga inicial del prototipo', NULL, NULL, 12, 'MANUAL', 'PRD-003', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-P0002', 'ENTRADA', 8, '2026-11-30 18:36:11.490227', 'Carga inicial del prototipo', NULL, NULL, 8, 'MANUAL', 'PRD-005', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-P0003', 'ENTRADA', 25, '2026-11-30 18:36:11.490227', 'Carga inicial del prototipo', NULL, NULL, 25, 'MANUAL', 'PRD-003', 'ALM-LIM', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000007', 'SALIDA', 1, '2026-11-30 18:49:05.353049', 'Despacho del pedido PED-0004', NULL, NULL, 38, 'DESPACHO', 'PRD-001', 'ALM-TRU', NULL, NULL, 'DES-0001', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000008', 'SALIDA', 1, '2026-11-30 18:49:05.353049', 'Despacho del pedido PED-0004', NULL, NULL, 11, 'DESPACHO', 'PRD-003', 'ALM-TRU', NULL, NULL, 'DES-0001', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000009', 'ENTRADA', 12, '2026-11-30 19:32:05.174525', 'Recepción de la orden OC-0004', 'REC-0002', NULL, 12, 'COMPRA', 'PRD-004', 'ALM-TRU', NULL, NULL, NULL, NULL, 'REC-0002', 1);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000010', 'ENTRADA', 28, '2026-11-30 19:37:06.896414', 'Recepción de la orden OC-0003', 'REC-0003', NULL, 66, 'COMPRA', 'PRD-001', 'ALM-TRU', NULL, NULL, NULL, NULL, 'REC-0003', 1);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000011', 'ENTRADA', 1, '2026-11-30 19:52:52.27254', 'Devolución DEV-0002', NULL, NULL, 12, 'DEVOLUCION', 'PRD-003', 'ALM-TRU', NULL, NULL, NULL, 'RDV-0001', NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000012', 'ENTRADA', 3, '2026-11-30 19:52:57.048871', 'Unidades halladas en exhibición', NULL, NULL, 11, 'MANUAL', 'PRD-005', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000014', 'MERMA', 5, '2026-11-30 19:53:00.421302', 'Ajuste por conteo CNT-0001', NULL, NULL, 95, 'CONTEO', 'PRD-002', 'ALM-TRU', NULL, 'CNT-0001', NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000015', 'SALIDA', 5, '2026-11-30 19:53:01.101443', 'Transferencia TRF-0002', NULL, NULL, 20, 'TRANSFERENCIA', 'PRD-003', 'ALM-LIM', 'TRF-0002', NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000016', 'ENTRADA', 5, '2026-11-30 19:53:01.101443', 'Transferencia TRF-0002', NULL, NULL, 17, 'TRANSFERENCIA', 'PRD-003', 'ALM-TRU', 'TRF-0002', NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000032', 'ENTRADA', 23, '2026-11-30 21:11:44.52928', 'Reposición automática del procedimiento de población', NULL, NULL, 23, 'MANUAL', 'PRD-007', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000033', 'ENTRADA', 22, '2026-11-30 21:11:44.52928', 'Reposición automática del procedimiento de población', NULL, NULL, 22, 'MANUAL', 'PRD-006', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000034', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0009', NULL, NULL, 9, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0002', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000035', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0009', NULL, NULL, 20, 'DESPACHO', 'PRD-006', 'ALM-TRU', NULL, NULL, 'DES-0002', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000036', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0009', NULL, NULL, 20, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0002', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000037', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0010', NULL, NULL, 64, 'DESPACHO', 'PRD-001', 'ALM-TRU', NULL, NULL, 'DES-0003', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000038', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0010', NULL, NULL, 15, 'DESPACHO', 'PRD-003', 'ALM-TRU', NULL, NULL, 'DES-0003', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000039', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0010', NULL, NULL, 17, 'DESPACHO', 'PRD-006', 'ALM-TRU', NULL, NULL, 'DES-0003', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000040', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0012', NULL, NULL, 63, 'DESPACHO', 'PRD-001', 'ALM-TRU', NULL, NULL, 'DES-0004', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000041', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0012', NULL, NULL, 13, 'DESPACHO', 'PRD-003', 'ALM-TRU', NULL, NULL, 'DES-0004', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000042', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0012', NULL, NULL, 8, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0004', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000043', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0013', NULL, NULL, 94, 'DESPACHO', 'PRD-002', 'ALM-TRU', NULL, NULL, 'DES-0005', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000044', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0013', NULL, NULL, 10, 'DESPACHO', 'PRD-005', 'ALM-TRU', NULL, NULL, 'DES-0005', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000045', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0013', NULL, NULL, 18, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0005', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000046', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0014', NULL, NULL, 91, 'DESPACHO', 'PRD-002', 'ALM-TRU', NULL, NULL, 'DES-0006', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000047', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0014', NULL, NULL, 6, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0006', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000048', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0014', NULL, NULL, 15, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0006', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000049', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0015', NULL, NULL, 13, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0007', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000050', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0017', NULL, NULL, 60, 'DESPACHO', 'PRD-001', 'ALM-TRU', NULL, NULL, 'DES-0008', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000051', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0017', NULL, NULL, 4, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0008', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000052', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0018', NULL, NULL, 3, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0009', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000053', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0018', NULL, NULL, 14, 'DESPACHO', 'PRD-006', 'ALM-TRU', NULL, NULL, 'DES-0009', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000054', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0018', NULL, NULL, 11, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0009', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000055', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0019', NULL, NULL, 89, 'DESPACHO', 'PRD-002', 'ALM-TRU', NULL, NULL, 'DES-0010', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000056', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0019', NULL, NULL, 13, 'DESPACHO', 'PRD-006', 'ALM-TRU', NULL, NULL, 'DES-0010', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000057', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0019', NULL, NULL, 10, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0010', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000058', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0020', NULL, NULL, 86, 'DESPACHO', 'PRD-002', 'ALM-TRU', NULL, NULL, 'DES-0011', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000059', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0020', NULL, NULL, 9, 'DESPACHO', 'PRD-005', 'ALM-TRU', NULL, NULL, 'DES-0011', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000060', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0024', NULL, NULL, 11, 'DESPACHO', 'PRD-003', 'ALM-TRU', NULL, NULL, 'DES-0012', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000061', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0026', NULL, NULL, 7, 'DESPACHO', 'PRD-005', 'ALM-TRU', NULL, NULL, 'DES-0013', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000062', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0028', NULL, NULL, 0, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0014', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000063', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0028', NULL, NULL, 9, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0014', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000064', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0029', NULL, NULL, 11, 'DESPACHO', 'PRD-006', 'ALM-TRU', NULL, NULL, 'DES-0015', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000065', 'ENTRADA', 21, '2026-11-30 21:11:44.52928', 'Reposición automática del procedimiento de población', NULL, NULL, 21, 'MANUAL', 'PRD-004', 'ALM-TRU', NULL, NULL, NULL, NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000066', 'SALIDA', 3, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0033', NULL, NULL, 8, 'DESPACHO', 'PRD-003', 'ALM-TRU', NULL, NULL, 'DES-0016', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000067', 'SALIDA', 1, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0033', NULL, NULL, 20, 'DESPACHO', 'PRD-004', 'ALM-TRU', NULL, NULL, 'DES-0016', NULL, NULL, NULL);
INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, fecha, motivo, referencia, observacion, saldo_resultante, origen, cod_producto, cod_almacen, cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra, num_linea_recepcion) VALUES ('MOV-A00000068', 'SALIDA', 2, '2026-11-30 21:11:44.52928', 'Despacho del pedido PED-0033', NULL, NULL, 7, 'DESPACHO', 'PRD-007', 'ALM-TRU', NULL, NULL, 'DES-0016', NULL, NULL, NULL);


--
-- Data for Name: reservas; Type: TABLE DATA; Schema: inventario; Owner: -
--

INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0014-3', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0014', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-0001', 'CONFIRMADA', 1, '2026-11-02 04:37:15.975734', NULL, 'CONSUMIDA', 'PRD-001', 'ALM-TRU', 'PED-0001', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0004-1', 'CONFIRMADA', 1, '2026-11-30 18:49:02.272751', NULL, 'CONSUMIDA', 'PRD-001', 'ALM-TRU', 'PED-0004', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0004-2', 'CONFIRMADA', 1, '2026-11-30 18:49:02.272751', NULL, 'CONSUMIDA', 'PRD-003', 'ALM-TRU', 'PED-0004', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0015-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0015', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0017-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-001', 'ALM-TRU', 'PED-0017', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0017-2', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0017', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0018-2', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0018', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0018-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-006', 'ALM-TRU', 'PED-0018', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0018-3', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0018', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0009-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0009', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0009-3', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-006', 'ALM-TRU', 'PED-0009', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0009-2', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0009', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0010-2', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-001', 'ALM-TRU', 'PED-0010', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0010-3', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-003', 'ALM-TRU', 'PED-0010', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0010-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-006', 'ALM-TRU', 'PED-0010', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0012-2', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-001', 'ALM-TRU', 'PED-0012', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0012-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-003', 'ALM-TRU', 'PED-0012', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0012-3', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0012', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0013-1', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-002', 'ALM-TRU', 'PED-0013', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0013-3', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-005', 'ALM-TRU', 'PED-0013', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0013-2', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0013', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0014-2', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-002', 'ALM-TRU', 'PED-0014', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0014-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0014', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0019-3', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-002', 'ALM-TRU', 'PED-0019', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0019-2', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-006', 'ALM-TRU', 'PED-0019', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0019-1', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0019', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0020-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-002', 'ALM-TRU', 'PED-0020', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0020-2', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-005', 'ALM-TRU', 'PED-0020', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0024-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-003', 'ALM-TRU', 'PED-0024', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0026-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-005', 'ALM-TRU', 'PED-0026', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0027-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'VIGENTE', 'PRD-007', 'ALM-TRU', 'PED-0027', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0027-2', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'VIGENTE', 'PRD-002', 'ALM-TRU', 'PED-0027', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0027-3', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'VIGENTE', 'PRD-001', 'ALM-TRU', 'PED-0027', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0028-2', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0028', 2);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0028-1', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0028', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0029-1', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-006', 'ALM-TRU', 'PED-0029', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0033-1', 'CONFIRMADA', 3, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-003', 'ALM-TRU', 'PED-0033', 1);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0033-3', 'CONFIRMADA', 1, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-004', 'ALM-TRU', 'PED-0033', 3);
INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, fecha_creacion, fecha_vencimiento, estado, cod_producto, cod_almacen, cod_pedido, num_linea) VALUES ('RES-PED-0033-2', 'CONFIRMADA', 2, '2026-11-30 21:11:44.52928', NULL, 'CONSUMIDA', 'PRD-007', 'ALM-TRU', 'PED-0033', 2);


--
-- Data for Name: auditoria; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (2, '2026-11-02 04:37:15.975734', 'USR-001', 'Ventas', 'Registrar pedido', 'pedidos', 'PED-0001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (3, '2026-11-30 18:41:43.621364', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (4, '2026-11-30 18:47:44.585505', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (5, '2026-11-30 18:48:07.724327', 'USR-001', 'ventas', 'Creó pedido en borrador', 'pedidos', 'PED-0004', '{"total": 393.9}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (6, '2026-11-30 18:48:37.95769', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (7, '2026-11-30 18:48:54.556834', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (8, '2026-11-30 18:48:54.79061', 'USR-001', 'ventas', 'Envió pedido a pago', 'pedidos', 'PED-0004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (9, '2026-11-30 18:48:56.936756', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (10, '2026-11-30 18:48:58.083296', 'USR-003', 'finanzas', 'Registró pago TARJETA', 'transacciones_pago', 'OPF-0003', '{"pedido": "PED-0004", "importe": 393.9}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (11, '2026-11-30 18:49:00.116789', 'USR-003', 'finanzas', 'Emitió comprobante', 'comprobantes', 'CPE-0001', '{"pedido": "PED-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (12, '2026-11-30 18:49:02.04495', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (13, '2026-11-30 18:49:02.272751', 'USR-001', 'ventas', 'Confirmó pedido y reservó stock', 'pedidos', 'PED-0004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (14, '2026-11-30 18:49:04.420797', 'USR-005', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (15, '2026-11-30 18:49:04.674424', 'USR-005', 'inventario', 'Confirmó embalaje', 'pedidos', 'PED-0004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (16, '2026-11-30 18:49:05.353049', 'USR-005', 'inventario', 'Registró despacho', 'despachos', 'DES-0001', '{"pedido": "PED-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (17, '2026-11-30 18:49:20.743403', 'USR-006', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-006', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (18, '2026-11-30 18:49:20.976082', 'USR-006', 'compras', 'Confirmó orden de compra', 'ordenes_compra', 'OC-0003', '{"total": 3300, "estado": "PENDIENTE_APROBACION"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (19, '2026-11-30 18:49:23.62965', 'USR-006', 'compras', 'Resolvió orden: APROBADA', 'ordenes_compra', 'OC-0003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (20, '2026-11-30 18:49:25.791907', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (21, '2026-11-30 18:49:26.935555', 'USR-003', 'finanzas', 'Registró diferencia: Comisión bancaria de noviembre', 'conciliaciones', 'CON-0003', '{"op": "OPF-0004", "mov": "MBK-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (22, '2026-11-30 18:49:29.317457', 'USR-007', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-007', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (23, '2026-11-30 18:49:31.348704', 'USR-007', 'crm', 'Consentimiento otorgado · sms', 'preferencias_contacto', 'CLI-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (24, '2026-11-30 18:49:32.255549', 'USR-007', 'crm', 'Mostró datos completos: Verificar dirección de entrega', 'clientes', 'CLI-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (25, '2026-11-30 18:49:33.043777', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (26, '2026-11-30 18:49:58.191648', 'USR-007', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-007', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (27, '2026-11-30 18:49:58.424272', 'USR-007', 'crm', 'Registró ticket', 'tickets', 'TCK-0002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (28, '2026-11-30 18:49:59.331704', 'USR-007', 'crm', 'Atendió ticket → Resuelto', 'tickets', 'TCK-0002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (29, '2026-11-30 18:50:07.793148', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (30, '2026-11-30 18:50:54.659466', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (31, '2026-11-30 18:51:50.703822', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (32, '2026-11-30 18:57:07.462491', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (33, '2026-11-30 18:57:56.986878', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (34, '2026-11-30 18:59:15.077443', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (35, '2026-11-30 18:59:27.046569', 'USR-005', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (36, '2026-11-30 18:59:34.586367', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (37, '2026-11-30 18:59:42.266941', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (38, '2026-11-30 18:59:50.214747', 'USR-002', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (39, '2026-11-30 19:00:37.753608', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (40, '2026-11-30 19:00:41.395072', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (41, '2026-11-30 19:00:43.853745', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (42, '2026-11-30 19:02:31.818061', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (43, '2026-11-30 19:04:22.114942', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (44, '2026-11-30 19:12:59.443622', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (45, '2026-11-30 19:15:22.4102', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (46, '2026-11-30 19:15:24.479095', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (47, '2026-11-30 19:16:27.928055', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (48, '2026-11-30 19:16:39.098009', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (49, '2026-11-30 19:16:41.852455', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (50, '2026-11-30 19:16:49.654446', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (51, '2026-11-30 19:16:51.375122', 'USR-004', 'm2', 'Registró categoría', 'categorias', 'CAT-0001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (52, '2026-11-30 19:16:52.284062', 'USR-004', 'm2', 'Registró producto', 'productos', 'PRD-006', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (53, '2026-11-30 19:16:54.102803', 'USR-004', 'm2', 'Actualizó producto', 'productos', 'PRD-006', '{"campos": ["nombre", "sku", "cod_categoria", "precio_venta", "unidad_medida", "descripcion"]}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (54, '2026-11-30 19:16:54.780673', 'USR-004', 'm2', 'Desactivó producto', 'productos', 'PRD-006', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (55, '2026-11-30 19:16:55.453302', 'USR-004', 'm2', 'Activó producto', 'productos', 'PRD-006', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (56, '2026-11-30 19:16:56.802938', 'USR-004', 'm5', 'Registró cliente', 'clientes', 'CLI-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (57, '2026-11-30 19:16:57.706933', 'USR-004', 'm5', 'Bloqueaó cliente: Prueba de bloqueo', 'clientes', 'CLI-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (58, '2026-11-30 19:16:58.381381', 'USR-004', 'm5', 'Reactivaó cliente', 'clientes', 'CLI-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (59, '2026-11-30 19:16:59.283091', 'USR-004', 'm5', 'Abrió ficha completa para edición', 'clientes', 'CLI-005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (60, '2026-11-30 19:16:59.508882', 'USR-004', 'm1', 'Registró cupón', 'cupones', 'NAVIDAD25', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (61, '2026-11-30 19:17:00.186847', 'USR-004', 'admin', 'Registró usuario', 'usuarios', 'USR-008', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (62, '2026-11-30 19:17:02.33904', 'USR-008', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-008', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (63, '2026-11-30 19:19:21.33294', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (64, '2026-11-30 19:19:22.889189', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (65, '2026-11-30 19:23:47.408225', 'USR-004', 'm2', 'Registró producto', 'productos', 'PRD-007', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (66, '2026-11-30 19:24:10.06901', 'USR-004', 'm5', 'Abrió ficha completa para edición', 'clientes', 'CLI-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (67, '2026-11-30 19:25:24.00903', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (68, '2026-11-30 19:26:05.830376', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (69, '2026-11-30 19:31:59.353283', 'USR-006', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-006', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (70, '2026-11-30 19:31:59.597796', 'USR-006', 'compras', 'Registró solicitud de reposición', 'solicitudes_reposicion', 'SOL-0005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (71, '2026-11-30 19:32:00.511464', 'USR-006', 'compras', 'Confirmó orden de compra', 'ordenes_compra', 'OC-0004', '{"total": 765, "estado": "LISTA_ENVIO"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (72, '2026-11-30 19:32:03.363655', 'USR-006', 'compras', 'Registró envío de la orden', 'ordenes_compra', 'OC-0004', '{"ref": "Correo a ventas@tecnosur"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (73, '2026-11-30 19:32:05.174525', 'USR-006', 'compras', 'Registró recepción de mercadería', 'recepciones_compra', 'REC-0002', '{"orden": "OC-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (74, '2026-11-30 19:32:10.639653', 'USR-006', 'compras', 'Cerró orden de compra', 'ordenes_compra', 'OC-0004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (75, '2026-11-30 19:32:11.859967', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (76, '2026-11-30 19:32:28.727844', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (77, '2026-11-30 19:32:30.109866', 'USR-003', 'finanzas', 'Registró factura de proveedor F001-7146755', 'facturas_proveedor', 'FAC-0002', '{"orden": "OC-0004", "total": 778.8}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (78, '2026-11-30 19:32:31.468793', 'USR-003', 'finanzas', 'Factura observada en conciliación', 'facturas_proveedor', 'FAC-0002', '{"diferencias": 1}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (79, '2026-11-30 19:32:32.599244', 'USR-003', 'finanzas', 'Rechazó factura observada: Precio distinto al pactado en la orden', 'facturas_proveedor', 'FAC-0002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (80, '2026-11-30 19:32:55.456717', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (81, '2026-11-30 19:32:56.822039', 'USR-003', 'finanzas', 'Registró factura de proveedor F001-71735549', 'facturas_proveedor', 'FAC-0003', '{"orden": "OC-0004", "total": 778.8}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (82, '2026-11-30 19:32:58.188574', 'USR-003', 'finanzas', 'Factura observada en conciliación', 'facturas_proveedor', 'FAC-0003', '{"diferencias": 1}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (83, '2026-11-30 19:32:59.322645', 'USR-003', 'finanzas', 'Rechazó factura observada: Precio distinto al pactado en la orden', 'facturas_proveedor', 'FAC-0003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (84, '2026-11-30 19:33:00.448019', 'USR-003', 'finanzas', 'Registró factura de proveedor F001-7173554', 'facturas_proveedor', 'FAC-0004', '{"orden": "OC-0004", "total": 722.16}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (85, '2026-11-30 19:33:01.802433', 'USR-003', 'finanzas', 'Generó cuenta por pagar', 'cuentas_por_pagar', 'CXP-0002', '{"factura": "FAC-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (86, '2026-11-30 19:33:01.802433', 'USR-003', 'finanzas', 'Factura validada en conciliación', 'facturas_proveedor', 'FAC-0004', '{"diferencias": 0}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (87, '2026-11-30 19:33:04.328954', 'USR-003', 'finanzas', 'Registró pago a proveedor', 'pagos_proveedor', 'OPF-0005', '{"cxp": "CXP-0002", "importe": 300}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (88, '2026-11-30 19:33:07.193654', 'USR-003', 'finanzas', 'Registró pago a proveedor', 'pagos_proveedor', 'OPF-0006', '{"cxp": "CXP-0002", "importe": 422.16}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (89, '2026-11-30 19:33:08.771402', 'USR-003', 'finanzas', 'Registró otro egreso', 'operaciones_financieras', 'OPF-0007', '{"importe": 120}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (90, '2026-11-30 19:36:54.973217', 'USR-004', 'compras', 'Registró envío de la orden', 'ordenes_compra', 'OC-0003', '{"ref": "Correo a ventas@tecnosur.pe del 30/11"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (91, '2026-11-30 19:37:06.896414', 'USR-004', 'compras', 'Registró recepción de mercadería', 'recepciones_compra', 'REC-0003', '{"orden": "OC-0003"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (92, '2026-11-30 19:37:34.195478', 'USR-004', 'finanzas', 'Registró factura de proveedor F002-00000981', 'facturas_proveedor', 'FAC-0005', '{"orden": "OC-0003", "total": 3634.4}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (93, '2026-11-30 19:37:41.303914', 'USR-004', 'finanzas', 'Generó cuenta por pagar', 'cuentas_por_pagar', 'CXP-0003', '{"factura": "FAC-0005"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (94, '2026-11-30 19:37:41.303914', 'USR-004', 'finanzas', 'Factura validada en conciliación', 'facturas_proveedor', 'FAC-0005', '{"diferencias": 0}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (95, '2026-11-30 19:38:19.746058', 'USR-004', 'finanzas', 'Registró pago a proveedor', 'pagos_proveedor', 'OPF-0008', '{"cxp": "CXP-0003", "importe": 1500}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (96, '2026-11-30 19:39:57.189828', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (97, '2026-11-30 19:52:39.610642', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (98, '2026-11-30 19:52:41.607392', 'USR-004', 'm1', 'Registró promoción', 'promociones', 'PRO-0001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (99, '2026-11-30 19:52:42.515709', 'USR-004', 'ventas', 'Creó pedido en borrador', 'pedidos', 'PED-0005', '{"total": 197.1}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (100, '2026-11-30 19:52:44.791379', 'USR-004', 'ventas', 'Modificó pedido en borrador', 'pedidos', 'PED-0005', '{"total": 421.11}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (101, '2026-11-30 19:52:49.107511', 'USR-004', 'ventas', 'Registró entrega del pedido', 'pedidos', 'PED-0004', '{"ref": "Recibió Rosa Medina, DNI verificado"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (102, '2026-11-30 19:52:50.239594', 'USR-004', 'ventas', 'Registró solicitud de devolución', 'solicitudes_devolucion', 'DEV-0002', '{"pedido": "PED-0004"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (103, '2026-11-30 19:52:52.27254', 'USR-004', 'inventario', 'Procesó devolución recibida', 'recepciones_devolucion', 'RDV-0001', '{"devolucion": "DEV-0002"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (104, '2026-11-30 19:52:54.561799', 'USR-004', 'finanzas', 'Generó reembolso pendiente', 'reembolsos', 'RMB-0001', '{"pedido": "PED-0004", "importe": 210.97}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (105, '2026-11-30 19:52:55.464537', 'USR-004', 'finanzas', 'Registró ejecución de reembolso', 'abonos_reembolso', 'OPF-0009', '{"importe": 210.97, "reembolso": "RMB-0001"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (106, '2026-11-30 19:52:57.048871', 'USR-004', 'inventario', 'Registró movimiento manual (ENTRADA)', 'movimientos_inventario', 'MOV-A00000012', '{"cantidad": 3}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (107, '2026-11-30 19:52:59.072675', 'USR-004', 'inventario', 'Registró conteo físico', 'conteos_fisicos', 'CNT-0001', '{"diferencia": -5}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (108, '2026-11-30 19:53:00.421302', 'USR-004', 'inventario', 'Confirmó conteo y ajustó existencias', 'conteos_fisicos', 'CNT-0001', '{"diferencia": -5}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (109, '2026-11-30 19:53:01.101443', 'USR-004', 'inventario', 'Transfirió existencias entre almacenes', 'transferencias', 'TRF-0002', '{"cantidad": 5}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (110, '2026-11-30 19:53:02.460388', 'USR-004', 'compras', 'Guardó orden de compra en borrador', 'ordenes_compra', 'OC-0005', '{"total": 542.5}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (111, '2026-11-30 19:53:04.04811', 'USR-004', 'compras', 'Modificó orden en borrador', 'ordenes_compra', 'OC-0005', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (112, '2026-11-30 19:53:05.658482', 'USR-004', 'compras', 'Confirmó orden en borrador', 'ordenes_compra', 'OC-0005', '{"estado": "LISTA_ENVIO"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (113, '2026-11-30 19:53:06.678679', 'USR-004', 'crm', 'Creó campaña comercial', 'campanias', 'CAM-0001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (114, '2026-11-30 19:53:09.627436', 'USR-004', 'crm', 'Seleccionó audiencia de campaña', 'campanias', 'CAM-0001', '{"excluidos": 4, "incluidos": 1}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (115, '2026-11-30 19:53:11.875269', 'USR-004', 'crm', 'Programó campaña', 'campanias', 'CAM-0001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (116, '2026-11-30 19:53:12.77994', 'USR-004', 'crm', 'Ejecutó campaña', 'campanias', 'CAM-0001', '{"enviados": 1}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (117, '2026-11-30 19:53:13.907331', 'USR-004', 'crm', 'Asignó ticket', 'tickets', 'TCK-0002', '{"usuario": "USR-007"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (118, '2026-11-30 19:53:14.809394', 'USR-004', 'crm', 'Reabrió ticket', 'tickets', 'TCK-0002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (119, '2026-11-30 19:53:15.937156', 'USR-004', 'crm', 'Resolvió ticket', 'tickets', 'TCK-0002', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (120, '2026-11-30 19:53:17.51996', 'USR-004', 'seguridad', 'Actualizó permisos del rol Personal de Ventas', 'rol_permisos', 'ROL-VEN', '{"modulos": ["ia", "m1", "m5", "m2"]}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (121, '2026-11-30 19:53:18.652492', 'USR-004', 'seguridad', 'Actualizó permisos del rol Personal de Ventas', 'rol_permisos', 'ROL-VEN', '{"modulos": ["ia", "m1", "m5"]}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (122, '2026-11-30 19:53:20.760998', 'USR-004', 'seguridad', 'Restableció contraseña de usuario', 'credenciales', 'USR-008', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (123, '2026-11-30 19:53:21.728392', 'USR-008', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-008', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (124, '2026-11-30 19:53:22.540364', 'USR-008', 'seguridad', 'Cambió su contraseña', 'credenciales', 'USR-008', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (125, '2026-11-30 19:53:23.740589', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (126, '2026-11-30 19:53:23.96939', NULL, 'ventas', 'Importó pedido de la tienda virtual', 'pedidos', 'PED-0006', '{"id_externo": "WEB-1796068403391"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (127, '2026-11-30 19:53:28.693382', 'USR-004', 'finanzas', 'Importó movimientos bancarios', 'importaciones_bancarias', 'IMP-0003', '{"creados": 2, "duplicados": 0}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (128, '2026-11-30 19:53:32.671885', 'USR-004', 'finanzas', 'Registró diferencia de conciliación', 'diferencias_conciliacion', 'DIF-0001', '{"mov": "MBK-0006", "nota": null}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (129, '2026-11-30 19:53:36.277768', 'USR-004', 'm4', 'Generó reporte: Ingresos y egresos', 'reportes', 'ingresos-egresos', '{"desde": "2026-11-01", "filas": 9, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (130, '2026-11-30 19:53:36.730443', 'USR-004', 'm1', 'Generó reporte: Ventas por producto', 'reportes', 'ventas-producto', '{"desde": "2026-11-01", "filas": 3, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (131, '2026-11-30 19:53:37.181583', 'USR-004', 'm4', 'Generó reporte: Cobros de pedidos', 'reportes', 'cobros', '{"desde": "2026-11-01", "filas": 2, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (132, '2026-11-30 19:53:37.521521', 'USR-004', 'm4', 'Generó reporte: Cuentas por pagar', 'reportes', 'cuentas-pagar', '{"desde": "2026-11-01", "filas": 3, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (133, '2026-11-30 19:53:37.86232', 'USR-004', 'm2', 'Generó reporte: Inventario valorizado', 'reportes', 'inventario', '{"desde": "2026-11-01", "filas": 12, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (134, '2026-11-30 19:53:39.700264', 'USR-004', 'ia', 'Generó solicitudes de reposición con IA', 'solicitudes_reposicion', 'SOL-0006,SOL-0007,SOL-0008,SOL-0009,SOL-0010', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (135, '2026-11-30 19:53:48.260797', 'USR-001', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-001', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (136, '2026-11-30 19:54:17.31706', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (137, '2026-11-30 19:54:17.550377', 'USR-004', 'finanzas', 'Resolvió diferencia de conciliación: Cargo de ITF del banco no registrado en el ', 'diferencias_conciliacion', 'DIF-0001', '{"operacion": "OPF-0010"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (138, '2026-11-30 20:03:29.963562', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (139, '2026-11-30 20:04:08.327055', 'USR-004', 'm4', 'Generó reporte: Ingresos y egresos', 'reportes', 'ingresos-egresos', '{"desde": "2026-10-31", "filas": 10, "hasta": "2026-11-30"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (140, '2026-11-30 20:06:27.676141', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (141, '2026-11-30 20:08:07.135935', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (142, '2026-11-30 21:01:28.696829', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (143, '2026-11-30 21:01:30.269008', NULL, 'ventas', 'Importó pedido de la tienda virtual', 'pedidos', 'PED-0007', '{"id_externo": "WEB-PROD-1796072489699"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (144, '2026-11-30 21:01:31.617555', 'USR-004', 'm2', 'Generó reporte: Inventario valorizado', 'reportes', 'inventario', '{"desde": "2000-01-01", "filas": 12, "hasta": "2999-12-31"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (145, '2026-11-30 21:01:54.845897', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (146, '2026-11-30 21:02:03.788437', 'USR-004', 'ventas', 'Importó pedido de la tienda virtual', 'pedidos', 'PED-0008', '{"id_externo": "WEB-521861"}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (147, '2026-11-30 21:02:22.303931', 'USR-004', 'finanzas', 'Importó movimientos bancarios', 'importaciones_bancarias', 'IMP-0004', '{"creados": 2, "duplicados": 0}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (148, '2026-11-30 21:03:17.126448', 'USR-004', 'compras', 'Guardó orden de compra en borrador', 'ordenes_compra', 'OC-0006', '{"total": 1100}');
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (149, '2026-11-30 21:03:32.96741', 'USR-004', 'seguridad', 'Cambió su contraseña', 'credenciales', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (150, '2026-11-30 21:03:39.108259', 'USR-004', 'seguridad', 'Cambió su contraseña', 'credenciales', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (151, '2026-11-30 21:04:55.9324', 'USR-003', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-003', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (152, '2026-11-30 21:10:11.667846', 'USR-004', 'seguridad', 'Inicio de sesión', 'usuarios', 'USR-004', NULL);
INSERT INTO seguridad.auditoria (cod_auditoria, fecha_hora, cod_usuario, modulo, accion, entidad, id_registro, detalle) OVERRIDING SYSTEM VALUE VALUES (153, '2026-11-30 21:11:44.52928', NULL, 'poblacion', 'Ejecutó procedimiento de población', 'sp_poblar_novatech', NULL, '{"pedidos": 25, "clientes": 8, "entregados": 14}');


--
-- Data for Name: credenciales; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-003', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-004', '$2b$10$JGgcJRI2b68B7afXLl8DpOKVhiFK8nsvGzWwYGISBClE17FP4WQEy', 0, NULL, '2026-11-30 21:03:38.884578+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-007', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-005', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-002', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-006', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-008', '$2b$10$S8DhXxxm95Y./ke6iezeJ.njHQTBPFOk6gSds5liZ74u38.yMNQIa', 0, NULL, '2026-11-30 19:53:22.313558+00');
INSERT INTO seguridad.credenciales (cod_usuario, hash_clave, intentos_fallidos, bloqueado_hasta, actualizado) VALUES ('USR-001', '$2b$10$7EKJeT7DDGh1S0DmICB89Oud4WOSHHhqzMOsKoOHuqfbCgARvklgS', 0, NULL, '2026-11-30 18:36:11.490227+00');


--
-- Data for Name: permisos; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-001', 'Ventas', 'Registrar pedido', NULL);
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-002', 'Compras', 'Aprobar orden de compra', NULL);
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-M1', 'm1', 'Acceder al módulo', 'Pedidos y Ventas');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-M2', 'm2', 'Acceder al módulo', 'Inventario y Almacén');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-M3', 'm3', 'Acceder al módulo', 'Abastecimiento y Proveedores');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-M4', 'm4', 'Acceder al módulo', 'Finanzas y Pagos');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-M5', 'm5', 'Acceder al módulo', 'Clientes y CRM');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-ADM', 'admin', 'Acceder al módulo', 'Administración');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-PRIV', 'priv', 'Acceder al módulo', 'Privacidad y auditoría');
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES ('PER-IA', 'ia', 'Acceder al módulo', 'Inteligencia artificial');


--
-- Data for Name: roles; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-VEN', 'Personal de Ventas', 'Registra y confirma pedidos', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-GER', 'Gerente', 'Aprueba compras y consulta reportes', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-ADM', 'Administrador', 'Gestiona usuarios, permisos y supervisa el sistema', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-ALM', 'Almacenero', 'Gestiona entradas, salidas, preparación y despacho', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-COM', 'Personal de compras', 'Gestiona proveedores y órdenes de compra', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-FIN', 'Personal financiero', 'Gestiona cobros, comprobantes y conciliación', 'ACTIVO');
INSERT INTO seguridad.roles (cod_rol, nombre, descripcion, estado) VALUES ('ROL-CRM', 'Atención al cliente', 'Gestiona clientes, consentimientos y tickets', 'ACTIVO');


--
-- Data for Name: rol_permisos; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-VEN', 'PER-001');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-002');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-PRIV');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-M5');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-M4');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-M3');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-M2');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-GER', 'PER-M1');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-PRIV');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-ADM');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-M5');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-M4');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-M3');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-M2');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ADM', 'PER-M1');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ALM', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ALM', 'PER-M3');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-ALM', 'PER-M2');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-COM', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-COM', 'PER-M3');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-COM', 'PER-M2');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-FIN', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-FIN', 'PER-M4');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-FIN', 'PER-M1');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-CRM', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-CRM', 'PER-PRIV');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-CRM', 'PER-M5');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-VEN', 'PER-IA');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-VEN', 'PER-M1');
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso) VALUES ('ROL-VEN', 'PER-M5');


--
-- Data for Name: usuario_roles; Type: TABLE DATA; Schema: seguridad; Owner: -
--

INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-001', 'ROL-VEN', '2026-11-02 04:37:15.975734');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-002', 'ROL-GER', '2026-11-02 04:37:15.975734');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-003', 'ROL-FIN', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-004', 'ROL-ADM', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-005', 'ROL-ALM', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-006', 'ROL-COM', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-007', 'ROL-CRM', '2026-11-30 18:36:11.490227');
INSERT INTO seguridad.usuario_roles (cod_usuario, cod_rol, fecha_asignacion) VALUES ('USR-008', 'ROL-VEN', '2026-11-30 19:17:00.186847');


--
-- Data for Name: cupon_categoria; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.cupon_categoria (codigo, cod_categoria) VALUES ('BIENVENIDA15', 'CAT-AUD');


--
-- Data for Name: cupon_producto; Type: TABLE DATA; Schema: ventas; Owner: -
--



--
-- Data for Name: pedido_cupon; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.pedido_cupon (cod_pedido, codigo, monto_descuento, estado_uso) VALUES ('PED-0001', 'BIENVENIDA15', 15.00, 'CONSUMIDO');
INSERT INTO ventas.pedido_cupon (cod_pedido, codigo, monto_descuento, estado_uso) VALUES ('PED-0004', 'BIENVENIDA15', 15.00, 'APLICADO');


--
-- Data for Name: pedido_promocion; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.pedido_promocion (cod_pedido, cod_promocion, monto_descuento) VALUES ('PED-0001', 'PRM-001', 18.99);
INSERT INTO ventas.pedido_promocion (cod_pedido, cod_promocion, monto_descuento) VALUES ('PED-0005', 'PRO-0001', 46.79);


--
-- Data for Name: promocion_categoria; Type: TABLE DATA; Schema: ventas; Owner: -
--



--
-- Data for Name: promocion_producto; Type: TABLE DATA; Schema: ventas; Owner: -
--

INSERT INTO ventas.promocion_producto (cod_promocion, cod_producto) VALUES ('PRM-001', 'PRD-001');


--
-- Name: resultados_cod_resultado_seq; Type: SEQUENCE SET; Schema: ia; Owner: -
--

SELECT pg_catalog.setval('ia.resultados_cod_resultado_seq', 18, true);


--
-- Name: seq_movimientos; Type: SEQUENCE SET; Schema: inventario; Owner: -
--

SELECT pg_catalog.setval('inventario.seq_movimientos', 68, true);


--
-- Name: auditoria_cod_auditoria_seq; Type: SEQUENCE SET; Schema: seguridad; Owner: -
--

SELECT pg_catalog.setval('seguridad.auditoria_cod_auditoria_seq', 153, true);


--
-- PostgreSQL database dump complete
--




SET session_replication_role = DEFAULT;
