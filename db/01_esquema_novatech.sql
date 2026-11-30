-- =====================================================================
-- ERP Novatech · Script de la base de datos (estructura)
-- Sistemas de Información Integrados · UPAO 2026-20 · generado el 2026-11-30
-- Esquemas: seguridad, ventas, inventario, compras, finanzas, crm, ia, poblacion
-- Tablas, claves, restricciones, índices, secuencias, funciones y triggers
-- del modelo relacional desplegado en Supabase (PostgreSQL 17).
-- Ejecutar sobre una base PostgreSQL vacía. Después: 02_poblacion_datos.sql.
-- =====================================================================

-- Rol que usa la API del prototipo (la política de seguridad de credenciales lo nombra).
-- Se crea sin contraseña ni inicio de sesión; en producción se le asignan aparte.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_api') THEN CREATE ROLE erp_api NOLOGIN; END IF;
END $$;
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
SET row_security = off;

--
-- Name: compras; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA compras;


--
-- Name: crm; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA crm;


--
-- Name: finanzas; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA finanzas;


--
-- Name: ia; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA ia;


--
-- Name: SCHEMA ia; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA ia IS 'Funciones de IA del prototipo: datos históricos de demostración y registro de resultados.';


--
-- Name: inventario; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA inventario;


--
-- Name: poblacion; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA poblacion;


--
-- Name: SCHEMA poblacion; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA poblacion IS 'Procedimientos para poblar la base de datos del ERP con datos de prueba coherentes.';


--
-- Name: seguridad; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA seguridad;


--
-- Name: ventas; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA ventas;


--
-- Name: fn_asignaciones_propagar(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_asignaciones_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE compras.solicitudes_reposicion SET estado = estado
WHERE cod_solicitud IN (CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_solicitud ELSE OLD.cod_solicitud END,
CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_solicitud ELSE NEW.cod_solicitud END);
RETURN NULL;
END;
$$;


--
-- Name: fn_decisiones_aplicar(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_decisiones_aplicar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE compras.ordenes_compra SET estado = CASE WHEN NEW.resultado = 'APROBADA' THEN 'LISTA_ENVIO' ELSE 'RECHAZADA' END
WHERE cod_orden = NEW.cod_orden;
RETURN NULL;
END;
$$;


--
-- Name: fn_decisiones_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_decisiones_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_detalle_recepcion_propagar(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_detalle_recepcion_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE compras.lineas_compra SET cantidad_recibida_conforme = cantidad_recibida_conforme
WHERE cod_orden = NEW.cod_orden AND num_linea = NEW.num_linea_compra;
RETURN NULL;
END;
$$;


--
-- Name: fn_detalle_recepcion_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_detalle_recepcion_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_incidencias_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_incidencias_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM compras.detalle_recepcion_compra
WHERE cod_recepcion = NEW.cod_recepcion AND num_linea = NEW.num_linea_recepcion AND cantidad_defectuosa > 0) THEN
RAISE EXCEPTION 'Solo se reporta una incidencia en una línea recibida con unidades defectuosas';
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_lineas_propagar(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_lineas_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_lineas_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_lineas_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_ofertas_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_ofertas_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF (NEW.ruc, NEW.cod_producto) IS DISTINCT FROM (OLD.ruc, OLD.cod_producto)
AND EXISTS (SELECT 1 FROM compras.lineas_compra WHERE cod_oferta = OLD.cod_oferta) THEN
RAISE EXCEPTION 'La oferta % ya se usa en órdenes: su proveedor y producto no cambian', OLD.cod_oferta;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_ordenes_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_ordenes_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_solicitudes_reglas(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_solicitudes_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF TG_OP = 'UPDATE' AND (NEW.cod_producto, NEW.cod_almacen) IS DISTINCT FROM (OLD.cod_producto, OLD.cod_almacen)
AND EXISTS (SELECT 1 FROM compras.asignaciones_reposicion WHERE cod_solicitud = OLD.cod_solicitud) THEN
RAISE EXCEPTION 'La solicitud % ya está asignada: su producto y almacén no cambian', OLD.cod_solicitud;
END IF;
SELECT coalesce(sum(cantidad_comprometida), 0) INTO NEW.cantidad_comprometida
FROM compras.asignaciones_reposicion WHERE cod_solicitud = NEW.cod_solicitud;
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


--
-- Name: fn_validar_asignacion(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_validar_asignacion() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_validar_oferta_linea(); Type: FUNCTION; Schema: compras; Owner: -
--

CREATE FUNCTION compras.fn_validar_oferta_linea() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_clientes_reglas(); Type: FUNCTION; Schema: crm; Owner: -
--

CREATE FUNCTION crm.fn_clientes_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_envios_campania_reglas(); Type: FUNCTION; Schema: crm; Owner: -
--

CREATE FUNCTION crm.fn_envios_campania_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_preferencias_reglas(); Type: FUNCTION; Schema: crm; Owner: -
--

CREATE FUNCTION crm.fn_preferencias_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF NOT NEW.acepta AND EXISTS (SELECT 1 FROM crm.clientes WHERE cod_cliente = NEW.cod_cliente AND cod_canal_preferido = NEW.cod_canal) THEN
RAISE EXCEPTION 'El canal % es el preferido del cliente %: cambie primero el canal preferido', NEW.cod_canal, NEW.cod_cliente;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_seguimientos_propagar(); Type: FUNCTION; Schema: crm; Owner: -
--

CREATE FUNCTION crm.fn_seguimientos_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE crm.tickets SET fecha_ultima_actualizacion = NEW.fecha WHERE cod_ticket = NEW.cod_ticket;
RETURN NULL;
END;
$$;


--
-- Name: fn_tickets_estado(); Type: FUNCTION; Schema: crm; Owner: -
--

CREATE FUNCTION crm.fn_tickets_estado() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_abonos_reembolso_propagar(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_abonos_reembolso_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE finanzas.reembolsos SET estado = estado
WHERE cod_reembolso IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_reembolso ELSE NEW.cod_reembolso END,
CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_reembolso ELSE OLD.cod_reembolso END);
RETURN NULL;
END;
$$;


--
-- Name: fn_abonos_reembolso_subtipo(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_abonos_reembolso_subtipo() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
AND (o.tipo_operacion <> 'ABONO_REEMBOLSO' OR o.sentido <> 'EGRESO')) THEN
RAISE EXCEPTION 'La operación % debe ser de tipo ABONO_REEMBOLSO con sentido EGRESO', NEW.cod_operacion;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_comprobantes_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_comprobantes_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_conciliacion_propagar(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_conciliacion_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE finanzas.movimientos_bancarios SET estado_conciliacion = estado_conciliacion
WHERE cod_movimiento_bancario IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_movimiento_bancario ELSE NEW.cod_movimiento_bancario END,
CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_movimiento_bancario ELSE OLD.cod_movimiento_bancario END);
RETURN NULL;
END;
$$;


--
-- Name: fn_conciliaciones_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_conciliaciones_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_cuentas_por_pagar_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_cuentas_por_pagar_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_detalle_comprobante_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_detalle_comprobante_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_detalle_factura_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_detalle_factura_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_movimientos_bancarios_estado(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_movimientos_bancarios_estado() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_operaciones_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_operaciones_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_otros_movimientos_financieros_subtipo(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_otros_movimientos_financieros_subtipo() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
AND (o.tipo_operacion <> 'OTRO')) THEN
RAISE EXCEPTION 'La operación % debe ser de tipo OTRO', NEW.cod_operacion;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_pagos_proveedor_propagar(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_pagos_proveedor_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE finanzas.cuentas_por_pagar SET estado = estado
WHERE cod_cuenta_pagar IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_cuenta_pagar ELSE NEW.cod_cuenta_pagar END,
CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_cuenta_pagar ELSE OLD.cod_cuenta_pagar END);
RETURN NULL;
END;
$$;


--
-- Name: fn_pagos_proveedor_subtipo(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_pagos_proveedor_subtipo() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
AND (o.tipo_operacion <> 'PAGO_PROVEEDOR' OR o.sentido <> 'EGRESO')) THEN
RAISE EXCEPTION 'La operación % debe ser de tipo PAGO_PROVEEDOR con sentido EGRESO', NEW.cod_operacion;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_reembolsos_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_reembolsos_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_transacciones_pago_propagar(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_transacciones_pago_propagar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE ventas.pedidos SET estado_pago = estado_pago
WHERE cod_pedido IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_pedido ELSE NEW.cod_pedido END,
CASE WHEN TG_OP = 'INSERT' THEN NEW.cod_pedido ELSE OLD.cod_pedido END);
RETURN NULL;
END;
$$;


--
-- Name: fn_transacciones_pago_reglas(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_transacciones_pago_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_transacciones_pago_subtipo(); Type: FUNCTION; Schema: finanzas; Owner: -
--

CREATE FUNCTION finanzas.fn_transacciones_pago_subtipo() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF EXISTS (SELECT 1 FROM finanzas.operaciones_financieras o WHERE o.cod_operacion = NEW.cod_operacion
AND (o.tipo_operacion <> 'TRANSACCION_PAGO' OR o.sentido <> 'INGRESO')) THEN
RAISE EXCEPTION 'La operación % debe ser de tipo TRANSACCION_PAGO con sentido INGRESO', NEW.cod_operacion;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_conteos_generar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_conteos_generar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_conteos_reglas(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_conteos_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_despachos_generar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_despachos_generar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_despachos_validar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_despachos_validar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF NOT EXISTS (SELECT 1 FROM ventas.pedidos WHERE cod_pedido = NEW.cod_pedido AND cod_almacen IS NOT NULL
AND estado_pedido IN ('CONFIRMADO', 'EN_PREPARACION', 'EMBALADO')) THEN
RAISE EXCEPTION 'El pedido % debe estar confirmado y tener almacén para despacharse', NEW.cod_pedido;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_existencias_derivados(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_existencias_derivados() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_movimientos_inmutables(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_movimientos_inmutables() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
RAISE EXCEPTION 'El kárdex no se modifica ni se borra: registre un movimiento de corrección';
END;
$$;


--
-- Name: fn_recepciones_devolucion_generar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_recepciones_devolucion_generar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_recepciones_devolucion_validar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_recepciones_devolucion_validar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_reservas_existencias(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_reservas_existencias() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_reservas_reglas(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_reservas_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_transferencias_generar(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_transferencias_generar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_transferencias_reglas(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_transferencias_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
IF TG_OP = 'UPDATE' AND OLD.estado <> 'BORRADOR' AND
(NEW.estado <> OLD.estado OR (NEW.cod_producto, NEW.cod_almacen_origen, NEW.cod_almacen_destino, NEW.cantidad)
IS DISTINCT FROM (OLD.cod_producto, OLD.cod_almacen_origen, OLD.cod_almacen_destino, OLD.cantidad)) THEN
RAISE EXCEPTION 'La transferencia % ya está % y no se modifica', NEW.cod_transferencia, OLD.estado;
END IF;
RETURN NEW;
END;
$$;


--
-- Name: fn_validar_movimiento(); Type: FUNCTION; Schema: inventario; Owner: -
--

CREATE FUNCTION inventario.fn_validar_movimiento() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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
IF NEW.cod_despacho IS NOT NULL THEN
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


--
-- Name: fn_siguiente(text, text, text, integer); Type: FUNCTION; Schema: poblacion; Owner: -
--

CREATE FUNCTION poblacion.fn_siguiente(p_tabla text, p_columna text, p_prefijo text, p_ancho integer DEFAULT 4) RETURNS text
    LANGUAGE plpgsql
    AS $_$
DECLARE v_n INT;
BEGIN
  EXECUTE format('SELECT coalesce(max(nullif(regexp_replace(%I, ''\D'', '''', ''g''), '''')::int), 0) + 1 FROM %s WHERE %I LIKE $1',
                 p_columna, p_tabla, p_columna)
     INTO v_n USING p_prefijo || '-%';
  RETURN p_prefijo || '-' || lpad(v_n::text, p_ancho, '0');
END $_$;


--
-- Name: sp_asegurar_stock(text, text, integer); Type: PROCEDURE; Schema: poblacion; Owner: -
--

CREATE PROCEDURE poblacion.sp_asegurar_stock(IN p_producto text, IN p_almacen text, IN p_necesario integer)
    LANGUAGE plpgsql
    AS $$
DECLARE v_disp INT;
BEGIN
  -- Se inserta solo si no existe: un ON CONFLICT evaluaría antes el trigger y la restricción de stock disponible
  IF NOT EXISTS (SELECT 1 FROM inventario.existencias WHERE cod_producto = p_producto AND cod_almacen = p_almacen) THEN
    INSERT INTO inventario.existencias (cod_producto, cod_almacen, stock_fisico) VALUES (p_producto, p_almacen, 0);
  END IF;
  SELECT stock_disponible INTO v_disp FROM inventario.existencias WHERE cod_producto = p_producto AND cod_almacen = p_almacen;
  IF v_disp < p_necesario THEN
    INSERT INTO inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, origen, cod_producto, cod_almacen)
    VALUES ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'ENTRADA', p_necesario - v_disp + 20,
            'Reposición automática del procedimiento de población', 'MANUAL', p_producto, p_almacen);
  END IF;
END $$;


--
-- Name: sp_poblar_novatech(integer, integer); Type: PROCEDURE; Schema: poblacion; Owner: -
--

CREATE PROCEDURE poblacion.sp_poblar_novatech(IN p_clientes integer DEFAULT 10, IN p_pedidos integer DEFAULT 30)
    LANGUAGE plpgsql
    AS $$
DECLARE
  nombres   TEXT[] := ARRAY['Andrea','Bruno','Camila','Daniel','Elena','Fernando','Gabriela','Hugo','Isabel','Javier','Karina','Luis','Mónica','Nicolás','Olga','Pablo','Rocío','Sergio','Teresa','Víctor'];
  apellidos TEXT[] := ARRAY['Alva','Benites','Castillo','Díaz','Espinoza','Flores','García','Huamán','Ibáñez','Jiménez','León','Mendoza','Núñez','Ortiz','Paredes','Quispe','Ríos','Salazar','Torres','Vásquez'];
  calles    TEXT[] := ARRAY['Av. España','Av. América Norte','Jr. Pizarro','Av. Larco','Calle Los Pinos','Av. Húsares de Junín','Jr. Orbegoso','Av. Mansiche'];
  distritos TEXT[] := ARRAY['Trujillo','Víctor Larco','La Esperanza','El Porvenir','Huanchaco'];
  v_cli TEXT; v_doc TEXT; v_nom TEXT; v_ape TEXT; v_ped TEXT; v_op TEXT; v_des TEXT;
  v_fecha TIMESTAMP; v_mod TEXT; v_dir INT; v_n INT; v_sub NUMERIC; v_dest INT;
  r RECORD; i INT; j INT; v_lineas INT; v_cant INT;
  c_clientes INT := 0; c_pedidos INT := 0; c_entregados INT := 0;
BEGIN
  IF p_clientes < 0 OR p_pedidos < 0 THEN RAISE EXCEPTION 'Las cantidades deben ser positivas'; END IF;

  FOR i IN 1..p_clientes LOOP
    v_cli := poblacion.fn_siguiente('crm.clientes', 'cod_cliente', 'CLI', 3);
    v_nom := nombres[1 + floor(random() * array_length(nombres, 1))::int];
    v_ape := apellidos[1 + floor(random() * array_length(apellidos, 1))::int] || ' ' || apellidos[1 + floor(random() * array_length(apellidos, 1))::int];
    v_doc := (60000000 + floor(random() * 9999999))::text;
    CONTINUE WHEN EXISTS (SELECT 1 FROM crm.clientes WHERE tipo_documento = 'DNI' AND numero_documento = v_doc);
    INSERT INTO crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono, cod_canal_preferido)
    VALUES (v_cli, 'PERSONA_NATURAL', 'DNI', v_doc, v_nom || ' ' || v_ape,
            lower(translate(v_nom || '.' || split_part(v_ape, ' ', 1), 'áéíóúñ', 'aeioun')) || substr(v_doc, 5) || '@mail.com',
            '9' || (10000000 + floor(random() * 89999999))::text, 'CAN-MAIL');
    INSERT INTO crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, es_principal)
    VALUES (v_cli, 1, calles[1 + floor(random() * array_length(calles, 1))::int], (100 + floor(random() * 1900))::text,
            distritos[1 + floor(random() * array_length(distritos, 1))::int], 'Trujillo', true);
    INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen) VALUES (v_cli, 'CAN-MAIL', true, 'Procedimiento de población');
    INSERT INTO crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen) VALUES (v_cli, 'CAN-WSP', random() < 0.6, 'Procedimiento de población');
    c_clientes := c_clientes + 1;
  END LOOP;

  FOR i IN 1..p_pedidos LOOP
    SELECT c.cod_cliente INTO v_cli FROM crm.clientes c WHERE c.estado = 'ACTIVO' ORDER BY random() LIMIT 1;
    EXIT WHEN v_cli IS NULL;
    v_fecha := now() - (floor(random() * 90) || ' days')::interval - (floor(random() * 10) || ' hours')::interval;
    v_mod := CASE WHEN random() < 0.75 THEN 'DOMICILIO' ELSE 'RETIRO' END;
    SELECT min(num_direccion) INTO v_dir FROM crm.direcciones_cliente WHERE cod_cliente = v_cli;
    IF v_mod = 'DOMICILIO' AND v_dir IS NULL THEN v_mod := 'RETIRO'; END IF;

    v_ped := poblacion.fn_siguiente('ventas.pedidos', 'cod_pedido', 'PED');
    INSERT INTO ventas.pedidos (cod_pedido, fecha_creacion, modalidad_entrega, canal_origen, cod_cliente, num_direccion, cod_almacen)
    VALUES (v_ped, v_fecha, v_mod, CASE WHEN random() < 0.6 THEN 'TIENDA_WEB' ELSE 'INTERNO' END, v_cli, CASE WHEN v_mod = 'DOMICILIO' THEN v_dir END, 'ALM-TRU');
    UPDATE ventas.pedidos SET id_externo = 'WEB-P' || substr(v_ped, 5) WHERE cod_pedido = v_ped AND canal_origen = 'TIENDA_WEB';

    v_lineas := 1 + floor(random() * 3)::int; j := 0;
    FOR r IN SELECT cod_producto, precio_venta FROM inventario.productos WHERE estado = 'ACTIVO' ORDER BY random() LIMIT v_lineas LOOP
      j := j + 1; v_cant := 1 + floor(random() * 3)::int;
      INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cod_producto) VALUES (v_ped, j, v_cant, r.precio_venta, r.cod_producto);
    END LOOP;
    SELECT sum(cantidad_solicitada * precio_unitario) INTO v_sub FROM ventas.detalle_pedido WHERE cod_pedido = v_ped;
    UPDATE ventas.pedidos SET subtotal = v_sub, total = v_sub WHERE cod_pedido = v_ped;
    c_pedidos := c_pedidos + 1;

    v_dest := floor(random() * 100)::int;
    CONTINUE WHEN v_dest < 15;
    UPDATE ventas.pedidos SET estado_pedido = 'PENDIENTE_PAGO' WHERE cod_pedido = v_ped;
    CONTINUE WHEN v_dest < 30;

    v_op := poblacion.fn_siguiente('finanzas.operaciones_financieras', 'cod_operacion', 'OPF');
    INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
    VALUES (v_op, v_fecha + interval '20 minutes', v_sub, 'INGRESO', (ARRAY['TARJETA','TRANSFERENCIA','BILLETERA'])[1 + floor(random() * 3)::int], 'POB-' || substr(v_ped, 5), 'TRANSACCION_PAGO', 'CTA-BCP-01');
    INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES (v_op, 'Pasarela web', 'POB-' || substr(v_ped, 5), 'PAGADO', v_ped);

    FOR r IN SELECT num_linea, cod_producto, cantidad_solicitada FROM ventas.detalle_pedido WHERE cod_pedido = v_ped LOOP
      CALL poblacion.sp_asegurar_stock(r.cod_producto, 'ALM-TRU', r.cantidad_solicitada);
    END LOOP;
    UPDATE ventas.pedidos SET estado_pedido = 'CONFIRMADO' WHERE cod_pedido = v_ped;
    FOR r IN SELECT num_linea, cod_producto, cantidad_solicitada FROM ventas.detalle_pedido WHERE cod_pedido = v_ped LOOP
      INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, cod_producto, cod_almacen, cod_pedido, num_linea)
      VALUES ('RES-' || v_ped || '-' || r.num_linea, 'CONFIRMADA', r.cantidad_solicitada, r.cod_producto, 'ALM-TRU', v_ped, r.num_linea);
    END LOOP;
    CONTINUE WHEN v_dest < 40;

    UPDATE ventas.pedidos SET estado_pedido = 'EMBALADO', fecha_embalaje = v_fecha + interval '1 day' WHERE cod_pedido = v_ped;
    v_des := poblacion.fn_siguiente('inventario.despachos', 'cod_despacho', 'DES');
    INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido)
    VALUES (v_des, v_fecha + interval '1 day 4 hours', (ARRAY['Olva Courier','Shalom','Serpost'])[1 + floor(random() * 3)::int], 'GUIA-' || substr(v_ped, 5), v_ped);
    CONTINUE WHEN v_dest < 50;

    UPDATE ventas.pedidos SET estado_pedido = 'ENTREGADO', fecha_entrega = v_fecha + interval '3 days', referencia_entrega = 'Recibido por el titular'
    WHERE cod_pedido = v_ped;
    c_entregados := c_entregados + 1;
  END LOOP;

  INSERT INTO seguridad.auditoria (cod_usuario, modulo, accion, entidad, id_registro, detalle)
  VALUES (NULL, 'poblacion', 'Ejecutó procedimiento de población', 'sp_poblar_novatech', NULL,
          jsonb_build_object('clientes', c_clientes, 'pedidos', c_pedidos, 'entregados', c_entregados));
  RAISE NOTICE 'Población terminada: % clientes, % pedidos (% entregados).', c_clientes, c_pedidos, c_entregados;
END $$;


--
-- Name: PROCEDURE sp_poblar_novatech(IN p_clientes integer, IN p_pedidos integer); Type: COMMENT; Schema: poblacion; Owner: -
--

COMMENT ON PROCEDURE poblacion.sp_poblar_novatech(IN p_clientes integer, IN p_pedidos integer) IS 'Genera clientes y pedidos de prueba recorriendo el flujo real (borrador, pago, confirmación, despacho, entrega) bajo las reglas del modelo.';


--
-- Name: fn_auditoria_solo_insercion(); Type: FUNCTION; Schema: seguridad; Owner: -
--

CREATE FUNCTION seguridad.fn_auditoria_solo_insercion() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
RAISE EXCEPTION 'La auditoría es de solo inserción: no se modifica ni se borra';
END;
$$;


--
-- Name: fn_cupones_derivados(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_cupones_derivados() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_detalle_devolucion_estado(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_detalle_devolucion_estado() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE ventas.solicitudes_devolucion SET estado = estado
WHERE cod_devolucion = CASE WHEN TG_OP = 'DELETE' THEN OLD.cod_devolucion ELSE NEW.cod_devolucion END;
RETURN NULL;
END;
$$;


--
-- Name: fn_detalle_devolucion_reglas(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_detalle_devolucion_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_pedido_cupon_contar(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_pedido_cupon_contar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
UPDATE ventas.cupones SET usos_contabilizados = usos_contabilizados WHERE codigo IN (CASE WHEN TG_OP = 'DELETE' THEN OLD.codigo ELSE NEW.codigo END);
RETURN NULL;
END;
$$;


--
-- Name: fn_pedido_cupon_validar(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_pedido_cupon_validar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_pedido_promocion_validar(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_pedido_promocion_validar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_pedidos_reglas(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_pedidos_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


--
-- Name: fn_solicitudes_devolucion_reglas(); Type: FUNCTION; Schema: ventas; Owner: -
--

CREATE FUNCTION ventas.fn_solicitudes_devolucion_reglas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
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


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: asignaciones_reposicion; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.asignaciones_reposicion (
    cod_orden character varying(20) NOT NULL,
    num_linea_compra integer NOT NULL,
    cod_solicitud character varying(20) NOT NULL,
    cantidad_comprometida integer NOT NULL,
    CONSTRAINT ck_asignaciones_reposicion_cantidad_comprometida CHECK ((cantidad_comprometida > 0))
);


--
-- Name: TABLE asignaciones_reposicion; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.asignaciones_reposicion IS 'Relación N:M ASIGNA con la cantidad comprometida.';


--
-- Name: decisiones_aprobacion; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.decisiones_aprobacion (
    cod_decision character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resultado character varying(30) NOT NULL,
    motivo character varying(255),
    cod_orden character varying(20) NOT NULL,
    cod_usuario character varying(20) NOT NULL,
    CONSTRAINT ck_decisiones_aprobacion_regla1 CHECK ((((resultado)::text <> 'RECHAZADA'::text) OR (motivo IS NOT NULL))),
    CONSTRAINT ck_decisiones_aprobacion_resultado CHECK (((resultado)::text = ANY ((ARRAY['APROBADA'::character varying, 'RECHAZADA'::character varying])::text[])))
);


--
-- Name: TABLE decisiones_aprobacion; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.decisiones_aprobacion IS 'Aprobaciones o rechazos de órdenes.';


--
-- Name: detalle_recepcion_compra; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.detalle_recepcion_compra (
    cod_recepcion character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad_recibida integer NOT NULL,
    cantidad_conforme integer NOT NULL,
    cantidad_defectuosa integer NOT NULL,
    cod_orden character varying(20) NOT NULL,
    num_linea_compra integer NOT NULL,
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_conforme CHECK ((cantidad_conforme >= 0)),
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_defectuosa CHECK ((cantidad_defectuosa >= 0)),
    CONSTRAINT ck_detalle_recepcion_compra_cantidad_recibida CHECK ((cantidad_recibida > 0)),
    CONSTRAINT ck_detalle_recepcion_compra_regla1 CHECK ((cantidad_recibida = (cantidad_conforme + cantidad_defectuosa)))
);


--
-- Name: TABLE detalle_recepcion_compra; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.detalle_recepcion_compra IS 'Cantidades recibidas por línea.';


--
-- Name: incidencias_recepcion; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.incidencias_recepcion (
    cod_incidencia character varying(20) NOT NULL,
    descripcion text NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cod_recepcion character varying(20) NOT NULL,
    num_linea_recepcion integer NOT NULL
);


--
-- Name: TABLE incidencias_recepcion; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.incidencias_recepcion IS 'Mercadería defectuosa reportada (sin stock).';


--
-- Name: lineas_compra; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.lineas_compra (
    cod_orden character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad integer NOT NULL,
    precio_unitario numeric(12,2) NOT NULL,
    cantidad_recibida_conforme integer DEFAULT 0 NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_oferta character varying(20),
    CONSTRAINT ck_lineas_compra_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_lineas_compra_precio_unitario CHECK ((precio_unitario > (0)::numeric)),
    CONSTRAINT ck_lineas_compra_regla1 CHECK (((cantidad_recibida_conforme >= 0) AND (cantidad_recibida_conforme <= cantidad)))
);


--
-- Name: TABLE lineas_compra; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.lineas_compra IS 'Productos de una orden de compra.';


--
-- Name: COLUMN lineas_compra.cantidad_recibida_conforme; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON COLUMN compras.lineas_compra.cantidad_recibida_conforme IS 'Derivado: suma de cantidades conformes recibidas.';


--
-- Name: ofertas_proveedor; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.ofertas_proveedor (
    cod_oferta character varying(20) NOT NULL,
    precio_unitario numeric(12,2) NOT NULL,
    cantidad_minima integer DEFAULT 0 NOT NULL,
    plazo_entrega_dias integer NOT NULL,
    cond_pago character varying(255) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    ruc character(11) NOT NULL,
    cod_producto character varying(20) NOT NULL,
    CONSTRAINT ck_ofertas_proveedor_cantidad_minima CHECK ((cantidad_minima >= 0)),
    CONSTRAINT ck_ofertas_proveedor_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_ofertas_proveedor_plazo_entrega_dias CHECK ((plazo_entrega_dias >= 0)),
    CONSTRAINT ck_ofertas_proveedor_precio_unitario CHECK ((precio_unitario > (0)::numeric)),
    CONSTRAINT ck_ofertas_proveedor_regla1 CHECK ((fecha_fin >= fecha_inicio))
);


--
-- Name: TABLE ofertas_proveedor; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.ofertas_proveedor IS 'Condiciones con que un proveedor vende un producto.';


--
-- Name: ordenes_compra; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.ordenes_compra (
    cod_orden character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    entrega_prevista date NOT NULL,
    cond_pago character varying(255) NOT NULL,
    importe_total numeric(12,2) NOT NULL,
    estado character varying(30) DEFAULT 'BORRADOR'::character varying NOT NULL,
    fecha_envio timestamp without time zone,
    referencia_envio character varying(100),
    fecha_cancelacion timestamp without time zone,
    motivo_cancelacion character varying(255),
    ruc character(11) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    cod_umbral character varying(20),
    CONSTRAINT ck_ordenes_compra_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PENDIENTE_APROBACION'::character varying, 'RECHAZADA'::character varying, 'LISTA_ENVIO'::character varying, 'ENVIADA'::character varying, 'PARCIALMENTE_RECIBIDA'::character varying, 'RECIBIDA'::character varying, 'CERRADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT ck_ordenes_compra_importe_total CHECK ((importe_total >= (0)::numeric)),
    CONSTRAINT ck_ordenes_compra_regla1 CHECK ((((estado)::text <> ALL ((ARRAY['ENVIADA'::character varying, 'PARCIALMENTE_RECIBIDA'::character varying, 'RECIBIDA'::character varying, 'CERRADA'::character varying])::text[])) OR (fecha_envio IS NOT NULL))),
    CONSTRAINT ck_ordenes_compra_regla2 CHECK ((((estado)::text <> 'CANCELADA'::text) OR ((fecha_cancelacion IS NOT NULL) AND (motivo_cancelacion IS NOT NULL))))
);


--
-- Name: TABLE ordenes_compra; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.ordenes_compra IS 'Pedido formal a un proveedor para un almacén.';


--
-- Name: proveedores; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.proveedores (
    ruc character(11) NOT NULL,
    razon_social character varying(150) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    nombre_contacto character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    telefono character varying(20) NOT NULL,
    calle character varying(150) NOT NULL,
    numero character varying(20) NOT NULL,
    distrito character varying(100) NOT NULL,
    ciudad character varying(100) NOT NULL,
    cond_pago character varying(255) NOT NULL,
    cond_entrega character varying(255) NOT NULL,
    CONSTRAINT ck_proveedores_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_proveedores_ruc CHECK ((ruc ~ '^[0-9]{11}$'::text))
);


--
-- Name: TABLE proveedores; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.proveedores IS 'Empresas a las que se compra.';


--
-- Name: recepciones_compra; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.recepciones_compra (
    cod_recepcion character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cod_orden character varying(20) NOT NULL
);


--
-- Name: TABLE recepciones_compra; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.recepciones_compra IS 'Llegada total o parcial de mercadería.';


--
-- Name: solicitudes_reposicion; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.solicitudes_reposicion (
    cod_solicitud character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    motivo character varying(255) NOT NULL,
    estado character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    motivo_descarte character varying(255),
    cantidad_solicitada integer NOT NULL,
    cantidad_comprometida integer DEFAULT 0 NOT NULL,
    cantidad_recibida integer DEFAULT 0 NOT NULL,
    cantidad_pendiente integer GENERATED ALWAYS AS ((cantidad_solicitada - cantidad_recibida)) STORED,
    cod_producto character varying(20) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    CONSTRAINT ck_solicitudes_reposicion_cantidad_solicitada CHECK ((cantidad_solicitada > 0)),
    CONSTRAINT ck_solicitudes_reposicion_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'PARCIALMENTE_EN_COMPRA'::character varying, 'EN_COMPRA'::character varying, 'PARCIALMENTE_ATENDIDA'::character varying, 'ATENDIDA'::character varying, 'DESCARTADA'::character varying])::text[]))),
    CONSTRAINT ck_solicitudes_reposicion_regla1 CHECK (((cantidad_comprometida >= 0) AND (cantidad_comprometida <= cantidad_solicitada))),
    CONSTRAINT ck_solicitudes_reposicion_regla2 CHECK (((cantidad_recibida >= 0) AND (cantidad_recibida <= cantidad_solicitada)))
);


--
-- Name: TABLE solicitudes_reposicion; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.solicitudes_reposicion IS 'Necesidad de reabastecer una existencia.';


--
-- Name: COLUMN solicitudes_reposicion.cantidad_comprometida; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON COLUMN compras.solicitudes_reposicion.cantidad_comprometida IS 'Derivado: suma de asignaciones.';


--
-- Name: COLUMN solicitudes_reposicion.cantidad_recibida; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON COLUMN compras.solicitudes_reposicion.cantidad_recibida IS 'Derivado.';


--
-- Name: umbrales_aprobacion; Type: TABLE; Schema: compras; Owner: -
--

CREATE TABLE compras.umbrales_aprobacion (
    cod_umbral character varying(20) NOT NULL,
    importe numeric(12,2) NOT NULL,
    fecha_vigencia date NOT NULL,
    CONSTRAINT ck_umbrales_aprobacion_importe CHECK ((importe > (0)::numeric))
);


--
-- Name: TABLE umbrales_aprobacion; Type: COMMENT; Schema: compras; Owner: -
--

COMMENT ON TABLE compras.umbrales_aprobacion IS 'Importe a partir del cual una orden requiere aprobación.';


--
-- Name: asignaciones_ticket; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.asignaciones_ticket (
    cod_ticket character varying(20) NOT NULL,
    num_asignacion integer NOT NULL,
    fecha_asignacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cod_usuario character varying(20) NOT NULL
);


--
-- Name: TABLE asignaciones_ticket; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.asignaciones_ticket IS 'Historial de responsables del ticket.';


--
-- Name: campania_producto; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.campania_producto (
    cod_campania character varying(20) NOT NULL,
    cod_producto character varying(20) NOT NULL
);


--
-- Name: TABLE campania_producto; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.campania_producto IS 'Relación N:M DESTACA.';


--
-- Name: campanias; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.campanias (
    cod_campania character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    objetivo text NOT NULL,
    contenido text,
    estado character varying(30) DEFAULT 'BORRADOR'::character varying NOT NULL,
    fecha_inicio timestamp without time zone NOT NULL,
    fecha_fin timestamp without time zone NOT NULL,
    fecha_cancelacion timestamp without time zone,
    motivo_cancelacion character varying(255),
    cod_canal character varying(20) NOT NULL,
    cod_promocion character varying(20),
    codigo_cupon character varying(30),
    CONSTRAINT ck_campanias_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PROGRAMADA'::character varying, 'EN_EJECUCION'::character varying, 'FINALIZADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT ck_campanias_regla1 CHECK ((fecha_fin >= fecha_inicio)),
    CONSTRAINT ck_campanias_regla2 CHECK ((((estado)::text <> 'CANCELADA'::text) OR (motivo_cancelacion IS NOT NULL)))
);


--
-- Name: TABLE campanias; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.campanias IS 'Acciones de marketing.';


--
-- Name: canales_comunicacion; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.canales_comunicacion (
    cod_canal character varying(20) NOT NULL,
    nombre character varying(50) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_canales_comunicacion_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE canales_comunicacion; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.canales_comunicacion IS 'Catálogo de canales (Correo, SMS, WhatsApp, Llamada).';


--
-- Name: clientes; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.clientes (
    cod_cliente character varying(20) NOT NULL,
    tipo_cliente character varying(30) NOT NULL,
    tipo_documento character varying(10) NOT NULL,
    numero_documento character varying(15) NOT NULL,
    nombre_razon_social character varying(150) NOT NULL,
    correo character varying(150),
    telefono character varying(20),
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    fecha_bloqueo timestamp without time zone,
    motivo_bloqueo character varying(255),
    cod_canal_preferido character varying(20),
    CONSTRAINT ck_clientes_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'BLOQUEADO'::character varying])::text[]))),
    CONSTRAINT ck_clientes_regla1 CHECK ((((estado)::text <> 'BLOQUEADO'::text) OR (motivo_bloqueo IS NOT NULL))),
    CONSTRAINT ck_clientes_tipo_cliente CHECK (((tipo_cliente)::text = ANY ((ARRAY['PERSONA_NATURAL'::character varying, 'EMPRESA'::character varying])::text[]))),
    CONSTRAINT ck_clientes_tipo_documento CHECK (((tipo_documento)::text = ANY ((ARRAY['DNI'::character varying, 'RUC'::character varying, 'CE'::character varying, 'PASAPORTE'::character varying])::text[])))
);


--
-- Name: TABLE clientes; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.clientes IS 'Personas o empresas que compran.';


--
-- Name: direcciones_cliente; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.direcciones_cliente (
    cod_cliente character varying(20) NOT NULL,
    num_direccion integer NOT NULL,
    calle character varying(150) NOT NULL,
    numero character varying(10) NOT NULL,
    distrito character varying(100) NOT NULL,
    ciudad character varying(100) NOT NULL,
    referencia character varying(150),
    es_principal boolean DEFAULT false NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVA'::character varying NOT NULL,
    CONSTRAINT ck_direcciones_cliente_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVA'::character varying, 'INACTIVA'::character varying])::text[])))
);


--
-- Name: TABLE direcciones_cliente; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.direcciones_cliente IS 'Direcciones registradas por el cliente.';


--
-- Name: envios_campania; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.envios_campania (
    cod_campania character varying(20) NOT NULL,
    cod_cliente character varying(20) NOT NULL,
    fecha_hora timestamp without time zone,
    estado_envio character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    respuesta_canal character varying(255),
    CONSTRAINT ck_envios_campania_estado_envio CHECK (((estado_envio)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'ENVIADO'::character varying, 'FALLIDO'::character varying])::text[])))
);


--
-- Name: TABLE envios_campania; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.envios_campania IS 'Envío de una campaña a un cliente.';


--
-- Name: preferencias_contacto; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.preferencias_contacto (
    cod_cliente character varying(20) NOT NULL,
    cod_canal character varying(20) NOT NULL,
    acepta boolean NOT NULL,
    origen character varying(50) NOT NULL,
    fecha_hora timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE preferencias_contacto; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.preferencias_contacto IS 'Relación N:M AUTORIZA: consentimiento por canal.';


--
-- Name: resoluciones_ticket; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.resoluciones_ticket (
    cod_ticket character varying(20) NOT NULL,
    num_resolucion integer NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    descripcion_solucion text NOT NULL,
    operaciones_relacionadas text,
    cod_usuario character varying(20) NOT NULL
);


--
-- Name: TABLE resoluciones_ticket; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.resoluciones_ticket IS 'Soluciones registradas para el ticket.';


--
-- Name: seguimientos_ticket; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.seguimientos_ticket (
    cod_ticket character varying(20) NOT NULL,
    num_seguimiento integer NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    comentario text NOT NULL,
    accion character varying(100) NOT NULL,
    estado_nuevo character varying(30) NOT NULL,
    cod_usuario character varying(20) NOT NULL,
    CONSTRAINT ck_seguimientos_ticket_regla1 CHECK (((estado_nuevo)::text = ANY ((ARRAY['ABIERTO'::character varying, 'EN_ATENCION'::character varying, 'EN_ESPERA'::character varying, 'RESUELTO'::character varying, 'CERRADO'::character varying])::text[])))
);


--
-- Name: TABLE seguimientos_ticket; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.seguimientos_ticket IS 'Avances anotados en el ticket.';


--
-- Name: tickets; Type: TABLE; Schema: crm; Owner: -
--

CREATE TABLE crm.tickets (
    cod_ticket character varying(20) NOT NULL,
    tipo character varying(30) NOT NULL,
    canal_origen character varying(30) NOT NULL,
    prioridad character varying(30) NOT NULL,
    estado character varying(30) DEFAULT 'ABIERTO'::character varying NOT NULL,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_ultima_actualizacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_cierre timestamp without time zone,
    asunto character varying(150) NOT NULL,
    descripcion text NOT NULL,
    cod_cliente character varying(20) NOT NULL,
    cod_pedido character varying(20),
    CONSTRAINT ck_tickets_estado CHECK (((estado)::text = ANY ((ARRAY['ABIERTO'::character varying, 'EN_ATENCION'::character varying, 'EN_ESPERA'::character varying, 'RESUELTO'::character varying, 'CERRADO'::character varying])::text[]))),
    CONSTRAINT ck_tickets_prioridad CHECK (((prioridad)::text = ANY ((ARRAY['BAJA'::character varying, 'MEDIA'::character varying, 'ALTA'::character varying, 'CRITICA'::character varying])::text[])))
);


--
-- Name: TABLE tickets; Type: COMMENT; Schema: crm; Owner: -
--

COMMENT ON TABLE crm.tickets IS 'Casos de atención al cliente.';


--
-- Name: abonos_reembolso; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.abonos_reembolso (
    cod_operacion character varying(20) NOT NULL,
    cod_reembolso character varying(20) NOT NULL
);


--
-- Name: TABLE abonos_reembolso; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.abonos_reembolso IS 'Subentidad: devolución de dinero ejecutada.';


--
-- Name: comprobantes; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.comprobantes (
    cod_comprobante character varying(20) NOT NULL,
    tipo character varying(30) NOT NULL,
    serie character varying(10) NOT NULL,
    numero character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    subtotal numeric(12,2) NOT NULL,
    descuentos numeric(12,2) DEFAULT 0 NOT NULL,
    impuestos numeric(12,2) DEFAULT 0 NOT NULL,
    total numeric(12,2) NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    cod_comprobante_ref character varying(20),
    CONSTRAINT ck_comprobantes_regla1 CHECK ((((tipo)::text = 'NOTA_CREDITO'::text) = (cod_comprobante_ref IS NOT NULL))),
    CONSTRAINT ck_comprobantes_regla2 CHECK ((total = (subtotal + impuestos))),
    CONSTRAINT ck_comprobantes_regla3 CHECK (((cod_comprobante_ref IS NULL) OR ((cod_comprobante_ref)::text <> (cod_comprobante)::text))),
    CONSTRAINT ck_comprobantes_subtotal CHECK ((subtotal >= (0)::numeric)),
    CONSTRAINT ck_comprobantes_tipo CHECK (((tipo)::text = ANY ((ARRAY['BOLETA'::character varying, 'FACTURA'::character varying, 'NOTA_CREDITO'::character varying])::text[]))),
    CONSTRAINT ck_comprobantes_total CHECK ((total >= (0)::numeric))
);


--
-- Name: TABLE comprobantes; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.comprobantes IS 'Boletas, facturas y notas de crédito de venta.';


--
-- Name: conciliaciones; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.conciliaciones (
    cod_conciliacion character varying(20) NOT NULL,
    importe_conciliado numeric(12,2) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estado character varying(30) DEFAULT 'VIGENTE'::character varying NOT NULL,
    motivo_reversion character varying(255),
    cod_movimiento_bancario character varying(20) NOT NULL,
    cod_operacion character varying(20) NOT NULL,
    CONSTRAINT ck_conciliaciones_estado CHECK (((estado)::text = ANY ((ARRAY['VIGENTE'::character varying, 'REVERTIDA'::character varying])::text[]))),
    CONSTRAINT ck_conciliaciones_importe_conciliado CHECK ((importe_conciliado > (0)::numeric)),
    CONSTRAINT ck_conciliaciones_regla1 CHECK ((((estado)::text <> 'REVERTIDA'::text) OR (motivo_reversion IS NOT NULL)))
);


--
-- Name: TABLE conciliaciones; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.conciliaciones IS 'Entidad asociativa CONCILIA con historial.';


--
-- Name: cuentas_bancarias; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.cuentas_bancarias (
    cod_cuenta_bancaria character varying(20) NOT NULL,
    banco character varying(100) NOT NULL,
    numero character varying(34) NOT NULL,
    tipo character varying(30) NOT NULL,
    nombre_identificador character varying(100) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVA'::character varying NOT NULL,
    CONSTRAINT ck_cuentas_bancarias_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVA'::character varying, 'INACTIVA'::character varying])::text[])))
);


--
-- Name: TABLE cuentas_bancarias; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.cuentas_bancarias IS 'Cuentas bancarias de la empresa.';


--
-- Name: cuentas_por_pagar; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.cuentas_por_pagar (
    cod_cuenta_pagar character varying(20) NOT NULL,
    importe numeric(12,2) NOT NULL,
    vencimiento date NOT NULL,
    saldo_pendiente numeric(12,2) NOT NULL,
    estado character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    cod_factura_proveedor character varying(20) NOT NULL,
    CONSTRAINT ck_cuentas_por_pagar_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'PARCIALMENTE_PAGADA'::character varying, 'PAGADA'::character varying])::text[]))),
    CONSTRAINT ck_cuentas_por_pagar_importe CHECK ((importe > (0)::numeric)),
    CONSTRAINT ck_cuentas_por_pagar_regla1 CHECK (((saldo_pendiente >= (0)::numeric) AND (saldo_pendiente <= importe)))
);


--
-- Name: TABLE cuentas_por_pagar; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.cuentas_por_pagar IS 'Deudas con proveedores.';


--
-- Name: COLUMN cuentas_por_pagar.saldo_pendiente; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON COLUMN finanzas.cuentas_por_pagar.saldo_pendiente IS 'Derivado: importe menos pagos.';


--
-- Name: detalle_comprobante; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.detalle_comprobante (
    cod_comprobante character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad numeric(10,2) NOT NULL,
    precio numeric(12,2) NOT NULL,
    descuento numeric(12,2) DEFAULT 0 NOT NULL,
    cod_producto character varying(20) NOT NULL,
    CONSTRAINT ck_detalle_comprobante_cantidad CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT ck_detalle_comprobante_precio CHECK ((precio >= (0)::numeric))
);


--
-- Name: TABLE detalle_comprobante; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.detalle_comprobante IS 'Productos facturados en el comprobante.';


--
-- Name: detalle_factura; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.detalle_factura (
    cod_factura_proveedor character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad numeric(10,2) NOT NULL,
    precio numeric(12,2) NOT NULL,
    cod_orden character varying(20) NOT NULL,
    num_linea_compra integer NOT NULL,
    CONSTRAINT ck_detalle_factura_cantidad CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT ck_detalle_factura_precio CHECK ((precio >= (0)::numeric))
);


--
-- Name: TABLE detalle_factura; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.detalle_factura IS 'Líneas facturadas por el proveedor.';


--
-- Name: diferencias_conciliacion; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.diferencias_conciliacion (
    cod_diferencia character varying(20) NOT NULL,
    tipo character varying(30) NOT NULL,
    saldo_diferencia numeric(12,2) NOT NULL,
    estado character varying(30) DEFAULT 'ABIERTA'::character varying NOT NULL,
    forma_resolucion character varying(100),
    motivo_resolucion character varying(255),
    fecha_resolucion timestamp without time zone,
    cod_movimiento_bancario character varying(20),
    cod_operacion character varying(20),
    CONSTRAINT ck_diferencias_conciliacion_estado CHECK (((estado)::text = ANY ((ARRAY['ABIERTA'::character varying, 'RESUELTA'::character varying])::text[]))),
    CONSTRAINT ck_diferencias_conciliacion_regla1 CHECK ((num_nonnulls(cod_movimiento_bancario, cod_operacion) >= 1)),
    CONSTRAINT ck_diferencias_conciliacion_tipo CHECK (((tipo)::text = ANY ((ARRAY['SOLO_BANCO'::character varying, 'SOLO_ERP'::character varying, 'DIFERENCIA_IMPORTE'::character varying, 'DIFERENCIA_CUENTA'::character varying])::text[])))
);


--
-- Name: TABLE diferencias_conciliacion; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.diferencias_conciliacion IS 'Descuadres detectados al conciliar.';


--
-- Name: facturas_proveedor; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.facturas_proveedor (
    cod_factura_proveedor character varying(20) NOT NULL,
    archivo character varying(255),
    numero character varying(30) NOT NULL,
    fecha_emision date NOT NULL,
    fecha_vencimiento date NOT NULL,
    subtotal numeric(12,2) NOT NULL,
    impuestos numeric(12,2) DEFAULT 0 NOT NULL,
    total numeric(12,2) NOT NULL,
    estado character varying(30) DEFAULT 'REGISTRADA'::character varying NOT NULL,
    diferencias text,
    motivo_rechazo character varying(255),
    ruc character(11) NOT NULL,
    cod_orden character varying(20) NOT NULL,
    CONSTRAINT ck_facturas_proveedor_estado CHECK (((estado)::text = ANY ((ARRAY['REGISTRADA'::character varying, 'OBSERVADA'::character varying, 'VALIDADA'::character varying, 'RECHAZADA'::character varying])::text[]))),
    CONSTRAINT ck_facturas_proveedor_regla1 CHECK ((fecha_vencimiento >= fecha_emision)),
    CONSTRAINT ck_facturas_proveedor_regla2 CHECK ((total = (subtotal + impuestos))),
    CONSTRAINT ck_facturas_proveedor_subtotal CHECK ((subtotal >= (0)::numeric)),
    CONSTRAINT ck_facturas_proveedor_total CHECK ((total >= (0)::numeric))
);


--
-- Name: TABLE facturas_proveedor; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.facturas_proveedor IS 'Facturas recibidas de proveedores.';


--
-- Name: importaciones_bancarias; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.importaciones_bancarias (
    cod_importacion character varying(20) NOT NULL,
    fecha_desde date NOT NULL,
    fecha_hasta date NOT NULL,
    fecha_carga timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resultado_validacion character varying(100) NOT NULL,
    cod_cuenta_bancaria character varying(20) NOT NULL,
    CONSTRAINT ck_importaciones_bancarias_regla1 CHECK ((fecha_hasta >= fecha_desde))
);


--
-- Name: TABLE importaciones_bancarias; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.importaciones_bancarias IS 'Cargas de extractos bancarios.';


--
-- Name: movimientos_bancarios; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.movimientos_bancarios (
    cod_movimiento_bancario character varying(20) NOT NULL,
    fecha timestamp without time zone NOT NULL,
    concepto character varying(255) NOT NULL,
    importe numeric(12,2) NOT NULL,
    sentido character varying(30) NOT NULL,
    referencia character varying(100),
    estado_conciliacion character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    cod_importacion character varying(20) NOT NULL,
    CONSTRAINT ck_movimientos_bancarios_estado_conciliacion CHECK (((estado_conciliacion)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'CONCILIADO'::character varying, 'PARCIAL'::character varying, 'CON_DIFERENCIA'::character varying])::text[]))),
    CONSTRAINT ck_movimientos_bancarios_importe CHECK ((importe >= (0)::numeric)),
    CONSTRAINT ck_movimientos_bancarios_sentido CHECK (((sentido)::text = ANY ((ARRAY['INGRESO'::character varying, 'EGRESO'::character varying])::text[])))
);


--
-- Name: TABLE movimientos_bancarios; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.movimientos_bancarios IS 'Líneas del extracto bancario.';


--
-- Name: operaciones_financieras; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.operaciones_financieras (
    cod_operacion character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    importe numeric(12,2) NOT NULL,
    sentido character varying(30) NOT NULL,
    metodo character varying(50) NOT NULL,
    referencia character varying(100),
    tipo_operacion character varying(30) NOT NULL,
    cod_cuenta_bancaria character varying(20),
    CONSTRAINT ck_operaciones_financieras_importe CHECK ((importe >= (0)::numeric)),
    CONSTRAINT ck_operaciones_financieras_sentido CHECK (((sentido)::text = ANY ((ARRAY['INGRESO'::character varying, 'EGRESO'::character varying])::text[]))),
    CONSTRAINT ck_operaciones_financieras_tipo_operacion CHECK (((tipo_operacion)::text = ANY ((ARRAY['TRANSACCION_PAGO'::character varying, 'ABONO_REEMBOLSO'::character varying, 'PAGO_PROVEEDOR'::character varying, 'OTRO'::character varying])::text[])))
);


--
-- Name: TABLE operaciones_financieras; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.operaciones_financieras IS 'Superentidad de todo dinero que entra o sale.';


--
-- Name: COLUMN operaciones_financieras.tipo_operacion; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON COLUMN finanzas.operaciones_financieras.tipo_operacion IS 'Discriminador de la jerarquía (t,e).';


--
-- Name: otros_movimientos_financieros; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.otros_movimientos_financieros (
    cod_operacion character varying(20) NOT NULL,
    categoria character varying(50) NOT NULL,
    concepto character varying(255) NOT NULL,
    observacion text
);


--
-- Name: TABLE otros_movimientos_financieros; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.otros_movimientos_financieros IS 'Subentidad: ingresos y egresos de otros conceptos.';


--
-- Name: pagos_proveedor; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.pagos_proveedor (
    cod_operacion character varying(20) NOT NULL,
    cod_cuenta_pagar character varying(20) NOT NULL
);


--
-- Name: TABLE pagos_proveedor; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.pagos_proveedor IS 'Subentidad: pago de una cuenta por pagar.';


--
-- Name: reembolsos; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.reembolsos (
    cod_reembolso character varying(20) NOT NULL,
    origen character varying(30) NOT NULL,
    importe_original numeric(12,2) NOT NULL,
    importe_reembolsado numeric(12,2) DEFAULT 0 NOT NULL,
    saldo_pendiente numeric(12,2) GENERATED ALWAYS AS ((importe_original - importe_reembolsado)) STORED,
    estado character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    cod_devolucion character varying(20),
    CONSTRAINT ck_reembolsos_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'PARCIALMENTE_REEMBOLSADO'::character varying, 'REEMBOLSADO'::character varying])::text[]))),
    CONSTRAINT ck_reembolsos_importe_original CHECK ((importe_original > (0)::numeric)),
    CONSTRAINT ck_reembolsos_origen CHECK (((origen)::text = ANY ((ARRAY['CANCELACION'::character varying, 'DEVOLUCION'::character varying, 'OTRO'::character varying])::text[]))),
    CONSTRAINT ck_reembolsos_regla1 CHECK (((importe_reembolsado >= (0)::numeric) AND (importe_reembolsado <= importe_original))),
    CONSTRAINT ck_reembolsos_regla2 CHECK ((((origen)::text = 'DEVOLUCION'::text) = (cod_devolucion IS NOT NULL)))
);


--
-- Name: TABLE reembolsos; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.reembolsos IS 'Deuda de dinero con el cliente.';


--
-- Name: COLUMN reembolsos.importe_reembolsado; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON COLUMN finanzas.reembolsos.importe_reembolsado IS 'Derivado.';


--
-- Name: transacciones_pago; Type: TABLE; Schema: finanzas; Owner: -
--

CREATE TABLE finanzas.transacciones_pago (
    cod_operacion character varying(20) NOT NULL,
    canal character varying(50) NOT NULL,
    id_externo character varying(100),
    estado character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    CONSTRAINT ck_transacciones_pago_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'PAGADO'::character varying, 'RECHAZADO'::character varying])::text[])))
);


--
-- Name: TABLE transacciones_pago; Type: COMMENT; Schema: finanzas; Owner: -
--

COMMENT ON TABLE finanzas.transacciones_pago IS 'Subentidad: cobro de un pedido.';


--
-- Name: flujo_historico; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.flujo_historico (
    semana date NOT NULL,
    ingresos numeric(12,2) NOT NULL,
    egresos numeric(12,2) NOT NULL
);


--
-- Name: TABLE flujo_historico; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.flujo_historico IS 'Histórico semanal de ingresos y egresos (DEMOSTRACIÓN) para el pronóstico financiero.';


--
-- Name: resultados; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.resultados (
    cod_resultado bigint NOT NULL,
    fecha timestamp without time zone DEFAULT now() NOT NULL,
    funcion character varying(60) NOT NULL,
    modelo character varying(80) NOT NULL,
    version character varying(20) NOT NULL,
    entrada jsonb,
    salida jsonb,
    cod_usuario character varying(20),
    revision character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    comentario_revision text,
    revisado_por character varying(20),
    CONSTRAINT resultados_revision_check CHECK (((revision)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'ACEPTADA'::character varying, 'DESCARTADA'::character varying, 'INFORMATIVA'::character varying])::text[])))
);


--
-- Name: TABLE resultados; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.resultados IS 'Registro de cada resultado de IA con modelo, versión, datos de entrada y revisión humana (RNF-063, RNF-064).';


--
-- Name: resultados_cod_resultado_seq; Type: SEQUENCE; Schema: ia; Owner: -
--

ALTER TABLE ia.resultados ALTER COLUMN cod_resultado ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME ia.resultados_cod_resultado_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ventas_historicas; Type: TABLE; Schema: ia; Owner: -
--

CREATE TABLE ia.ventas_historicas (
    semana date NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cantidad integer NOT NULL,
    CONSTRAINT ventas_historicas_cantidad_check CHECK ((cantidad >= 0))
);


--
-- Name: TABLE ventas_historicas; Type: COMMENT; Schema: ia; Owner: -
--

COMMENT ON TABLE ia.ventas_historicas IS 'Histórico semanal de unidades vendidas (DEMOSTRACIÓN) para entrenar los pronósticos base.';


--
-- Name: almacenes; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.almacenes (
    cod_almacen character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    es_punto_retiro boolean DEFAULT false NOT NULL,
    calle character varying(100) NOT NULL,
    numero character varying(20) NOT NULL,
    distrito character varying(100) NOT NULL,
    ciudad character varying(100) NOT NULL,
    referencia character varying(150),
    horario_retiro character varying(100),
    instrucciones_retiro text,
    CONSTRAINT ck_almacenes_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_almacenes_regla1 CHECK (((NOT es_punto_retiro) OR (horario_retiro IS NOT NULL)))
);


--
-- Name: TABLE almacenes; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.almacenes IS 'Locales donde se guarda stock.';


--
-- Name: categorias; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.categorias (
    cod_categoria character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_categorias_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE categorias; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.categorias IS 'Clasificación de productos.';


--
-- Name: conteos_fisicos; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.conteos_fisicos (
    cod_conteo character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cantidad_contada integer NOT NULL,
    stock_registrado integer NOT NULL,
    diferencia integer GENERATED ALWAYS AS ((cantidad_contada - stock_registrado)) STORED,
    observacion text,
    estado character varying(30) DEFAULT 'REGISTRADO'::character varying NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    CONSTRAINT ck_conteos_fisicos_cantidad_contada CHECK ((cantidad_contada >= 0)),
    CONSTRAINT ck_conteos_fisicos_estado CHECK (((estado)::text = ANY ((ARRAY['REGISTRADO'::character varying, 'CONFIRMADO'::character varying])::text[])))
);


--
-- Name: TABLE conteos_fisicos; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.conteos_fisicos IS 'Inventarios físicos por producto y almacén.';


--
-- Name: despachos; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.despachos (
    cod_despacho character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    transportista character varying(100),
    referencia_seguimiento character varying(150),
    cod_pedido character varying(20) NOT NULL
);


--
-- Name: TABLE despachos; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.despachos IS 'Salida física de un pedido embalado.';


--
-- Name: existencias; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.existencias (
    cod_producto character varying(20) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    stock_fisico integer DEFAULT 0 NOT NULL,
    stock_reserva_temporal integer DEFAULT 0 NOT NULL,
    stock_reserva_confirmada integer DEFAULT 0 NOT NULL,
    stock_disponible integer GENERATED ALWAYS AS (((stock_fisico - stock_reserva_temporal) - stock_reserva_confirmada)) STORED,
    CONSTRAINT ck_existencias_regla1 CHECK (((stock_reserva_temporal + stock_reserva_confirmada) <= stock_fisico)),
    CONSTRAINT ck_existencias_stock_fisico CHECK ((stock_fisico >= 0)),
    CONSTRAINT ck_existencias_stock_reserva_confirmada CHECK ((stock_reserva_confirmada >= 0)),
    CONSTRAINT ck_existencias_stock_reserva_temporal CHECK ((stock_reserva_temporal >= 0))
);


--
-- Name: TABLE existencias; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.existencias IS 'Stock de un producto en un almacén (entidad débil).';


--
-- Name: movimientos_inventario; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.movimientos_inventario (
    cod_movimiento character varying(20) NOT NULL,
    tipo character varying(30) NOT NULL,
    cantidad integer NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    motivo text NOT NULL,
    referencia character varying(150),
    observacion text,
    saldo_resultante integer NOT NULL,
    origen character varying(30) NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    cod_transferencia character varying(20),
    cod_conteo character varying(20),
    cod_despacho character varying(20),
    cod_recepcion_dev character varying(20),
    cod_recepcion_compra character varying(20),
    num_linea_recepcion integer,
    CONSTRAINT ck_movimientos_inventario_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_movimientos_inventario_origen CHECK (((origen)::text = ANY ((ARRAY['MANUAL'::character varying, 'TRANSFERENCIA'::character varying, 'CONTEO'::character varying, 'DESPACHO'::character varying, 'DEVOLUCION'::character varying, 'COMPRA'::character varying])::text[]))),
    CONSTRAINT ck_movimientos_inventario_regla1 CHECK ((num_nonnulls(cod_transferencia, cod_conteo, cod_despacho, cod_recepcion_dev, cod_recepcion_compra) <= 1)),
    CONSTRAINT ck_movimientos_inventario_regla2 CHECK (((cod_recepcion_compra IS NULL) = (num_linea_recepcion IS NULL))),
    CONSTRAINT ck_movimientos_inventario_regla3 CHECK (((((origen)::text = 'TRANSFERENCIA'::text) = (cod_transferencia IS NOT NULL)) AND (((origen)::text = 'CONTEO'::text) = (cod_conteo IS NOT NULL)) AND (((origen)::text = 'DESPACHO'::text) = (cod_despacho IS NOT NULL)) AND (((origen)::text = 'DEVOLUCION'::text) = (cod_recepcion_dev IS NOT NULL)) AND (((origen)::text = 'COMPRA'::text) = (cod_recepcion_compra IS NOT NULL)))),
    CONSTRAINT ck_movimientos_inventario_regla4 CHECK (((((origen)::text <> 'DESPACHO'::text) OR ((tipo)::text = 'SALIDA'::text)) AND (((origen)::text <> ALL ((ARRAY['COMPRA'::character varying, 'DEVOLUCION'::character varying])::text[])) OR ((tipo)::text = 'ENTRADA'::text)) AND (((origen)::text <> 'TRANSFERENCIA'::text) OR ((tipo)::text = ANY ((ARRAY['SALIDA'::character varying, 'ENTRADA'::character varying])::text[]))) AND (((origen)::text <> 'CONTEO'::text) OR ((tipo)::text = ANY ((ARRAY['SOBRANTE'::character varying, 'MERMA'::character varying])::text[]))))),
    CONSTRAINT ck_movimientos_inventario_saldo_resultante CHECK ((saldo_resultante >= 0)),
    CONSTRAINT ck_movimientos_inventario_tipo CHECK (((tipo)::text = ANY ((ARRAY['ENTRADA'::character varying, 'SALIDA'::character varying, 'MERMA'::character varying, 'SOBRANTE'::character varying, 'AJUSTE'::character varying])::text[])))
);


--
-- Name: TABLE movimientos_inventario; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.movimientos_inventario IS 'Kárdex: cada entrada o salida de stock con un solo origen.';


--
-- Name: productos; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.productos (
    cod_producto character varying(20) NOT NULL,
    sku character varying(50) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    unidad_medida character varying(20) NOT NULL,
    precio_venta numeric(12,2) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    cod_categoria character varying(20) NOT NULL,
    CONSTRAINT ck_productos_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_productos_precio_venta CHECK ((precio_venta > (0)::numeric))
);


--
-- Name: TABLE productos; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.productos IS 'Artículos que se venden y compran.';


--
-- Name: recepciones_devolucion; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.recepciones_devolucion (
    cod_recepcion_dev character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cantidad_recibida integer NOT NULL,
    condicion character varying(30) NOT NULL,
    cod_devolucion character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    CONSTRAINT ck_recepciones_devolucion_cantidad_recibida CHECK ((cantidad_recibida > 0)),
    CONSTRAINT ck_recepciones_devolucion_condicion CHECK (((condicion)::text = ANY ((ARRAY['REINTEGRABLE'::character varying, 'MERMA'::character varying])::text[])))
);


--
-- Name: TABLE recepciones_devolucion; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.recepciones_devolucion IS 'Recepción física de unidades devueltas.';


--
-- Name: reservas; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.reservas (
    cod_reserva character varying(20) NOT NULL,
    tipo character varying(30) NOT NULL,
    cantidad integer NOT NULL,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_vencimiento timestamp without time zone,
    estado character varying(30) DEFAULT 'VIGENTE'::character varying NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_almacen character varying(20) NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    CONSTRAINT ck_reservas_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_reservas_estado CHECK (((estado)::text = ANY ((ARRAY['VIGENTE'::character varying, 'LIBERADA'::character varying, 'VENCIDA'::character varying, 'CONSUMIDA'::character varying])::text[]))),
    CONSTRAINT ck_reservas_regla1 CHECK ((((tipo)::text <> 'TEMPORAL'::text) OR (fecha_vencimiento IS NOT NULL))),
    CONSTRAINT ck_reservas_tipo CHECK (((tipo)::text = ANY ((ARRAY['TEMPORAL'::character varying, 'CONFIRMADA'::character varying])::text[])))
);


--
-- Name: TABLE reservas; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.reservas IS 'Unidades apartadas para una línea de pedido.';


--
-- Name: seq_movimientos; Type: SEQUENCE; Schema: inventario; Owner: -
--

CREATE SEQUENCE inventario.seq_movimientos
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sugerencias_transferencia; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.sugerencias_transferencia (
    cod_sugerencia character varying(20) NOT NULL,
    cantidad_sugerida integer NOT NULL,
    motivo text NOT NULL,
    estado character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_almacen_origen character varying(20) NOT NULL,
    cod_almacen_destino character varying(20) NOT NULL,
    CONSTRAINT ck_sugerencias_transferencia_cantidad_sugerida CHECK ((cantidad_sugerida > 0)),
    CONSTRAINT ck_sugerencias_transferencia_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'ACEPTADA'::character varying, 'MODIFICADA'::character varying, 'DESCARTADA'::character varying])::text[]))),
    CONSTRAINT ck_sugerencias_transferencia_regla1 CHECK (((cod_almacen_origen)::text <> (cod_almacen_destino)::text))
);


--
-- Name: TABLE sugerencias_transferencia; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.sugerencias_transferencia IS 'Propuestas de la IA para mover stock (opcional).';


--
-- Name: transferencias; Type: TABLE; Schema: inventario; Owner: -
--

CREATE TABLE inventario.transferencias (
    cod_transferencia character varying(20) NOT NULL,
    cantidad integer NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    referencia character varying(150),
    motivo text NOT NULL,
    estado character varying(30) DEFAULT 'BORRADOR'::character varying NOT NULL,
    cod_producto character varying(20) NOT NULL,
    cod_almacen_origen character varying(20) NOT NULL,
    cod_almacen_destino character varying(20) NOT NULL,
    cod_sugerencia character varying(20),
    CONSTRAINT ck_transferencias_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_transferencias_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'CONFIRMADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT ck_transferencias_regla1 CHECK (((cod_almacen_origen)::text <> (cod_almacen_destino)::text))
);


--
-- Name: TABLE transferencias; Type: COMMENT; Schema: inventario; Owner: -
--

COMMENT ON TABLE inventario.transferencias IS 'Traslados de stock entre almacenes.';


--
-- Name: auditoria; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.auditoria (
    cod_auditoria bigint NOT NULL,
    fecha_hora timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cod_usuario character varying(20),
    modulo character varying(40) NOT NULL,
    accion character varying(80) NOT NULL,
    entidad character varying(80) NOT NULL,
    id_registro character varying(80),
    detalle jsonb
);


--
-- Name: TABLE auditoria; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.auditoria IS 'Bitácora de acciones de los usuarios.';


--
-- Name: auditoria_cod_auditoria_seq; Type: SEQUENCE; Schema: seguridad; Owner: -
--

ALTER TABLE seguridad.auditoria ALTER COLUMN cod_auditoria ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME seguridad.auditoria_cod_auditoria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: credenciales; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.credenciales (
    cod_usuario character varying(20) NOT NULL,
    hash_clave text NOT NULL,
    intentos_fallidos integer DEFAULT 0 NOT NULL,
    bloqueado_hasta timestamp with time zone,
    actualizado timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE credenciales; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.credenciales IS 'Hash bcrypt de la contraseña y control de intentos (RNF-042).';


--
-- Name: permisos; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.permisos (
    cod_permiso character varying(20) NOT NULL,
    modulo character varying(40) NOT NULL,
    accion character varying(80) NOT NULL,
    descripcion text
);


--
-- Name: TABLE permisos; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.permisos IS 'Acciones autorizables por módulo.';


--
-- Name: rol_permisos; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.rol_permisos (
    cod_rol character varying(20) NOT NULL,
    cod_permiso character varying(20) NOT NULL
);


--
-- Name: TABLE rol_permisos; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.rol_permisos IS 'Permisos de cada rol (N:M).';


--
-- Name: roles; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.roles (
    cod_rol character varying(20) NOT NULL,
    nombre character varying(80) NOT NULL,
    descripcion text,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_roles_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE roles; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.roles IS 'Roles funcionales del ERP.';


--
-- Name: usuario_roles; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.usuario_roles (
    cod_usuario character varying(20) NOT NULL,
    cod_rol character varying(20) NOT NULL,
    fecha_asignacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: TABLE usuario_roles; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.usuario_roles IS 'Roles asignados a cada usuario (N:M).';


--
-- Name: usuarios; Type: TABLE; Schema: seguridad; Owner: -
--

CREATE TABLE seguridad.usuarios (
    cod_usuario character varying(20) NOT NULL,
    nombres character varying(100) NOT NULL,
    apellidos character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_usuarios_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: TABLE usuarios; Type: COMMENT; Schema: seguridad; Owner: -
--

COMMENT ON TABLE seguridad.usuarios IS 'Usuarios internos del ERP.';


--
-- Name: cupon_categoria; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.cupon_categoria (
    codigo character varying(30) NOT NULL,
    cod_categoria character varying(20) NOT NULL
);


--
-- Name: TABLE cupon_categoria; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.cupon_categoria IS 'Relación N:M LIMITA.';


--
-- Name: cupon_producto; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.cupon_producto (
    codigo character varying(30) NOT NULL,
    cod_producto character varying(20) NOT NULL
);


--
-- Name: TABLE cupon_producto; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.cupon_producto IS 'Relación N:M RESTRINGE.';


--
-- Name: cupones; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.cupones (
    codigo character varying(30) NOT NULL,
    acumulable boolean DEFAULT false NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    tipo_beneficio character varying(30) NOT NULL,
    valor_beneficio numeric(12,2) NOT NULL,
    fecha_hora_inicio timestamp without time zone NOT NULL,
    fecha_hora_fin timestamp without time zone NOT NULL,
    limite_total integer NOT NULL,
    limite_por_cliente integer NOT NULL,
    usos_contabilizados integer DEFAULT 0 NOT NULL,
    monto_minimo numeric(12,2),
    CONSTRAINT ck_cupones_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying, 'AGOTADO'::character varying])::text[]))),
    CONSTRAINT ck_cupones_limite_por_cliente CHECK ((limite_por_cliente > 0)),
    CONSTRAINT ck_cupones_limite_total CHECK ((limite_total > 0)),
    CONSTRAINT ck_cupones_regla1 CHECK ((fecha_hora_fin > fecha_hora_inicio)),
    CONSTRAINT ck_cupones_regla2 CHECK ((usos_contabilizados <= limite_total)),
    CONSTRAINT ck_cupones_tipo_beneficio CHECK (((tipo_beneficio)::text = ANY ((ARRAY['PORCENTUAL'::character varying, 'IMPORTE_FIJO'::character varying, 'ENVIO_GRATIS'::character varying])::text[]))),
    CONSTRAINT ck_cupones_valor_beneficio CHECK ((valor_beneficio >= (0)::numeric))
);


--
-- Name: TABLE cupones; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.cupones IS 'Descuentos activados con código.';


--
-- Name: COLUMN cupones.usos_contabilizados; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON COLUMN ventas.cupones.usos_contabilizados IS 'Derivado: conteo de usos en pedido_cupon.';


--
-- Name: detalle_devolucion; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.detalle_devolucion (
    cod_devolucion character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad_solicitada integer NOT NULL,
    cantidad_recibida integer DEFAULT 0 NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    num_linea_pedido integer NOT NULL,
    CONSTRAINT ck_detalle_devolucion_cantidad_solicitada CHECK ((cantidad_solicitada > 0)),
    CONSTRAINT ck_detalle_devolucion_regla1 CHECK (((cantidad_recibida >= 0) AND (cantidad_recibida <= cantidad_solicitada)))
);


--
-- Name: TABLE detalle_devolucion; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.detalle_devolucion IS 'Productos y cantidades a devolver.';


--
-- Name: detalle_pedido; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.detalle_pedido (
    cod_pedido character varying(20) NOT NULL,
    num_linea integer NOT NULL,
    cantidad_solicitada integer NOT NULL,
    precio_unitario numeric(12,2) NOT NULL,
    cantidad_preparada integer DEFAULT 0 NOT NULL,
    cod_producto character varying(20) NOT NULL,
    CONSTRAINT ck_detalle_pedido_cantidad_solicitada CHECK ((cantidad_solicitada > 0)),
    CONSTRAINT ck_detalle_pedido_precio_unitario CHECK ((precio_unitario >= (0)::numeric)),
    CONSTRAINT ck_detalle_pedido_regla1 CHECK (((cantidad_preparada >= 0) AND (cantidad_preparada <= cantidad_solicitada)))
);


--
-- Name: TABLE detalle_pedido; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.detalle_pedido IS 'Líneas de producto de un pedido.';


--
-- Name: opciones_entrega; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.opciones_entrega (
    cod_opcion character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    modalidad character varying(30) NOT NULL,
    zona_cobertura character varying(150) NOT NULL,
    importe numeric(12,2) NOT NULL,
    monto_min_gratuidad numeric(12,2),
    estado character varying(30) DEFAULT 'ACTIVO'::character varying NOT NULL,
    cod_almacen character varying(20),
    CONSTRAINT ck_opciones_entrega_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying])::text[]))),
    CONSTRAINT ck_opciones_entrega_importe CHECK ((importe >= (0)::numeric)),
    CONSTRAINT ck_opciones_entrega_modalidad CHECK (((modalidad)::text = ANY ((ARRAY['DOMICILIO'::character varying, 'RETIRO'::character varying])::text[]))),
    CONSTRAINT ck_opciones_entrega_regla1 CHECK ((((modalidad)::text <> 'RETIRO'::text) OR (cod_almacen IS NOT NULL)))
);


--
-- Name: TABLE opciones_entrega; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.opciones_entrega IS 'Catálogo de formas de entrega y tarifas.';


--
-- Name: pedido_cupon; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.pedido_cupon (
    cod_pedido character varying(20) NOT NULL,
    codigo character varying(30) NOT NULL,
    monto_descuento numeric(12,2) NOT NULL,
    estado_uso character varying(30) DEFAULT 'APLICADO'::character varying NOT NULL,
    CONSTRAINT ck_pedido_cupon_estado_uso CHECK (((estado_uso)::text = ANY ((ARRAY['APLICADO'::character varying, 'CONSUMIDO'::character varying, 'ANULADO'::character varying])::text[]))),
    CONSTRAINT ck_pedido_cupon_monto_descuento CHECK ((monto_descuento >= (0)::numeric))
);


--
-- Name: TABLE pedido_cupon; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.pedido_cupon IS 'Relación N:M USA.';


--
-- Name: pedido_promocion; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.pedido_promocion (
    cod_pedido character varying(20) NOT NULL,
    cod_promocion character varying(20) NOT NULL,
    monto_descuento numeric(12,2) NOT NULL,
    CONSTRAINT ck_pedido_promocion_monto_descuento CHECK ((monto_descuento >= (0)::numeric))
);


--
-- Name: TABLE pedido_promocion; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.pedido_promocion IS 'Relación N:M APLICA.';


--
-- Name: pedidos; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.pedidos (
    cod_pedido character varying(20) NOT NULL,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    modalidad_entrega character varying(30) NOT NULL,
    estado_pedido character varying(30) DEFAULT 'BORRADOR'::character varying NOT NULL,
    estado_pago character varying(30) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    observaciones text,
    fecha_embalaje timestamp without time zone,
    fecha_entrega timestamp without time zone,
    referencia_entrega character varying(100),
    canal_origen character varying(30) NOT NULL,
    id_externo character varying(50),
    subtotal numeric(12,2) DEFAULT 0 NOT NULL,
    descuento_total numeric(12,2) DEFAULT 0 NOT NULL,
    costo_entrega numeric(12,2) DEFAULT 0 NOT NULL,
    impuestos numeric(12,2) DEFAULT 0 NOT NULL,
    total numeric(12,2) DEFAULT 0 NOT NULL,
    fecha_cancelacion timestamp without time zone,
    motivo_cancelacion character varying(255),
    cod_cliente character varying(20) NOT NULL,
    num_direccion integer,
    cod_opcion character varying(20),
    cod_almacen character varying(20),
    cod_campania character varying(20),
    CONSTRAINT ck_pedidos_estado_pedido CHECK (((estado_pedido)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PENDIENTE_PAGO'::character varying, 'CONFIRMADO'::character varying, 'PENDIENTE_STOCK'::character varying, 'EN_PREPARACION'::character varying, 'EMBALADO'::character varying, 'DESPACHADO'::character varying, 'ENTREGADO'::character varying, 'CANCELADO'::character varying])::text[]))),
    CONSTRAINT ck_pedidos_modalidad_entrega CHECK (((modalidad_entrega)::text = ANY ((ARRAY['DOMICILIO'::character varying, 'RETIRO'::character varying])::text[]))),
    CONSTRAINT ck_pedidos_regla1 CHECK ((((modalidad_entrega)::text <> 'DOMICILIO'::text) OR ((estado_pedido)::text = 'BORRADOR'::text) OR (num_direccion IS NOT NULL))),
    CONSTRAINT ck_pedidos_regla2 CHECK ((total = ((subtotal - descuento_total) + costo_entrega))),
    CONSTRAINT ck_pedidos_regla3 CHECK ((((estado_pedido)::text <> 'CANCELADO'::text) OR ((fecha_cancelacion IS NOT NULL) AND (motivo_cancelacion IS NOT NULL)))),
    CONSTRAINT ck_pedidos_regla4 CHECK ((((estado_pedido)::text <> 'ENTREGADO'::text) OR (fecha_entrega IS NOT NULL))),
    CONSTRAINT ck_pedidos_regla5 CHECK (((estado_pago)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'PAGADO'::character varying])::text[]))),
    CONSTRAINT ck_pedidos_total CHECK ((total >= (0)::numeric))
);


--
-- Name: TABLE pedidos; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.pedidos IS 'Venta a un cliente y su ciclo de vida.';


--
-- Name: COLUMN pedidos.estado_pago; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON COLUMN ventas.pedidos.estado_pago IS 'Derivado de finanzas.transacciones_pago.';


--
-- Name: promocion_categoria; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.promocion_categoria (
    cod_promocion character varying(20) NOT NULL,
    cod_categoria character varying(20) NOT NULL
);


--
-- Name: TABLE promocion_categoria; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.promocion_categoria IS 'Relación N:M ABARCA.';


--
-- Name: promocion_producto; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.promocion_producto (
    cod_promocion character varying(20) NOT NULL,
    cod_producto character varying(20) NOT NULL
);


--
-- Name: TABLE promocion_producto; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.promocion_producto IS 'Relación N:M ALCANZA.';


--
-- Name: promociones; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.promociones (
    cod_promocion character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    prioridad integer DEFAULT 1 NOT NULL,
    acumulable boolean DEFAULT false NOT NULL,
    estado character varying(30) DEFAULT 'ACTIVA'::character varying NOT NULL,
    tipo_beneficio character varying(30) NOT NULL,
    valor_beneficio numeric(12,2) NOT NULL,
    fecha_hora_inicio timestamp without time zone NOT NULL,
    fecha_hora_fin timestamp without time zone NOT NULL,
    monto_minimo numeric(12,2),
    cantidad_minima integer,
    CONSTRAINT ck_promociones_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVA'::character varying, 'INACTIVA'::character varying])::text[]))),
    CONSTRAINT ck_promociones_regla1 CHECK ((fecha_hora_fin > fecha_hora_inicio)),
    CONSTRAINT ck_promociones_tipo_beneficio CHECK (((tipo_beneficio)::text = ANY ((ARRAY['PORCENTUAL'::character varying, 'IMPORTE_FIJO'::character varying, 'POR_CANTIDAD'::character varying, 'COMPRE_X_LLEVE_Y'::character varying, 'ENVIO_GRATIS'::character varying])::text[]))),
    CONSTRAINT ck_promociones_valor_beneficio CHECK ((valor_beneficio >= (0)::numeric))
);


--
-- Name: TABLE promociones; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.promociones IS 'Beneficios comerciales automáticos.';


--
-- Name: solicitudes_devolucion; Type: TABLE; Schema: ventas; Owner: -
--

CREATE TABLE ventas.solicitudes_devolucion (
    cod_devolucion character varying(20) NOT NULL,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    motivo character varying(150) NOT NULL,
    descripcion text,
    estado character varying(30) DEFAULT 'SOLICITADA'::character varying NOT NULL,
    cod_pedido character varying(20) NOT NULL,
    CONSTRAINT ck_solicitudes_devolucion_estado CHECK (((estado)::text = ANY ((ARRAY['SOLICITADA'::character varying, 'PARCIALMENTE_RECIBIDA'::character varying, 'PROCESADA'::character varying])::text[])))
);


--
-- Name: TABLE solicitudes_devolucion; Type: COMMENT; Schema: ventas; Owner: -
--

COMMENT ON TABLE ventas.solicitudes_devolucion IS 'Solicitudes de devolución de un pedido entregado.';


--
-- Name: asignaciones_reposicion pk_asignaciones_reposicion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.asignaciones_reposicion
    ADD CONSTRAINT pk_asignaciones_reposicion PRIMARY KEY (cod_orden, num_linea_compra, cod_solicitud);


--
-- Name: decisiones_aprobacion pk_decisiones_aprobacion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.decisiones_aprobacion
    ADD CONSTRAINT pk_decisiones_aprobacion PRIMARY KEY (cod_decision);


--
-- Name: detalle_recepcion_compra pk_detalle_recepcion_compra; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.detalle_recepcion_compra
    ADD CONSTRAINT pk_detalle_recepcion_compra PRIMARY KEY (cod_recepcion, num_linea);


--
-- Name: incidencias_recepcion pk_incidencias_recepcion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.incidencias_recepcion
    ADD CONSTRAINT pk_incidencias_recepcion PRIMARY KEY (cod_incidencia);


--
-- Name: lineas_compra pk_lineas_compra; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.lineas_compra
    ADD CONSTRAINT pk_lineas_compra PRIMARY KEY (cod_orden, num_linea);


--
-- Name: ofertas_proveedor pk_ofertas_proveedor; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ofertas_proveedor
    ADD CONSTRAINT pk_ofertas_proveedor PRIMARY KEY (cod_oferta);


--
-- Name: ordenes_compra pk_ordenes_compra; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ordenes_compra
    ADD CONSTRAINT pk_ordenes_compra PRIMARY KEY (cod_orden);


--
-- Name: proveedores pk_proveedores; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.proveedores
    ADD CONSTRAINT pk_proveedores PRIMARY KEY (ruc);


--
-- Name: recepciones_compra pk_recepciones_compra; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.recepciones_compra
    ADD CONSTRAINT pk_recepciones_compra PRIMARY KEY (cod_recepcion);


--
-- Name: solicitudes_reposicion pk_solicitudes_reposicion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.solicitudes_reposicion
    ADD CONSTRAINT pk_solicitudes_reposicion PRIMARY KEY (cod_solicitud);


--
-- Name: umbrales_aprobacion pk_umbrales_aprobacion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.umbrales_aprobacion
    ADD CONSTRAINT pk_umbrales_aprobacion PRIMARY KEY (cod_umbral);


--
-- Name: incidencias_recepcion uq_incidencias_recepcion_cod_recepcion_num_linea_recepcion; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.incidencias_recepcion
    ADD CONSTRAINT uq_incidencias_recepcion_cod_recepcion_num_linea_recepcion UNIQUE (cod_recepcion, num_linea_recepcion);


--
-- Name: ofertas_proveedor uq_ofertas_proveedor_cod_oferta_cod_producto; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ofertas_proveedor
    ADD CONSTRAINT uq_ofertas_proveedor_cod_oferta_cod_producto UNIQUE (cod_oferta, cod_producto);


--
-- Name: ordenes_compra uq_ordenes_compra_cod_orden_ruc; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ordenes_compra
    ADD CONSTRAINT uq_ordenes_compra_cod_orden_ruc UNIQUE (cod_orden, ruc);


--
-- Name: recepciones_compra uq_recepciones_compra_cod_recepcion_cod_orden; Type: CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.recepciones_compra
    ADD CONSTRAINT uq_recepciones_compra_cod_recepcion_cod_orden UNIQUE (cod_recepcion, cod_orden);


--
-- Name: asignaciones_ticket pk_asignaciones_ticket; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.asignaciones_ticket
    ADD CONSTRAINT pk_asignaciones_ticket PRIMARY KEY (cod_ticket, num_asignacion);


--
-- Name: campania_producto pk_campania_producto; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campania_producto
    ADD CONSTRAINT pk_campania_producto PRIMARY KEY (cod_campania, cod_producto);


--
-- Name: campanias pk_campanias; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campanias
    ADD CONSTRAINT pk_campanias PRIMARY KEY (cod_campania);


--
-- Name: canales_comunicacion pk_canales_comunicacion; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.canales_comunicacion
    ADD CONSTRAINT pk_canales_comunicacion PRIMARY KEY (cod_canal);


--
-- Name: clientes pk_clientes; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.clientes
    ADD CONSTRAINT pk_clientes PRIMARY KEY (cod_cliente);


--
-- Name: direcciones_cliente pk_direcciones_cliente; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.direcciones_cliente
    ADD CONSTRAINT pk_direcciones_cliente PRIMARY KEY (cod_cliente, num_direccion);


--
-- Name: envios_campania pk_envios_campania; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.envios_campania
    ADD CONSTRAINT pk_envios_campania PRIMARY KEY (cod_campania, cod_cliente);


--
-- Name: preferencias_contacto pk_preferencias_contacto; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.preferencias_contacto
    ADD CONSTRAINT pk_preferencias_contacto PRIMARY KEY (cod_cliente, cod_canal);


--
-- Name: resoluciones_ticket pk_resoluciones_ticket; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.resoluciones_ticket
    ADD CONSTRAINT pk_resoluciones_ticket PRIMARY KEY (cod_ticket, num_resolucion);


--
-- Name: seguimientos_ticket pk_seguimientos_ticket; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.seguimientos_ticket
    ADD CONSTRAINT pk_seguimientos_ticket PRIMARY KEY (cod_ticket, num_seguimiento);


--
-- Name: tickets pk_tickets; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.tickets
    ADD CONSTRAINT pk_tickets PRIMARY KEY (cod_ticket);


--
-- Name: canales_comunicacion uq_canales_comunicacion_nombre; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.canales_comunicacion
    ADD CONSTRAINT uq_canales_comunicacion_nombre UNIQUE (nombre);


--
-- Name: clientes uq_clientes_correo; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.clientes
    ADD CONSTRAINT uq_clientes_correo UNIQUE (correo);


--
-- Name: clientes uq_clientes_tipo_documento_numero_documento; Type: CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.clientes
    ADD CONSTRAINT uq_clientes_tipo_documento_numero_documento UNIQUE (tipo_documento, numero_documento);


--
-- Name: abonos_reembolso pk_abonos_reembolso; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.abonos_reembolso
    ADD CONSTRAINT pk_abonos_reembolso PRIMARY KEY (cod_operacion);


--
-- Name: comprobantes pk_comprobantes; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.comprobantes
    ADD CONSTRAINT pk_comprobantes PRIMARY KEY (cod_comprobante);


--
-- Name: conciliaciones pk_conciliaciones; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.conciliaciones
    ADD CONSTRAINT pk_conciliaciones PRIMARY KEY (cod_conciliacion);


--
-- Name: cuentas_bancarias pk_cuentas_bancarias; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.cuentas_bancarias
    ADD CONSTRAINT pk_cuentas_bancarias PRIMARY KEY (cod_cuenta_bancaria);


--
-- Name: cuentas_por_pagar pk_cuentas_por_pagar; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.cuentas_por_pagar
    ADD CONSTRAINT pk_cuentas_por_pagar PRIMARY KEY (cod_cuenta_pagar);


--
-- Name: detalle_comprobante pk_detalle_comprobante; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_comprobante
    ADD CONSTRAINT pk_detalle_comprobante PRIMARY KEY (cod_comprobante, num_linea);


--
-- Name: detalle_factura pk_detalle_factura; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_factura
    ADD CONSTRAINT pk_detalle_factura PRIMARY KEY (cod_factura_proveedor, num_linea);


--
-- Name: diferencias_conciliacion pk_diferencias_conciliacion; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.diferencias_conciliacion
    ADD CONSTRAINT pk_diferencias_conciliacion PRIMARY KEY (cod_diferencia);


--
-- Name: facturas_proveedor pk_facturas_proveedor; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.facturas_proveedor
    ADD CONSTRAINT pk_facturas_proveedor PRIMARY KEY (cod_factura_proveedor);


--
-- Name: importaciones_bancarias pk_importaciones_bancarias; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.importaciones_bancarias
    ADD CONSTRAINT pk_importaciones_bancarias PRIMARY KEY (cod_importacion);


--
-- Name: movimientos_bancarios pk_movimientos_bancarios; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.movimientos_bancarios
    ADD CONSTRAINT pk_movimientos_bancarios PRIMARY KEY (cod_movimiento_bancario);


--
-- Name: operaciones_financieras pk_operaciones_financieras; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.operaciones_financieras
    ADD CONSTRAINT pk_operaciones_financieras PRIMARY KEY (cod_operacion);


--
-- Name: otros_movimientos_financieros pk_otros_movimientos_financieros; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.otros_movimientos_financieros
    ADD CONSTRAINT pk_otros_movimientos_financieros PRIMARY KEY (cod_operacion);


--
-- Name: pagos_proveedor pk_pagos_proveedor; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.pagos_proveedor
    ADD CONSTRAINT pk_pagos_proveedor PRIMARY KEY (cod_operacion);


--
-- Name: reembolsos pk_reembolsos; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.reembolsos
    ADD CONSTRAINT pk_reembolsos PRIMARY KEY (cod_reembolso);


--
-- Name: transacciones_pago pk_transacciones_pago; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.transacciones_pago
    ADD CONSTRAINT pk_transacciones_pago PRIMARY KEY (cod_operacion);


--
-- Name: comprobantes uq_comprobantes_cod_comprobante_cod_pedido; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.comprobantes
    ADD CONSTRAINT uq_comprobantes_cod_comprobante_cod_pedido UNIQUE (cod_comprobante, cod_pedido);


--
-- Name: comprobantes uq_comprobantes_tipo_serie_numero; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.comprobantes
    ADD CONSTRAINT uq_comprobantes_tipo_serie_numero UNIQUE (tipo, serie, numero);


--
-- Name: cuentas_bancarias uq_cuentas_bancarias_banco_numero; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.cuentas_bancarias
    ADD CONSTRAINT uq_cuentas_bancarias_banco_numero UNIQUE (banco, numero);


--
-- Name: cuentas_por_pagar uq_cuentas_por_pagar_cod_factura_proveedor; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.cuentas_por_pagar
    ADD CONSTRAINT uq_cuentas_por_pagar_cod_factura_proveedor UNIQUE (cod_factura_proveedor);


--
-- Name: facturas_proveedor uq_facturas_proveedor_cod_factura_proveedor_cod_orden; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.facturas_proveedor
    ADD CONSTRAINT uq_facturas_proveedor_cod_factura_proveedor_cod_orden UNIQUE (cod_factura_proveedor, cod_orden);


--
-- Name: facturas_proveedor uq_facturas_proveedor_ruc_numero; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.facturas_proveedor
    ADD CONSTRAINT uq_facturas_proveedor_ruc_numero UNIQUE (ruc, numero);


--
-- Name: reembolsos uq_reembolsos_cod_devolucion; Type: CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.reembolsos
    ADD CONSTRAINT uq_reembolsos_cod_devolucion UNIQUE (cod_devolucion);


--
-- Name: flujo_historico flujo_historico_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.flujo_historico
    ADD CONSTRAINT flujo_historico_pkey PRIMARY KEY (semana);


--
-- Name: resultados resultados_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.resultados
    ADD CONSTRAINT resultados_pkey PRIMARY KEY (cod_resultado);


--
-- Name: ventas_historicas ventas_historicas_pkey; Type: CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.ventas_historicas
    ADD CONSTRAINT ventas_historicas_pkey PRIMARY KEY (semana, cod_producto);


--
-- Name: almacenes pk_almacenes; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.almacenes
    ADD CONSTRAINT pk_almacenes PRIMARY KEY (cod_almacen);


--
-- Name: categorias pk_categorias; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.categorias
    ADD CONSTRAINT pk_categorias PRIMARY KEY (cod_categoria);


--
-- Name: conteos_fisicos pk_conteos_fisicos; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.conteos_fisicos
    ADD CONSTRAINT pk_conteos_fisicos PRIMARY KEY (cod_conteo);


--
-- Name: despachos pk_despachos; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.despachos
    ADD CONSTRAINT pk_despachos PRIMARY KEY (cod_despacho);


--
-- Name: existencias pk_existencias; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.existencias
    ADD CONSTRAINT pk_existencias PRIMARY KEY (cod_producto, cod_almacen);


--
-- Name: movimientos_inventario pk_movimientos_inventario; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT pk_movimientos_inventario PRIMARY KEY (cod_movimiento);


--
-- Name: productos pk_productos; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.productos
    ADD CONSTRAINT pk_productos PRIMARY KEY (cod_producto);


--
-- Name: recepciones_devolucion pk_recepciones_devolucion; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.recepciones_devolucion
    ADD CONSTRAINT pk_recepciones_devolucion PRIMARY KEY (cod_recepcion_dev);


--
-- Name: reservas pk_reservas; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.reservas
    ADD CONSTRAINT pk_reservas PRIMARY KEY (cod_reserva);


--
-- Name: sugerencias_transferencia pk_sugerencias_transferencia; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.sugerencias_transferencia
    ADD CONSTRAINT pk_sugerencias_transferencia PRIMARY KEY (cod_sugerencia);


--
-- Name: transferencias pk_transferencias; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.transferencias
    ADD CONSTRAINT pk_transferencias PRIMARY KEY (cod_transferencia);


--
-- Name: almacenes uq_almacenes_nombre; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.almacenes
    ADD CONSTRAINT uq_almacenes_nombre UNIQUE (nombre);


--
-- Name: categorias uq_categorias_nombre; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.categorias
    ADD CONSTRAINT uq_categorias_nombre UNIQUE (nombre);


--
-- Name: conteos_fisicos uq_conteos_fisicos_cod_conteo_cod_producto_cod_almacen; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.conteos_fisicos
    ADD CONSTRAINT uq_conteos_fisicos_cod_conteo_cod_producto_cod_almacen UNIQUE (cod_conteo, cod_producto, cod_almacen);


--
-- Name: despachos uq_despachos_cod_pedido; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.despachos
    ADD CONSTRAINT uq_despachos_cod_pedido UNIQUE (cod_pedido);


--
-- Name: movimientos_inventario uq_movimientos_inventario_cod_conteo; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT uq_movimientos_inventario_cod_conteo UNIQUE (cod_conteo);


--
-- Name: movimientos_inventario uq_movimientos_inventario_cod_recepcion_compra_num_linea_recepc; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT uq_movimientos_inventario_cod_recepcion_compra_num_linea_recepc UNIQUE (cod_recepcion_compra, num_linea_recepcion);


--
-- Name: movimientos_inventario uq_movimientos_inventario_cod_recepcion_dev; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT uq_movimientos_inventario_cod_recepcion_dev UNIQUE (cod_recepcion_dev);


--
-- Name: productos uq_productos_sku; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.productos
    ADD CONSTRAINT uq_productos_sku UNIQUE (sku);


--
-- Name: sugerencias_transferencia uq_sugerencias_transferencia_cod_sugerencia_cod_producto_cod_al; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.sugerencias_transferencia
    ADD CONSTRAINT uq_sugerencias_transferencia_cod_sugerencia_cod_producto_cod_al UNIQUE (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino);


--
-- Name: transferencias uq_transferencias_cod_sugerencia; Type: CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.transferencias
    ADD CONSTRAINT uq_transferencias_cod_sugerencia UNIQUE (cod_sugerencia);


--
-- Name: credenciales credenciales_pkey; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.credenciales
    ADD CONSTRAINT credenciales_pkey PRIMARY KEY (cod_usuario);


--
-- Name: auditoria pk_auditoria; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.auditoria
    ADD CONSTRAINT pk_auditoria PRIMARY KEY (cod_auditoria);


--
-- Name: permisos pk_permisos; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.permisos
    ADD CONSTRAINT pk_permisos PRIMARY KEY (cod_permiso);


--
-- Name: rol_permisos pk_rol_permisos; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.rol_permisos
    ADD CONSTRAINT pk_rol_permisos PRIMARY KEY (cod_rol, cod_permiso);


--
-- Name: roles pk_roles; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.roles
    ADD CONSTRAINT pk_roles PRIMARY KEY (cod_rol);


--
-- Name: usuario_roles pk_usuario_roles; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.usuario_roles
    ADD CONSTRAINT pk_usuario_roles PRIMARY KEY (cod_usuario, cod_rol);


--
-- Name: usuarios pk_usuarios; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.usuarios
    ADD CONSTRAINT pk_usuarios PRIMARY KEY (cod_usuario);


--
-- Name: permisos uq_permisos_modulo_accion; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.permisos
    ADD CONSTRAINT uq_permisos_modulo_accion UNIQUE (modulo, accion);


--
-- Name: roles uq_roles_nombre; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.roles
    ADD CONSTRAINT uq_roles_nombre UNIQUE (nombre);


--
-- Name: usuarios uq_usuarios_correo; Type: CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.usuarios
    ADD CONSTRAINT uq_usuarios_correo UNIQUE (correo);


--
-- Name: cupon_categoria pk_cupon_categoria; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_categoria
    ADD CONSTRAINT pk_cupon_categoria PRIMARY KEY (codigo, cod_categoria);


--
-- Name: cupon_producto pk_cupon_producto; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_producto
    ADD CONSTRAINT pk_cupon_producto PRIMARY KEY (codigo, cod_producto);


--
-- Name: cupones pk_cupones; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupones
    ADD CONSTRAINT pk_cupones PRIMARY KEY (codigo);


--
-- Name: detalle_devolucion pk_detalle_devolucion; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_devolucion
    ADD CONSTRAINT pk_detalle_devolucion PRIMARY KEY (cod_devolucion, num_linea);


--
-- Name: detalle_pedido pk_detalle_pedido; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_pedido
    ADD CONSTRAINT pk_detalle_pedido PRIMARY KEY (cod_pedido, num_linea);


--
-- Name: opciones_entrega pk_opciones_entrega; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.opciones_entrega
    ADD CONSTRAINT pk_opciones_entrega PRIMARY KEY (cod_opcion);


--
-- Name: pedido_cupon pk_pedido_cupon; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_cupon
    ADD CONSTRAINT pk_pedido_cupon PRIMARY KEY (cod_pedido, codigo);


--
-- Name: pedido_promocion pk_pedido_promocion; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_promocion
    ADD CONSTRAINT pk_pedido_promocion PRIMARY KEY (cod_pedido, cod_promocion);


--
-- Name: pedidos pk_pedidos; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT pk_pedidos PRIMARY KEY (cod_pedido);


--
-- Name: promocion_categoria pk_promocion_categoria; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_categoria
    ADD CONSTRAINT pk_promocion_categoria PRIMARY KEY (cod_promocion, cod_categoria);


--
-- Name: promocion_producto pk_promocion_producto; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_producto
    ADD CONSTRAINT pk_promocion_producto PRIMARY KEY (cod_promocion, cod_producto);


--
-- Name: promociones pk_promociones; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promociones
    ADD CONSTRAINT pk_promociones PRIMARY KEY (cod_promocion);


--
-- Name: solicitudes_devolucion pk_solicitudes_devolucion; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.solicitudes_devolucion
    ADD CONSTRAINT pk_solicitudes_devolucion PRIMARY KEY (cod_devolucion);


--
-- Name: detalle_pedido uq_detalle_pedido_cod_pedido_num_linea_cod_producto; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_pedido
    ADD CONSTRAINT uq_detalle_pedido_cod_pedido_num_linea_cod_producto UNIQUE (cod_pedido, num_linea, cod_producto);


--
-- Name: pedidos uq_pedidos_canal_origen_id_externo; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT uq_pedidos_canal_origen_id_externo UNIQUE (canal_origen, id_externo);


--
-- Name: pedidos uq_pedidos_cod_pedido_cod_cliente; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT uq_pedidos_cod_pedido_cod_cliente UNIQUE (cod_pedido, cod_cliente);


--
-- Name: solicitudes_devolucion uq_solicitudes_devolucion_cod_devolucion_cod_pedido; Type: CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.solicitudes_devolucion
    ADD CONSTRAINT uq_solicitudes_devolucion_cod_devolucion_cod_pedido UNIQUE (cod_devolucion, cod_pedido);


--
-- Name: ix_asignaciones_reposicion_cod_solicitud; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_asignaciones_reposicion_cod_solicitud ON compras.asignaciones_reposicion USING btree (cod_solicitud);


--
-- Name: ix_decisiones_aprobacion_cod_orden; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_decisiones_aprobacion_cod_orden ON compras.decisiones_aprobacion USING btree (cod_orden);


--
-- Name: ix_decisiones_aprobacion_cod_usuario; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_decisiones_aprobacion_cod_usuario ON compras.decisiones_aprobacion USING btree (cod_usuario);


--
-- Name: ix_detalle_recepcion_compra_cod_orden_num_linea_compra; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_detalle_recepcion_compra_cod_orden_num_linea_compra ON compras.detalle_recepcion_compra USING btree (cod_orden, num_linea_compra);


--
-- Name: ix_detalle_recepcion_compra_cod_recepcion_cod_orden; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_detalle_recepcion_compra_cod_recepcion_cod_orden ON compras.detalle_recepcion_compra USING btree (cod_recepcion, cod_orden);


--
-- Name: ix_lineas_compra_cod_oferta_cod_producto; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_lineas_compra_cod_oferta_cod_producto ON compras.lineas_compra USING btree (cod_oferta, cod_producto);


--
-- Name: ix_lineas_compra_cod_producto; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_lineas_compra_cod_producto ON compras.lineas_compra USING btree (cod_producto);


--
-- Name: ix_ofertas_proveedor_cod_producto; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ofertas_proveedor_cod_producto ON compras.ofertas_proveedor USING btree (cod_producto);


--
-- Name: ix_ofertas_proveedor_ruc; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ofertas_proveedor_ruc ON compras.ofertas_proveedor USING btree (ruc);


--
-- Name: ix_ordenes_compra_cod_almacen; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ordenes_compra_cod_almacen ON compras.ordenes_compra USING btree (cod_almacen);


--
-- Name: ix_ordenes_compra_cod_umbral; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ordenes_compra_cod_umbral ON compras.ordenes_compra USING btree (cod_umbral);


--
-- Name: ix_ordenes_compra_estado_fecha; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ordenes_compra_estado_fecha ON compras.ordenes_compra USING btree (estado, fecha);


--
-- Name: ix_ordenes_compra_ruc; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_ordenes_compra_ruc ON compras.ordenes_compra USING btree (ruc);


--
-- Name: ix_recepciones_compra_cod_orden; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_recepciones_compra_cod_orden ON compras.recepciones_compra USING btree (cod_orden);


--
-- Name: ix_solicitudes_reposicion_cod_producto_cod_almacen; Type: INDEX; Schema: compras; Owner: -
--

CREATE INDEX ix_solicitudes_reposicion_cod_producto_cod_almacen ON compras.solicitudes_reposicion USING btree (cod_producto, cod_almacen);


--
-- Name: ix_asignaciones_ticket_cod_usuario; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_asignaciones_ticket_cod_usuario ON crm.asignaciones_ticket USING btree (cod_usuario);


--
-- Name: ix_campania_producto_cod_producto; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_campania_producto_cod_producto ON crm.campania_producto USING btree (cod_producto);


--
-- Name: ix_campanias_cod_canal; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_campanias_cod_canal ON crm.campanias USING btree (cod_canal);


--
-- Name: ix_campanias_cod_promocion; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_campanias_cod_promocion ON crm.campanias USING btree (cod_promocion);


--
-- Name: ix_campanias_codigo_cupon; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_campanias_codigo_cupon ON crm.campanias USING btree (codigo_cupon);


--
-- Name: ix_clientes_cod_canal_preferido; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_clientes_cod_canal_preferido ON crm.clientes USING btree (cod_canal_preferido);


--
-- Name: ix_envios_campania_cod_cliente; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_envios_campania_cod_cliente ON crm.envios_campania USING btree (cod_cliente);


--
-- Name: ix_preferencias_contacto_cod_canal; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_preferencias_contacto_cod_canal ON crm.preferencias_contacto USING btree (cod_canal);


--
-- Name: ix_resoluciones_ticket_cod_usuario; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_resoluciones_ticket_cod_usuario ON crm.resoluciones_ticket USING btree (cod_usuario);


--
-- Name: ix_seguimientos_ticket_cod_usuario; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_seguimientos_ticket_cod_usuario ON crm.seguimientos_ticket USING btree (cod_usuario);


--
-- Name: ix_tickets_canal_origen; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_tickets_canal_origen ON crm.tickets USING btree (canal_origen);


--
-- Name: ix_tickets_cod_cliente; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_tickets_cod_cliente ON crm.tickets USING btree (cod_cliente);


--
-- Name: ix_tickets_cod_pedido_cod_cliente; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_tickets_cod_pedido_cod_cliente ON crm.tickets USING btree (cod_pedido, cod_cliente);


--
-- Name: ix_tickets_estado_prioridad; Type: INDEX; Schema: crm; Owner: -
--

CREATE INDEX ix_tickets_estado_prioridad ON crm.tickets USING btree (estado, prioridad);


--
-- Name: ux_direccion_principal; Type: INDEX; Schema: crm; Owner: -
--

CREATE UNIQUE INDEX ux_direccion_principal ON crm.direcciones_cliente USING btree (cod_cliente) WHERE es_principal;


--
-- Name: ix_abonos_reembolso_cod_reembolso; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_abonos_reembolso_cod_reembolso ON finanzas.abonos_reembolso USING btree (cod_reembolso);


--
-- Name: ix_comprobantes_cod_comprobante_ref_cod_pedido; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_comprobantes_cod_comprobante_ref_cod_pedido ON finanzas.comprobantes USING btree (cod_comprobante_ref, cod_pedido);


--
-- Name: ix_comprobantes_cod_pedido; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_comprobantes_cod_pedido ON finanzas.comprobantes USING btree (cod_pedido);


--
-- Name: ix_conciliaciones_cod_movimiento_bancario; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_conciliaciones_cod_movimiento_bancario ON finanzas.conciliaciones USING btree (cod_movimiento_bancario);


--
-- Name: ix_conciliaciones_cod_operacion; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_conciliaciones_cod_operacion ON finanzas.conciliaciones USING btree (cod_operacion);


--
-- Name: ix_detalle_comprobante_cod_producto; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_detalle_comprobante_cod_producto ON finanzas.detalle_comprobante USING btree (cod_producto);


--
-- Name: ix_detalle_factura_cod_factura_proveedor_cod_orden; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_detalle_factura_cod_factura_proveedor_cod_orden ON finanzas.detalle_factura USING btree (cod_factura_proveedor, cod_orden);


--
-- Name: ix_detalle_factura_cod_orden_num_linea_compra; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_detalle_factura_cod_orden_num_linea_compra ON finanzas.detalle_factura USING btree (cod_orden, num_linea_compra);


--
-- Name: ix_diferencias_conciliacion_cod_movimiento_bancario; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_diferencias_conciliacion_cod_movimiento_bancario ON finanzas.diferencias_conciliacion USING btree (cod_movimiento_bancario);


--
-- Name: ix_diferencias_conciliacion_cod_operacion; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_diferencias_conciliacion_cod_operacion ON finanzas.diferencias_conciliacion USING btree (cod_operacion);


--
-- Name: ix_facturas_proveedor_cod_orden_ruc; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_facturas_proveedor_cod_orden_ruc ON finanzas.facturas_proveedor USING btree (cod_orden, ruc);


--
-- Name: ix_facturas_proveedor_ruc; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_facturas_proveedor_ruc ON finanzas.facturas_proveedor USING btree (ruc);


--
-- Name: ix_importaciones_bancarias_cod_cuenta_bancaria; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_importaciones_bancarias_cod_cuenta_bancaria ON finanzas.importaciones_bancarias USING btree (cod_cuenta_bancaria);


--
-- Name: ix_movimientos_bancarios_cod_importacion; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_movimientos_bancarios_cod_importacion ON finanzas.movimientos_bancarios USING btree (cod_importacion);


--
-- Name: ix_movimientos_bancarios_estado_conciliacion_fecha; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_movimientos_bancarios_estado_conciliacion_fecha ON finanzas.movimientos_bancarios USING btree (estado_conciliacion, fecha);


--
-- Name: ix_operaciones_financieras_cod_cuenta_bancaria; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_operaciones_financieras_cod_cuenta_bancaria ON finanzas.operaciones_financieras USING btree (cod_cuenta_bancaria);


--
-- Name: ix_pagos_proveedor_cod_cuenta_pagar; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_pagos_proveedor_cod_cuenta_pagar ON finanzas.pagos_proveedor USING btree (cod_cuenta_pagar);


--
-- Name: ix_reembolsos_cod_devolucion_cod_pedido; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_reembolsos_cod_devolucion_cod_pedido ON finanzas.reembolsos USING btree (cod_devolucion, cod_pedido);


--
-- Name: ix_reembolsos_cod_pedido; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_reembolsos_cod_pedido ON finanzas.reembolsos USING btree (cod_pedido);


--
-- Name: ix_transacciones_pago_cod_pedido; Type: INDEX; Schema: finanzas; Owner: -
--

CREATE INDEX ix_transacciones_pago_cod_pedido ON finanzas.transacciones_pago USING btree (cod_pedido);


--
-- Name: ix_conteos_fisicos_cod_producto_cod_almacen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_conteos_fisicos_cod_producto_cod_almacen ON inventario.conteos_fisicos USING btree (cod_producto, cod_almacen);


--
-- Name: ix_existencias_cod_almacen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_existencias_cod_almacen ON inventario.existencias USING btree (cod_almacen);


--
-- Name: ix_movimientos_inventario_cod_conteo_cod_producto_cod_almacen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_movimientos_inventario_cod_conteo_cod_producto_cod_almacen ON inventario.movimientos_inventario USING btree (cod_conteo, cod_producto, cod_almacen);


--
-- Name: ix_movimientos_inventario_cod_despacho; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_movimientos_inventario_cod_despacho ON inventario.movimientos_inventario USING btree (cod_despacho);


--
-- Name: ix_movimientos_inventario_cod_producto_cod_almacen_fecha; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_movimientos_inventario_cod_producto_cod_almacen_fecha ON inventario.movimientos_inventario USING btree (cod_producto, cod_almacen, fecha);


--
-- Name: ix_movimientos_inventario_cod_transferencia; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_movimientos_inventario_cod_transferencia ON inventario.movimientos_inventario USING btree (cod_transferencia);


--
-- Name: ix_productos_cod_categoria; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_productos_cod_categoria ON inventario.productos USING btree (cod_categoria);


--
-- Name: ix_recepciones_devolucion_cod_almacen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_recepciones_devolucion_cod_almacen ON inventario.recepciones_devolucion USING btree (cod_almacen);


--
-- Name: ix_recepciones_devolucion_cod_devolucion_num_linea; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_recepciones_devolucion_cod_devolucion_num_linea ON inventario.recepciones_devolucion USING btree (cod_devolucion, num_linea);


--
-- Name: ix_reservas_cod_pedido_num_linea_cod_producto; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_reservas_cod_pedido_num_linea_cod_producto ON inventario.reservas USING btree (cod_pedido, num_linea, cod_producto);


--
-- Name: ix_reservas_cod_producto_cod_almacen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_reservas_cod_producto_cod_almacen ON inventario.reservas USING btree (cod_producto, cod_almacen);


--
-- Name: ix_sugerencias_transferencia_cod_producto_cod_almacen_destino; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_sugerencias_transferencia_cod_producto_cod_almacen_destino ON inventario.sugerencias_transferencia USING btree (cod_producto, cod_almacen_destino);


--
-- Name: ix_sugerencias_transferencia_cod_producto_cod_almacen_origen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_sugerencias_transferencia_cod_producto_cod_almacen_origen ON inventario.sugerencias_transferencia USING btree (cod_producto, cod_almacen_origen);


--
-- Name: ix_transferencias_cod_producto_cod_almacen_destino; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_transferencias_cod_producto_cod_almacen_destino ON inventario.transferencias USING btree (cod_producto, cod_almacen_destino);


--
-- Name: ix_transferencias_cod_producto_cod_almacen_origen; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_transferencias_cod_producto_cod_almacen_origen ON inventario.transferencias USING btree (cod_producto, cod_almacen_origen);


--
-- Name: ix_transferencias_cod_sugerencia_cod_producto_cod_almacen_orige; Type: INDEX; Schema: inventario; Owner: -
--

CREATE INDEX ix_transferencias_cod_sugerencia_cod_producto_cod_almacen_orige ON inventario.transferencias USING btree (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino);


--
-- Name: ux_movimientos_despacho_producto; Type: INDEX; Schema: inventario; Owner: -
--

CREATE UNIQUE INDEX ux_movimientos_despacho_producto ON inventario.movimientos_inventario USING btree (cod_despacho, cod_producto) WHERE (cod_despacho IS NOT NULL);


--
-- Name: ux_movimientos_transferencia_tipo; Type: INDEX; Schema: inventario; Owner: -
--

CREATE UNIQUE INDEX ux_movimientos_transferencia_tipo ON inventario.movimientos_inventario USING btree (cod_transferencia, tipo) WHERE (cod_transferencia IS NOT NULL);


--
-- Name: ix_auditoria_cod_usuario; Type: INDEX; Schema: seguridad; Owner: -
--

CREATE INDEX ix_auditoria_cod_usuario ON seguridad.auditoria USING btree (cod_usuario);


--
-- Name: ix_rol_permisos_cod_permiso; Type: INDEX; Schema: seguridad; Owner: -
--

CREATE INDEX ix_rol_permisos_cod_permiso ON seguridad.rol_permisos USING btree (cod_permiso);


--
-- Name: ix_usuario_roles_cod_rol; Type: INDEX; Schema: seguridad; Owner: -
--

CREATE INDEX ix_usuario_roles_cod_rol ON seguridad.usuario_roles USING btree (cod_rol);


--
-- Name: ix_cupon_categoria_cod_categoria; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_cupon_categoria_cod_categoria ON ventas.cupon_categoria USING btree (cod_categoria);


--
-- Name: ix_cupon_producto_cod_producto; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_cupon_producto_cod_producto ON ventas.cupon_producto USING btree (cod_producto);


--
-- Name: ix_detalle_devolucion_cod_devolucion_cod_pedido; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_detalle_devolucion_cod_devolucion_cod_pedido ON ventas.detalle_devolucion USING btree (cod_devolucion, cod_pedido);


--
-- Name: ix_detalle_devolucion_cod_pedido_num_linea_pedido; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_detalle_devolucion_cod_pedido_num_linea_pedido ON ventas.detalle_devolucion USING btree (cod_pedido, num_linea_pedido);


--
-- Name: ix_detalle_pedido_cod_producto; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_detalle_pedido_cod_producto ON ventas.detalle_pedido USING btree (cod_producto);


--
-- Name: ix_opciones_entrega_cod_almacen; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_opciones_entrega_cod_almacen ON ventas.opciones_entrega USING btree (cod_almacen);


--
-- Name: ix_pedido_cupon_codigo; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedido_cupon_codigo ON ventas.pedido_cupon USING btree (codigo);


--
-- Name: ix_pedido_promocion_cod_promocion; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedido_promocion_cod_promocion ON ventas.pedido_promocion USING btree (cod_promocion);


--
-- Name: ix_pedidos_cod_almacen; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_cod_almacen ON ventas.pedidos USING btree (cod_almacen);


--
-- Name: ix_pedidos_cod_campania; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_cod_campania ON ventas.pedidos USING btree (cod_campania);


--
-- Name: ix_pedidos_cod_cliente; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_cod_cliente ON ventas.pedidos USING btree (cod_cliente);


--
-- Name: ix_pedidos_cod_cliente_num_direccion; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_cod_cliente_num_direccion ON ventas.pedidos USING btree (cod_cliente, num_direccion);


--
-- Name: ix_pedidos_cod_opcion; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_cod_opcion ON ventas.pedidos USING btree (cod_opcion);


--
-- Name: ix_pedidos_estado_pedido_fecha_creacion; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_pedidos_estado_pedido_fecha_creacion ON ventas.pedidos USING btree (estado_pedido, fecha_creacion);


--
-- Name: ix_promocion_categoria_cod_categoria; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_promocion_categoria_cod_categoria ON ventas.promocion_categoria USING btree (cod_categoria);


--
-- Name: ix_promocion_producto_cod_producto; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_promocion_producto_cod_producto ON ventas.promocion_producto USING btree (cod_producto);


--
-- Name: ix_solicitudes_devolucion_cod_pedido; Type: INDEX; Schema: ventas; Owner: -
--

CREATE INDEX ix_solicitudes_devolucion_cod_pedido ON ventas.solicitudes_devolucion USING btree (cod_pedido);


--
-- Name: asignaciones_reposicion tg_asignaciones_reposicion_coherencia; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_asignaciones_reposicion_coherencia BEFORE INSERT OR UPDATE ON compras.asignaciones_reposicion FOR EACH ROW EXECUTE FUNCTION compras.fn_validar_asignacion();


--
-- Name: asignaciones_reposicion tg_asignaciones_reposicion_propagar; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_asignaciones_reposicion_propagar AFTER INSERT OR DELETE OR UPDATE ON compras.asignaciones_reposicion FOR EACH ROW EXECUTE FUNCTION compras.fn_asignaciones_propagar();


--
-- Name: decisiones_aprobacion tg_decisiones_aprobacion_aplicar; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_decisiones_aprobacion_aplicar AFTER INSERT ON compras.decisiones_aprobacion FOR EACH ROW EXECUTE FUNCTION compras.fn_decisiones_aplicar();


--
-- Name: decisiones_aprobacion tg_decisiones_aprobacion_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_decisiones_aprobacion_reglas BEFORE INSERT OR UPDATE ON compras.decisiones_aprobacion FOR EACH ROW EXECUTE FUNCTION compras.fn_decisiones_reglas();


--
-- Name: detalle_recepcion_compra tg_detalle_recepcion_compra_propagar; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_detalle_recepcion_compra_propagar AFTER INSERT ON compras.detalle_recepcion_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_detalle_recepcion_propagar();


--
-- Name: detalle_recepcion_compra tg_detalle_recepcion_compra_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_detalle_recepcion_compra_reglas BEFORE INSERT OR DELETE OR UPDATE ON compras.detalle_recepcion_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_detalle_recepcion_reglas();


--
-- Name: incidencias_recepcion tg_incidencias_recepcion_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_incidencias_recepcion_reglas BEFORE INSERT OR UPDATE ON compras.incidencias_recepcion FOR EACH ROW EXECUTE FUNCTION compras.fn_incidencias_reglas();


--
-- Name: lineas_compra tg_lineas_compra_oferta; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_lineas_compra_oferta BEFORE INSERT OR UPDATE OF cod_oferta, cod_orden, cod_producto ON compras.lineas_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_validar_oferta_linea();


--
-- Name: lineas_compra tg_lineas_compra_propagar; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_lineas_compra_propagar AFTER INSERT OR DELETE OR UPDATE ON compras.lineas_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_lineas_propagar();


--
-- Name: lineas_compra tg_lineas_compra_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_lineas_compra_reglas BEFORE INSERT OR DELETE OR UPDATE ON compras.lineas_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_lineas_reglas();


--
-- Name: ofertas_proveedor tg_ofertas_proveedor_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_ofertas_proveedor_reglas BEFORE UPDATE ON compras.ofertas_proveedor FOR EACH ROW EXECUTE FUNCTION compras.fn_ofertas_reglas();


--
-- Name: ordenes_compra tg_ordenes_compra_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_ordenes_compra_reglas BEFORE INSERT OR UPDATE ON compras.ordenes_compra FOR EACH ROW EXECUTE FUNCTION compras.fn_ordenes_reglas();


--
-- Name: solicitudes_reposicion tg_solicitudes_reposicion_reglas; Type: TRIGGER; Schema: compras; Owner: -
--

CREATE TRIGGER tg_solicitudes_reposicion_reglas BEFORE INSERT OR UPDATE ON compras.solicitudes_reposicion FOR EACH ROW EXECUTE FUNCTION compras.fn_solicitudes_reglas();


--
-- Name: clientes tg_clientes_reglas; Type: TRIGGER; Schema: crm; Owner: -
--

CREATE TRIGGER tg_clientes_reglas BEFORE INSERT OR UPDATE ON crm.clientes FOR EACH ROW EXECUTE FUNCTION crm.fn_clientes_reglas();


--
-- Name: envios_campania tg_envios_campania_reglas; Type: TRIGGER; Schema: crm; Owner: -
--

CREATE TRIGGER tg_envios_campania_reglas BEFORE INSERT OR UPDATE ON crm.envios_campania FOR EACH ROW EXECUTE FUNCTION crm.fn_envios_campania_reglas();


--
-- Name: preferencias_contacto tg_preferencias_contacto_reglas; Type: TRIGGER; Schema: crm; Owner: -
--

CREATE TRIGGER tg_preferencias_contacto_reglas BEFORE INSERT OR UPDATE ON crm.preferencias_contacto FOR EACH ROW EXECUTE FUNCTION crm.fn_preferencias_reglas();


--
-- Name: seguimientos_ticket tg_seguimientos_ticket_propagar; Type: TRIGGER; Schema: crm; Owner: -
--

CREATE TRIGGER tg_seguimientos_ticket_propagar AFTER INSERT ON crm.seguimientos_ticket FOR EACH ROW EXECUTE FUNCTION crm.fn_seguimientos_propagar();


--
-- Name: tickets tg_tickets_estado; Type: TRIGGER; Schema: crm; Owner: -
--

CREATE TRIGGER tg_tickets_estado BEFORE INSERT OR UPDATE ON crm.tickets FOR EACH ROW EXECUTE FUNCTION crm.fn_tickets_estado();


--
-- Name: abonos_reembolso tg_abonos_reembolso_propagar; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_abonos_reembolso_propagar AFTER INSERT OR DELETE OR UPDATE ON finanzas.abonos_reembolso FOR EACH ROW EXECUTE FUNCTION finanzas.fn_abonos_reembolso_propagar();


--
-- Name: abonos_reembolso tg_abonos_reembolso_subtipo; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_abonos_reembolso_subtipo BEFORE INSERT OR UPDATE ON finanzas.abonos_reembolso FOR EACH ROW EXECUTE FUNCTION finanzas.fn_abonos_reembolso_subtipo();


--
-- Name: comprobantes tg_comprobantes_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_comprobantes_reglas BEFORE INSERT OR UPDATE ON finanzas.comprobantes FOR EACH ROW EXECUTE FUNCTION finanzas.fn_comprobantes_reglas();


--
-- Name: conciliaciones tg_conciliaciones_propagar; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_conciliaciones_propagar AFTER INSERT OR DELETE OR UPDATE ON finanzas.conciliaciones FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliacion_propagar();


--
-- Name: conciliaciones tg_conciliaciones_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_conciliaciones_reglas BEFORE INSERT OR UPDATE ON finanzas.conciliaciones FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliaciones_reglas();


--
-- Name: cuentas_por_pagar tg_cuentas_por_pagar_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_cuentas_por_pagar_reglas BEFORE INSERT OR UPDATE ON finanzas.cuentas_por_pagar FOR EACH ROW EXECUTE FUNCTION finanzas.fn_cuentas_por_pagar_reglas();


--
-- Name: detalle_comprobante tg_detalle_comprobante_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_detalle_comprobante_reglas BEFORE INSERT OR UPDATE ON finanzas.detalle_comprobante FOR EACH ROW EXECUTE FUNCTION finanzas.fn_detalle_comprobante_reglas();


--
-- Name: detalle_factura tg_detalle_factura_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_detalle_factura_reglas BEFORE INSERT OR UPDATE ON finanzas.detalle_factura FOR EACH ROW EXECUTE FUNCTION finanzas.fn_detalle_factura_reglas();


--
-- Name: diferencias_conciliacion tg_diferencias_conciliacion_propagar; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_diferencias_conciliacion_propagar AFTER INSERT OR DELETE OR UPDATE ON finanzas.diferencias_conciliacion FOR EACH ROW EXECUTE FUNCTION finanzas.fn_conciliacion_propagar();


--
-- Name: movimientos_bancarios tg_movimientos_bancarios_estado; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_movimientos_bancarios_estado BEFORE INSERT OR UPDATE ON finanzas.movimientos_bancarios FOR EACH ROW EXECUTE FUNCTION finanzas.fn_movimientos_bancarios_estado();


--
-- Name: operaciones_financieras tg_operaciones_financieras_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_operaciones_financieras_reglas BEFORE UPDATE ON finanzas.operaciones_financieras FOR EACH ROW EXECUTE FUNCTION finanzas.fn_operaciones_reglas();


--
-- Name: otros_movimientos_financieros tg_otros_movimientos_financieros_subtipo; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_otros_movimientos_financieros_subtipo BEFORE INSERT OR UPDATE ON finanzas.otros_movimientos_financieros FOR EACH ROW EXECUTE FUNCTION finanzas.fn_otros_movimientos_financieros_subtipo();


--
-- Name: pagos_proveedor tg_pagos_proveedor_propagar; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_pagos_proveedor_propagar AFTER INSERT OR DELETE OR UPDATE ON finanzas.pagos_proveedor FOR EACH ROW EXECUTE FUNCTION finanzas.fn_pagos_proveedor_propagar();


--
-- Name: pagos_proveedor tg_pagos_proveedor_subtipo; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_pagos_proveedor_subtipo BEFORE INSERT OR UPDATE ON finanzas.pagos_proveedor FOR EACH ROW EXECUTE FUNCTION finanzas.fn_pagos_proveedor_subtipo();


--
-- Name: reembolsos tg_reembolsos_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_reembolsos_reglas BEFORE INSERT OR UPDATE ON finanzas.reembolsos FOR EACH ROW EXECUTE FUNCTION finanzas.fn_reembolsos_reglas();


--
-- Name: transacciones_pago tg_transacciones_pago_propagar; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_transacciones_pago_propagar AFTER INSERT OR DELETE OR UPDATE ON finanzas.transacciones_pago FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_propagar();


--
-- Name: transacciones_pago tg_transacciones_pago_reglas; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_transacciones_pago_reglas BEFORE INSERT OR UPDATE ON finanzas.transacciones_pago FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_reglas();


--
-- Name: transacciones_pago tg_transacciones_pago_subtipo; Type: TRIGGER; Schema: finanzas; Owner: -
--

CREATE TRIGGER tg_transacciones_pago_subtipo BEFORE INSERT OR UPDATE ON finanzas.transacciones_pago FOR EACH ROW EXECUTE FUNCTION finanzas.fn_transacciones_pago_subtipo();


--
-- Name: conteos_fisicos tg_conteos_generar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_conteos_generar AFTER INSERT OR UPDATE ON inventario.conteos_fisicos FOR EACH ROW EXECUTE FUNCTION inventario.fn_conteos_generar();


--
-- Name: conteos_fisicos tg_conteos_reglas; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_conteos_reglas BEFORE INSERT OR UPDATE ON inventario.conteos_fisicos FOR EACH ROW EXECUTE FUNCTION inventario.fn_conteos_reglas();


--
-- Name: despachos tg_despachos_generar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_despachos_generar AFTER INSERT ON inventario.despachos FOR EACH ROW EXECUTE FUNCTION inventario.fn_despachos_generar();


--
-- Name: despachos tg_despachos_validar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_despachos_validar BEFORE INSERT ON inventario.despachos FOR EACH ROW EXECUTE FUNCTION inventario.fn_despachos_validar();


--
-- Name: existencias tg_existencias_derivados; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_existencias_derivados BEFORE INSERT OR UPDATE ON inventario.existencias FOR EACH ROW EXECUTE FUNCTION inventario.fn_existencias_derivados();


--
-- Name: movimientos_inventario tg_movimientos_inventario_inmutables; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_movimientos_inventario_inmutables BEFORE DELETE OR UPDATE ON inventario.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION inventario.fn_movimientos_inmutables();


--
-- Name: movimientos_inventario tg_movimientos_inventario_origen; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_movimientos_inventario_origen BEFORE INSERT ON inventario.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION inventario.fn_validar_movimiento();


--
-- Name: recepciones_devolucion tg_recepciones_devolucion_generar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_recepciones_devolucion_generar AFTER INSERT ON inventario.recepciones_devolucion FOR EACH ROW EXECUTE FUNCTION inventario.fn_recepciones_devolucion_generar();


--
-- Name: recepciones_devolucion tg_recepciones_devolucion_validar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_recepciones_devolucion_validar BEFORE INSERT OR UPDATE ON inventario.recepciones_devolucion FOR EACH ROW EXECUTE FUNCTION inventario.fn_recepciones_devolucion_validar();


--
-- Name: reservas tg_reservas_existencias; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_reservas_existencias AFTER INSERT OR DELETE OR UPDATE ON inventario.reservas FOR EACH ROW EXECUTE FUNCTION inventario.fn_reservas_existencias();


--
-- Name: reservas tg_reservas_reglas; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_reservas_reglas BEFORE INSERT OR UPDATE ON inventario.reservas FOR EACH ROW EXECUTE FUNCTION inventario.fn_reservas_reglas();


--
-- Name: transferencias tg_transferencias_generar; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_transferencias_generar AFTER INSERT OR UPDATE ON inventario.transferencias FOR EACH ROW EXECUTE FUNCTION inventario.fn_transferencias_generar();


--
-- Name: transferencias tg_transferencias_reglas; Type: TRIGGER; Schema: inventario; Owner: -
--

CREATE TRIGGER tg_transferencias_reglas BEFORE INSERT OR UPDATE ON inventario.transferencias FOR EACH ROW EXECUTE FUNCTION inventario.fn_transferencias_reglas();


--
-- Name: auditoria tg_auditoria_sin_truncate; Type: TRIGGER; Schema: seguridad; Owner: -
--

CREATE TRIGGER tg_auditoria_sin_truncate BEFORE TRUNCATE ON seguridad.auditoria FOR EACH STATEMENT EXECUTE FUNCTION seguridad.fn_auditoria_solo_insercion();


--
-- Name: auditoria tg_auditoria_solo_insercion; Type: TRIGGER; Schema: seguridad; Owner: -
--

CREATE TRIGGER tg_auditoria_solo_insercion BEFORE DELETE OR UPDATE ON seguridad.auditoria FOR EACH ROW EXECUTE FUNCTION seguridad.fn_auditoria_solo_insercion();


--
-- Name: cupones tg_cupones_derivados; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_cupones_derivados BEFORE INSERT OR UPDATE ON ventas.cupones FOR EACH ROW EXECUTE FUNCTION ventas.fn_cupones_derivados();


--
-- Name: detalle_devolucion tg_detalle_devolucion_estado; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_detalle_devolucion_estado AFTER INSERT OR DELETE OR UPDATE ON ventas.detalle_devolucion FOR EACH ROW EXECUTE FUNCTION ventas.fn_detalle_devolucion_estado();


--
-- Name: detalle_devolucion tg_detalle_devolucion_reglas; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_detalle_devolucion_reglas BEFORE INSERT OR UPDATE ON ventas.detalle_devolucion FOR EACH ROW EXECUTE FUNCTION ventas.fn_detalle_devolucion_reglas();


--
-- Name: pedido_cupon tg_pedido_cupon_contar; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_pedido_cupon_contar AFTER INSERT OR DELETE OR UPDATE ON ventas.pedido_cupon FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_cupon_contar();


--
-- Name: pedido_cupon tg_pedido_cupon_validar; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_pedido_cupon_validar BEFORE INSERT OR UPDATE ON ventas.pedido_cupon FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_cupon_validar();


--
-- Name: pedido_promocion tg_pedido_promocion_validar; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_pedido_promocion_validar BEFORE INSERT OR UPDATE ON ventas.pedido_promocion FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedido_promocion_validar();


--
-- Name: pedidos tg_pedidos_reglas; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_pedidos_reglas BEFORE INSERT OR UPDATE ON ventas.pedidos FOR EACH ROW EXECUTE FUNCTION ventas.fn_pedidos_reglas();


--
-- Name: solicitudes_devolucion tg_solicitudes_devolucion_reglas; Type: TRIGGER; Schema: ventas; Owner: -
--

CREATE TRIGGER tg_solicitudes_devolucion_reglas BEFORE INSERT OR UPDATE ON ventas.solicitudes_devolucion FOR EACH ROW EXECUTE FUNCTION ventas.fn_solicitudes_devolucion_reglas();


--
-- Name: asignaciones_reposicion fk_asignaciones_reposicion_lineas_compra_cod_orden_num_linea_co; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.asignaciones_reposicion
    ADD CONSTRAINT fk_asignaciones_reposicion_lineas_compra_cod_orden_num_linea_co FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra(cod_orden, num_linea);


--
-- Name: asignaciones_reposicion fk_asignaciones_reposicion_solicitudes_reposicion_cod_solicitud; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.asignaciones_reposicion
    ADD CONSTRAINT fk_asignaciones_reposicion_solicitudes_reposicion_cod_solicitud FOREIGN KEY (cod_solicitud) REFERENCES compras.solicitudes_reposicion(cod_solicitud);


--
-- Name: decisiones_aprobacion fk_decisiones_aprobacion_ordenes_compra_cod_orden; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.decisiones_aprobacion
    ADD CONSTRAINT fk_decisiones_aprobacion_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra(cod_orden);


--
-- Name: decisiones_aprobacion fk_decisiones_aprobacion_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.decisiones_aprobacion
    ADD CONSTRAINT fk_decisiones_aprobacion_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: detalle_recepcion_compra fk_detalle_recepcion_compra_lineas_compra_cod_orden_num_linea_c; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.detalle_recepcion_compra
    ADD CONSTRAINT fk_detalle_recepcion_compra_lineas_compra_cod_orden_num_linea_c FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra(cod_orden, num_linea);


--
-- Name: detalle_recepcion_compra fk_detalle_recepcion_compra_recepciones_compra_cod_recepcion_co; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.detalle_recepcion_compra
    ADD CONSTRAINT fk_detalle_recepcion_compra_recepciones_compra_cod_recepcion_co FOREIGN KEY (cod_recepcion, cod_orden) REFERENCES compras.recepciones_compra(cod_recepcion, cod_orden);


--
-- Name: incidencias_recepcion fk_incidencias_recepcion_detalle_recepcion_compra_cod_recepcion; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.incidencias_recepcion
    ADD CONSTRAINT fk_incidencias_recepcion_detalle_recepcion_compra_cod_recepcion FOREIGN KEY (cod_recepcion, num_linea_recepcion) REFERENCES compras.detalle_recepcion_compra(cod_recepcion, num_linea);


--
-- Name: lineas_compra fk_lineas_compra_ofertas_proveedor_cod_oferta_cod_producto; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.lineas_compra
    ADD CONSTRAINT fk_lineas_compra_ofertas_proveedor_cod_oferta_cod_producto FOREIGN KEY (cod_oferta, cod_producto) REFERENCES compras.ofertas_proveedor(cod_oferta, cod_producto);


--
-- Name: lineas_compra fk_lineas_compra_ordenes_compra_cod_orden; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.lineas_compra
    ADD CONSTRAINT fk_lineas_compra_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra(cod_orden);


--
-- Name: lineas_compra fk_lineas_compra_productos_cod_producto; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.lineas_compra
    ADD CONSTRAINT fk_lineas_compra_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: ofertas_proveedor fk_ofertas_proveedor_productos_cod_producto; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ofertas_proveedor
    ADD CONSTRAINT fk_ofertas_proveedor_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: ofertas_proveedor fk_ofertas_proveedor_proveedores_ruc; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ofertas_proveedor
    ADD CONSTRAINT fk_ofertas_proveedor_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores(ruc);


--
-- Name: ordenes_compra fk_ordenes_compra_almacenes_cod_almacen; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ordenes_compra
    ADD CONSTRAINT fk_ordenes_compra_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes(cod_almacen);


--
-- Name: ordenes_compra fk_ordenes_compra_proveedores_ruc; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ordenes_compra
    ADD CONSTRAINT fk_ordenes_compra_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores(ruc);


--
-- Name: ordenes_compra fk_ordenes_compra_umbrales_aprobacion_cod_umbral; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.ordenes_compra
    ADD CONSTRAINT fk_ordenes_compra_umbrales_aprobacion_cod_umbral FOREIGN KEY (cod_umbral) REFERENCES compras.umbrales_aprobacion(cod_umbral);


--
-- Name: recepciones_compra fk_recepciones_compra_ordenes_compra_cod_orden; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.recepciones_compra
    ADD CONSTRAINT fk_recepciones_compra_ordenes_compra_cod_orden FOREIGN KEY (cod_orden) REFERENCES compras.ordenes_compra(cod_orden);


--
-- Name: solicitudes_reposicion fk_solicitudes_reposicion_existencias_cod_producto_cod_almacen; Type: FK CONSTRAINT; Schema: compras; Owner: -
--

ALTER TABLE ONLY compras.solicitudes_reposicion
    ADD CONSTRAINT fk_solicitudes_reposicion_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: asignaciones_ticket fk_asignaciones_ticket_tickets_cod_ticket; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.asignaciones_ticket
    ADD CONSTRAINT fk_asignaciones_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets(cod_ticket);


--
-- Name: asignaciones_ticket fk_asignaciones_ticket_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.asignaciones_ticket
    ADD CONSTRAINT fk_asignaciones_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: campania_producto fk_campania_producto_campanias_cod_campania; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campania_producto
    ADD CONSTRAINT fk_campania_producto_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias(cod_campania);


--
-- Name: campania_producto fk_campania_producto_productos_cod_producto; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campania_producto
    ADD CONSTRAINT fk_campania_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: campanias fk_campanias_canales_comunicacion_cod_canal; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campanias
    ADD CONSTRAINT fk_campanias_canales_comunicacion_cod_canal FOREIGN KEY (cod_canal) REFERENCES crm.canales_comunicacion(cod_canal);


--
-- Name: campanias fk_campanias_cupones_codigo_cupon; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campanias
    ADD CONSTRAINT fk_campanias_cupones_codigo_cupon FOREIGN KEY (codigo_cupon) REFERENCES ventas.cupones(codigo);


--
-- Name: campanias fk_campanias_promociones_cod_promocion; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.campanias
    ADD CONSTRAINT fk_campanias_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones(cod_promocion);


--
-- Name: clientes fk_clientes_canales_comunicacion_cod_canal_preferido; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.clientes
    ADD CONSTRAINT fk_clientes_canales_comunicacion_cod_canal_preferido FOREIGN KEY (cod_canal_preferido) REFERENCES crm.canales_comunicacion(cod_canal);


--
-- Name: direcciones_cliente fk_direcciones_cliente_clientes_cod_cliente; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.direcciones_cliente
    ADD CONSTRAINT fk_direcciones_cliente_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes(cod_cliente);


--
-- Name: envios_campania fk_envios_campania_campanias_cod_campania; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.envios_campania
    ADD CONSTRAINT fk_envios_campania_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias(cod_campania);


--
-- Name: envios_campania fk_envios_campania_clientes_cod_cliente; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.envios_campania
    ADD CONSTRAINT fk_envios_campania_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes(cod_cliente);


--
-- Name: preferencias_contacto fk_preferencias_contacto_canales_comunicacion_cod_canal; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.preferencias_contacto
    ADD CONSTRAINT fk_preferencias_contacto_canales_comunicacion_cod_canal FOREIGN KEY (cod_canal) REFERENCES crm.canales_comunicacion(cod_canal);


--
-- Name: preferencias_contacto fk_preferencias_contacto_clientes_cod_cliente; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.preferencias_contacto
    ADD CONSTRAINT fk_preferencias_contacto_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes(cod_cliente);


--
-- Name: resoluciones_ticket fk_resoluciones_ticket_tickets_cod_ticket; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.resoluciones_ticket
    ADD CONSTRAINT fk_resoluciones_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets(cod_ticket);


--
-- Name: resoluciones_ticket fk_resoluciones_ticket_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.resoluciones_ticket
    ADD CONSTRAINT fk_resoluciones_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: seguimientos_ticket fk_seguimientos_ticket_tickets_cod_ticket; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.seguimientos_ticket
    ADD CONSTRAINT fk_seguimientos_ticket_tickets_cod_ticket FOREIGN KEY (cod_ticket) REFERENCES crm.tickets(cod_ticket);


--
-- Name: seguimientos_ticket fk_seguimientos_ticket_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.seguimientos_ticket
    ADD CONSTRAINT fk_seguimientos_ticket_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: tickets fk_tickets_canales_comunicacion_canal_origen; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.tickets
    ADD CONSTRAINT fk_tickets_canales_comunicacion_canal_origen FOREIGN KEY (canal_origen) REFERENCES crm.canales_comunicacion(nombre);


--
-- Name: tickets fk_tickets_clientes_cod_cliente; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.tickets
    ADD CONSTRAINT fk_tickets_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes(cod_cliente);


--
-- Name: tickets fk_tickets_pedidos_cod_pedido_cod_cliente; Type: FK CONSTRAINT; Schema: crm; Owner: -
--

ALTER TABLE ONLY crm.tickets
    ADD CONSTRAINT fk_tickets_pedidos_cod_pedido_cod_cliente FOREIGN KEY (cod_pedido, cod_cliente) REFERENCES ventas.pedidos(cod_pedido, cod_cliente);


--
-- Name: abonos_reembolso fk_abonos_reembolso_operaciones_financieras_cod_operacion; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.abonos_reembolso
    ADD CONSTRAINT fk_abonos_reembolso_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: abonos_reembolso fk_abonos_reembolso_reembolsos_cod_reembolso; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.abonos_reembolso
    ADD CONSTRAINT fk_abonos_reembolso_reembolsos_cod_reembolso FOREIGN KEY (cod_reembolso) REFERENCES finanzas.reembolsos(cod_reembolso);


--
-- Name: comprobantes fk_comprobantes_comprobantes_cod_comprobante_ref_cod_pedido; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.comprobantes
    ADD CONSTRAINT fk_comprobantes_comprobantes_cod_comprobante_ref_cod_pedido FOREIGN KEY (cod_comprobante_ref, cod_pedido) REFERENCES finanzas.comprobantes(cod_comprobante, cod_pedido);


--
-- Name: comprobantes fk_comprobantes_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.comprobantes
    ADD CONSTRAINT fk_comprobantes_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: conciliaciones fk_conciliaciones_movimientos_bancarios_cod_movimiento_bancario; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.conciliaciones
    ADD CONSTRAINT fk_conciliaciones_movimientos_bancarios_cod_movimiento_bancario FOREIGN KEY (cod_movimiento_bancario) REFERENCES finanzas.movimientos_bancarios(cod_movimiento_bancario);


--
-- Name: conciliaciones fk_conciliaciones_operaciones_financieras_cod_operacion; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.conciliaciones
    ADD CONSTRAINT fk_conciliaciones_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: cuentas_por_pagar fk_cuentas_por_pagar_facturas_proveedor_cod_factura_proveedor; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.cuentas_por_pagar
    ADD CONSTRAINT fk_cuentas_por_pagar_facturas_proveedor_cod_factura_proveedor FOREIGN KEY (cod_factura_proveedor) REFERENCES finanzas.facturas_proveedor(cod_factura_proveedor);


--
-- Name: detalle_comprobante fk_detalle_comprobante_comprobantes_cod_comprobante; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_comprobante
    ADD CONSTRAINT fk_detalle_comprobante_comprobantes_cod_comprobante FOREIGN KEY (cod_comprobante) REFERENCES finanzas.comprobantes(cod_comprobante);


--
-- Name: detalle_comprobante fk_detalle_comprobante_productos_cod_producto; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_comprobante
    ADD CONSTRAINT fk_detalle_comprobante_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: detalle_factura fk_detalle_factura_facturas_proveedor_cod_factura_proveedor_cod; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_factura
    ADD CONSTRAINT fk_detalle_factura_facturas_proveedor_cod_factura_proveedor_cod FOREIGN KEY (cod_factura_proveedor, cod_orden) REFERENCES finanzas.facturas_proveedor(cod_factura_proveedor, cod_orden);


--
-- Name: detalle_factura fk_detalle_factura_lineas_compra_cod_orden_num_linea_compra; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.detalle_factura
    ADD CONSTRAINT fk_detalle_factura_lineas_compra_cod_orden_num_linea_compra FOREIGN KEY (cod_orden, num_linea_compra) REFERENCES compras.lineas_compra(cod_orden, num_linea);


--
-- Name: diferencias_conciliacion fk_diferencias_conciliacion_movimientos_bancarios_cod_movimient; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.diferencias_conciliacion
    ADD CONSTRAINT fk_diferencias_conciliacion_movimientos_bancarios_cod_movimient FOREIGN KEY (cod_movimiento_bancario) REFERENCES finanzas.movimientos_bancarios(cod_movimiento_bancario);


--
-- Name: diferencias_conciliacion fk_diferencias_conciliacion_operaciones_financieras_cod_operaci; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.diferencias_conciliacion
    ADD CONSTRAINT fk_diferencias_conciliacion_operaciones_financieras_cod_operaci FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: facturas_proveedor fk_facturas_proveedor_ordenes_compra_cod_orden_ruc; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.facturas_proveedor
    ADD CONSTRAINT fk_facturas_proveedor_ordenes_compra_cod_orden_ruc FOREIGN KEY (cod_orden, ruc) REFERENCES compras.ordenes_compra(cod_orden, ruc);


--
-- Name: facturas_proveedor fk_facturas_proveedor_proveedores_ruc; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.facturas_proveedor
    ADD CONSTRAINT fk_facturas_proveedor_proveedores_ruc FOREIGN KEY (ruc) REFERENCES compras.proveedores(ruc);


--
-- Name: importaciones_bancarias fk_importaciones_bancarias_cuentas_bancarias_cod_cuenta_bancari; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.importaciones_bancarias
    ADD CONSTRAINT fk_importaciones_bancarias_cuentas_bancarias_cod_cuenta_bancari FOREIGN KEY (cod_cuenta_bancaria) REFERENCES finanzas.cuentas_bancarias(cod_cuenta_bancaria);


--
-- Name: movimientos_bancarios fk_movimientos_bancarios_importaciones_bancarias_cod_importacio; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.movimientos_bancarios
    ADD CONSTRAINT fk_movimientos_bancarios_importaciones_bancarias_cod_importacio FOREIGN KEY (cod_importacion) REFERENCES finanzas.importaciones_bancarias(cod_importacion);


--
-- Name: operaciones_financieras fk_operaciones_financieras_cuentas_bancarias_cod_cuenta_bancari; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.operaciones_financieras
    ADD CONSTRAINT fk_operaciones_financieras_cuentas_bancarias_cod_cuenta_bancari FOREIGN KEY (cod_cuenta_bancaria) REFERENCES finanzas.cuentas_bancarias(cod_cuenta_bancaria);


--
-- Name: otros_movimientos_financieros fk_otros_movimientos_financieros_operaciones_financieras_cod_op; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.otros_movimientos_financieros
    ADD CONSTRAINT fk_otros_movimientos_financieros_operaciones_financieras_cod_op FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: pagos_proveedor fk_pagos_proveedor_cuentas_por_pagar_cod_cuenta_pagar; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.pagos_proveedor
    ADD CONSTRAINT fk_pagos_proveedor_cuentas_por_pagar_cod_cuenta_pagar FOREIGN KEY (cod_cuenta_pagar) REFERENCES finanzas.cuentas_por_pagar(cod_cuenta_pagar);


--
-- Name: pagos_proveedor fk_pagos_proveedor_operaciones_financieras_cod_operacion; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.pagos_proveedor
    ADD CONSTRAINT fk_pagos_proveedor_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: reembolsos fk_reembolsos_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.reembolsos
    ADD CONSTRAINT fk_reembolsos_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: reembolsos fk_reembolsos_solicitudes_devolucion_cod_devolucion_cod_pedido; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.reembolsos
    ADD CONSTRAINT fk_reembolsos_solicitudes_devolucion_cod_devolucion_cod_pedido FOREIGN KEY (cod_devolucion, cod_pedido) REFERENCES ventas.solicitudes_devolucion(cod_devolucion, cod_pedido);


--
-- Name: transacciones_pago fk_transacciones_pago_operaciones_financieras_cod_operacion; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.transacciones_pago
    ADD CONSTRAINT fk_transacciones_pago_operaciones_financieras_cod_operacion FOREIGN KEY (cod_operacion) REFERENCES finanzas.operaciones_financieras(cod_operacion);


--
-- Name: transacciones_pago fk_transacciones_pago_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: finanzas; Owner: -
--

ALTER TABLE ONLY finanzas.transacciones_pago
    ADD CONSTRAINT fk_transacciones_pago_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: resultados resultados_cod_usuario_fkey; Type: FK CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.resultados
    ADD CONSTRAINT resultados_cod_usuario_fkey FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: resultados resultados_revisado_por_fkey; Type: FK CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.resultados
    ADD CONSTRAINT resultados_revisado_por_fkey FOREIGN KEY (revisado_por) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: ventas_historicas ventas_historicas_cod_producto_fkey; Type: FK CONSTRAINT; Schema: ia; Owner: -
--

ALTER TABLE ONLY ia.ventas_historicas
    ADD CONSTRAINT ventas_historicas_cod_producto_fkey FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: conteos_fisicos fk_conteos_fisicos_existencias_cod_producto_cod_almacen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.conteos_fisicos
    ADD CONSTRAINT fk_conteos_fisicos_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: despachos fk_despachos_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.despachos
    ADD CONSTRAINT fk_despachos_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: existencias fk_existencias_almacenes_cod_almacen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.existencias
    ADD CONSTRAINT fk_existencias_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes(cod_almacen);


--
-- Name: existencias fk_existencias_productos_cod_producto; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.existencias
    ADD CONSTRAINT fk_existencias_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: movimientos_inventario fk_movimientos_inventario_conteos_fisicos_cod_conteo_cod_produc; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_conteos_fisicos_cod_conteo_cod_produc FOREIGN KEY (cod_conteo, cod_producto, cod_almacen) REFERENCES inventario.conteos_fisicos(cod_conteo, cod_producto, cod_almacen);


--
-- Name: movimientos_inventario fk_movimientos_inventario_despachos_cod_despacho; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_despachos_cod_despacho FOREIGN KEY (cod_despacho) REFERENCES inventario.despachos(cod_despacho);


--
-- Name: movimientos_inventario fk_movimientos_inventario_detalle_recepcion_compra_cod_recepcio; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_detalle_recepcion_compra_cod_recepcio FOREIGN KEY (cod_recepcion_compra, num_linea_recepcion) REFERENCES compras.detalle_recepcion_compra(cod_recepcion, num_linea);


--
-- Name: movimientos_inventario fk_movimientos_inventario_existencias_cod_producto_cod_almacen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: movimientos_inventario fk_movimientos_inventario_recepciones_devolucion_cod_recepcion_; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_recepciones_devolucion_cod_recepcion_ FOREIGN KEY (cod_recepcion_dev) REFERENCES inventario.recepciones_devolucion(cod_recepcion_dev);


--
-- Name: movimientos_inventario fk_movimientos_inventario_transferencias_cod_transferencia; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.movimientos_inventario
    ADD CONSTRAINT fk_movimientos_inventario_transferencias_cod_transferencia FOREIGN KEY (cod_transferencia) REFERENCES inventario.transferencias(cod_transferencia);


--
-- Name: productos fk_productos_categorias_cod_categoria; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.productos
    ADD CONSTRAINT fk_productos_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias(cod_categoria);


--
-- Name: recepciones_devolucion fk_recepciones_devolucion_almacenes_cod_almacen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.recepciones_devolucion
    ADD CONSTRAINT fk_recepciones_devolucion_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes(cod_almacen);


--
-- Name: recepciones_devolucion fk_recepciones_devolucion_detalle_devolucion_cod_devolucion_num; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.recepciones_devolucion
    ADD CONSTRAINT fk_recepciones_devolucion_detalle_devolucion_cod_devolucion_num FOREIGN KEY (cod_devolucion, num_linea) REFERENCES ventas.detalle_devolucion(cod_devolucion, num_linea);


--
-- Name: reservas fk_reservas_detalle_pedido_cod_pedido_num_linea_cod_producto; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.reservas
    ADD CONSTRAINT fk_reservas_detalle_pedido_cod_pedido_num_linea_cod_producto FOREIGN KEY (cod_pedido, num_linea, cod_producto) REFERENCES ventas.detalle_pedido(cod_pedido, num_linea, cod_producto);


--
-- Name: reservas fk_reservas_existencias_cod_producto_cod_almacen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.reservas
    ADD CONSTRAINT fk_reservas_existencias_cod_producto_cod_almacen FOREIGN KEY (cod_producto, cod_almacen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: sugerencias_transferencia fk_sugerencias_transferencia_cod_producto_cod_almacen_destino; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.sugerencias_transferencia
    ADD CONSTRAINT fk_sugerencias_transferencia_cod_producto_cod_almacen_destino FOREIGN KEY (cod_producto, cod_almacen_destino) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: sugerencias_transferencia fk_sugerencias_transferencia_cod_producto_cod_almacen_origen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.sugerencias_transferencia
    ADD CONSTRAINT fk_sugerencias_transferencia_cod_producto_cod_almacen_origen FOREIGN KEY (cod_producto, cod_almacen_origen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: transferencias fk_transferencias_existencias_cod_producto_cod_almacen_destino; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.transferencias
    ADD CONSTRAINT fk_transferencias_existencias_cod_producto_cod_almacen_destino FOREIGN KEY (cod_producto, cod_almacen_destino) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: transferencias fk_transferencias_existencias_cod_producto_cod_almacen_origen; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.transferencias
    ADD CONSTRAINT fk_transferencias_existencias_cod_producto_cod_almacen_origen FOREIGN KEY (cod_producto, cod_almacen_origen) REFERENCES inventario.existencias(cod_producto, cod_almacen);


--
-- Name: transferencias fk_transferencias_sugerencias_transferencia_cod_sugerencia_cod_; Type: FK CONSTRAINT; Schema: inventario; Owner: -
--

ALTER TABLE ONLY inventario.transferencias
    ADD CONSTRAINT fk_transferencias_sugerencias_transferencia_cod_sugerencia_cod_ FOREIGN KEY (cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino) REFERENCES inventario.sugerencias_transferencia(cod_sugerencia, cod_producto, cod_almacen_origen, cod_almacen_destino);


--
-- Name: credenciales credenciales_cod_usuario_fkey; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.credenciales
    ADD CONSTRAINT credenciales_cod_usuario_fkey FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: auditoria fk_auditoria_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.auditoria
    ADD CONSTRAINT fk_auditoria_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: rol_permisos fk_rol_permisos_permisos_cod_permiso; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.rol_permisos
    ADD CONSTRAINT fk_rol_permisos_permisos_cod_permiso FOREIGN KEY (cod_permiso) REFERENCES seguridad.permisos(cod_permiso);


--
-- Name: rol_permisos fk_rol_permisos_roles_cod_rol; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.rol_permisos
    ADD CONSTRAINT fk_rol_permisos_roles_cod_rol FOREIGN KEY (cod_rol) REFERENCES seguridad.roles(cod_rol);


--
-- Name: usuario_roles fk_usuario_roles_roles_cod_rol; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.usuario_roles
    ADD CONSTRAINT fk_usuario_roles_roles_cod_rol FOREIGN KEY (cod_rol) REFERENCES seguridad.roles(cod_rol);


--
-- Name: usuario_roles fk_usuario_roles_usuarios_cod_usuario; Type: FK CONSTRAINT; Schema: seguridad; Owner: -
--

ALTER TABLE ONLY seguridad.usuario_roles
    ADD CONSTRAINT fk_usuario_roles_usuarios_cod_usuario FOREIGN KEY (cod_usuario) REFERENCES seguridad.usuarios(cod_usuario);


--
-- Name: cupon_categoria fk_cupon_categoria_categorias_cod_categoria; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_categoria
    ADD CONSTRAINT fk_cupon_categoria_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias(cod_categoria);


--
-- Name: cupon_categoria fk_cupon_categoria_cupones_codigo; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_categoria
    ADD CONSTRAINT fk_cupon_categoria_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones(codigo);


--
-- Name: cupon_producto fk_cupon_producto_cupones_codigo; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_producto
    ADD CONSTRAINT fk_cupon_producto_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones(codigo);


--
-- Name: cupon_producto fk_cupon_producto_productos_cod_producto; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.cupon_producto
    ADD CONSTRAINT fk_cupon_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: detalle_devolucion fk_detalle_devolucion_detalle_pedido_cod_pedido_num_linea_pedid; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_devolucion
    ADD CONSTRAINT fk_detalle_devolucion_detalle_pedido_cod_pedido_num_linea_pedid FOREIGN KEY (cod_pedido, num_linea_pedido) REFERENCES ventas.detalle_pedido(cod_pedido, num_linea);


--
-- Name: detalle_devolucion fk_detalle_devolucion_solicitudes_devolucion_cod_devolucion_cod; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_devolucion
    ADD CONSTRAINT fk_detalle_devolucion_solicitudes_devolucion_cod_devolucion_cod FOREIGN KEY (cod_devolucion, cod_pedido) REFERENCES ventas.solicitudes_devolucion(cod_devolucion, cod_pedido);


--
-- Name: detalle_pedido fk_detalle_pedido_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_pedido
    ADD CONSTRAINT fk_detalle_pedido_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: detalle_pedido fk_detalle_pedido_productos_cod_producto; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.detalle_pedido
    ADD CONSTRAINT fk_detalle_pedido_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: opciones_entrega fk_opciones_entrega_almacenes_cod_almacen; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.opciones_entrega
    ADD CONSTRAINT fk_opciones_entrega_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes(cod_almacen);


--
-- Name: pedido_cupon fk_pedido_cupon_cupones_codigo; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_cupon
    ADD CONSTRAINT fk_pedido_cupon_cupones_codigo FOREIGN KEY (codigo) REFERENCES ventas.cupones(codigo);


--
-- Name: pedido_cupon fk_pedido_cupon_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_cupon
    ADD CONSTRAINT fk_pedido_cupon_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: pedido_promocion fk_pedido_promocion_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_promocion
    ADD CONSTRAINT fk_pedido_promocion_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: pedido_promocion fk_pedido_promocion_promociones_cod_promocion; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedido_promocion
    ADD CONSTRAINT fk_pedido_promocion_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones(cod_promocion);


--
-- Name: pedidos fk_pedidos_almacenes_cod_almacen; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT fk_pedidos_almacenes_cod_almacen FOREIGN KEY (cod_almacen) REFERENCES inventario.almacenes(cod_almacen);


--
-- Name: pedidos fk_pedidos_campanias_cod_campania; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT fk_pedidos_campanias_cod_campania FOREIGN KEY (cod_campania) REFERENCES crm.campanias(cod_campania);


--
-- Name: pedidos fk_pedidos_clientes_cod_cliente; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT fk_pedidos_clientes_cod_cliente FOREIGN KEY (cod_cliente) REFERENCES crm.clientes(cod_cliente);


--
-- Name: pedidos fk_pedidos_direcciones_cliente_cod_cliente_num_direccion; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT fk_pedidos_direcciones_cliente_cod_cliente_num_direccion FOREIGN KEY (cod_cliente, num_direccion) REFERENCES crm.direcciones_cliente(cod_cliente, num_direccion);


--
-- Name: pedidos fk_pedidos_opciones_entrega_cod_opcion; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.pedidos
    ADD CONSTRAINT fk_pedidos_opciones_entrega_cod_opcion FOREIGN KEY (cod_opcion) REFERENCES ventas.opciones_entrega(cod_opcion);


--
-- Name: promocion_categoria fk_promocion_categoria_categorias_cod_categoria; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_categoria
    ADD CONSTRAINT fk_promocion_categoria_categorias_cod_categoria FOREIGN KEY (cod_categoria) REFERENCES inventario.categorias(cod_categoria);


--
-- Name: promocion_categoria fk_promocion_categoria_promociones_cod_promocion; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_categoria
    ADD CONSTRAINT fk_promocion_categoria_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones(cod_promocion);


--
-- Name: promocion_producto fk_promocion_producto_productos_cod_producto; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_producto
    ADD CONSTRAINT fk_promocion_producto_productos_cod_producto FOREIGN KEY (cod_producto) REFERENCES inventario.productos(cod_producto);


--
-- Name: promocion_producto fk_promocion_producto_promociones_cod_promocion; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.promocion_producto
    ADD CONSTRAINT fk_promocion_producto_promociones_cod_promocion FOREIGN KEY (cod_promocion) REFERENCES ventas.promociones(cod_promocion);


--
-- Name: solicitudes_devolucion fk_solicitudes_devolucion_pedidos_cod_pedido; Type: FK CONSTRAINT; Schema: ventas; Owner: -
--

ALTER TABLE ONLY ventas.solicitudes_devolucion
    ADD CONSTRAINT fk_solicitudes_devolucion_pedidos_cod_pedido FOREIGN KEY (cod_pedido) REFERENCES ventas.pedidos(cod_pedido);


--
-- Name: credenciales api_credenciales; Type: POLICY; Schema: seguridad; Owner: -
--

CREATE POLICY api_credenciales ON seguridad.credenciales TO erp_api USING (true) WITH CHECK (true);


--
-- Name: credenciales; Type: ROW SECURITY; Schema: seguridad; Owner: -
--

ALTER TABLE seguridad.credenciales ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--



