-- =====================================================================
-- ERP Novatech · Procedimiento de población de la base de datos
-- Sistemas de Información Integrados · UPAO 2026-20
--
-- Crea el procedimiento poblacion.sp_poblar_novatech(p_clientes, p_pedidos),
-- que genera clientes y pedidos recorriendo el flujo real del negocio:
--   borrador → pendiente de pago → cobro → confirmación (reserva de stock)
--   → despacho (salida en el kárdex) → entrega.
-- Cada paso es un INSERT/UPDATE normal, de modo que lo validan los
-- triggers y restricciones del modelo (no se desactiva ninguna regla).
--
-- Uso:
--   CALL poblacion.sp_poblar_novatech(10, 30);  -- 10 clientes y 30 pedidos
--
-- Requisitos: el esquema del ERP (01_esquema_novatech.sql), con al menos un
-- almacén ALM-TRU, productos activos y la cuenta bancaria CTA-BCP-01
-- (02_poblacion_datos.sql los incluye). Es reejecutable: cada llamada agrega
-- registros nuevos con códigos correlativos.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS poblacion;
COMMENT ON SCHEMA poblacion IS 'Procedimientos para poblar la base de datos del ERP con datos de prueba coherentes.';

-- Siguiente código correlativo de una tabla: PED-0012, CLI-021, etc.
CREATE OR REPLACE FUNCTION poblacion.fn_siguiente(p_tabla TEXT, p_columna TEXT, p_prefijo TEXT, p_ancho INT DEFAULT 4)
RETURNS TEXT LANGUAGE plpgsql AS $$
DECLARE v_n INT;
BEGIN
  EXECUTE format('SELECT coalesce(max(nullif(regexp_replace(%I, ''\D'', '''', ''g''), '''')::int), 0) + 1 FROM %s WHERE %I LIKE $1',
                 p_columna, p_tabla, p_columna)
     INTO v_n USING p_prefijo || '-%';
  RETURN p_prefijo || '-' || lpad(v_n::text, p_ancho, '0');
END $$;

-- Asegura stock disponible de un producto en un almacén con una entrada manual
CREATE OR REPLACE PROCEDURE poblacion.sp_asegurar_stock(p_producto TEXT, p_almacen TEXT, p_necesario INT)
LANGUAGE plpgsql AS $$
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

CREATE OR REPLACE PROCEDURE poblacion.sp_poblar_novatech(p_clientes INT DEFAULT 10, p_pedidos INT DEFAULT 30)
LANGUAGE plpgsql AS $$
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

  /* 1. Clientes con dirección y preferencias de contacto (consentimiento por canal) */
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

  /* 2. Pedidos de los últimos 90 días, cada uno avanzado hasta un estado distinto */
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

    -- Líneas: 1 a 3 productos distintos
    v_lineas := 1 + floor(random() * 3)::int; j := 0;
    FOR r IN SELECT cod_producto, precio_venta FROM inventario.productos WHERE estado = 'ACTIVO' ORDER BY random() LIMIT v_lineas LOOP
      j := j + 1; v_cant := 1 + floor(random() * 3)::int;
      INSERT INTO ventas.detalle_pedido (cod_pedido, num_linea, cantidad_solicitada, precio_unitario, cod_producto) VALUES (v_ped, j, v_cant, r.precio_venta, r.cod_producto);
    END LOOP;
    SELECT sum(cantidad_solicitada * precio_unitario) INTO v_sub FROM ventas.detalle_pedido WHERE cod_pedido = v_ped;
    UPDATE ventas.pedidos SET subtotal = v_sub, total = v_sub WHERE cod_pedido = v_ped;
    c_pedidos := c_pedidos + 1;

    v_dest := floor(random() * 100)::int; -- define hasta qué estado avanza
    CONTINUE WHEN v_dest < 15;                                         -- 15 %: queda en borrador
    UPDATE ventas.pedidos SET estado_pedido = 'PENDIENTE_PAGO' WHERE cod_pedido = v_ped;
    CONTINUE WHEN v_dest < 30;                                         -- 15 %: pendiente de pago

    -- Cobro aprobado (operación financiera + transacción de pago)
    v_op := poblacion.fn_siguiente('finanzas.operaciones_financieras', 'cod_operacion', 'OPF');
    INSERT INTO finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
    VALUES (v_op, v_fecha + interval '20 minutes', v_sub, 'INGRESO', (ARRAY['TARJETA','TRANSFERENCIA','BILLETERA'])[1 + floor(random() * 3)::int], 'POB-' || substr(v_ped, 5), 'TRANSACCION_PAGO', 'CTA-BCP-01');
    INSERT INTO finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) VALUES (v_op, 'Pasarela web', 'POB-' || substr(v_ped, 5), 'PAGADO', v_ped);

    -- Confirmación con reserva de stock (se repone si hace falta)
    FOR r IN SELECT num_linea, cod_producto, cantidad_solicitada FROM ventas.detalle_pedido WHERE cod_pedido = v_ped LOOP
      CALL poblacion.sp_asegurar_stock(r.cod_producto, 'ALM-TRU', r.cantidad_solicitada);
    END LOOP;
    UPDATE ventas.pedidos SET estado_pedido = 'CONFIRMADO' WHERE cod_pedido = v_ped;
    FOR r IN SELECT num_linea, cod_producto, cantidad_solicitada FROM ventas.detalle_pedido WHERE cod_pedido = v_ped LOOP
      INSERT INTO inventario.reservas (cod_reserva, tipo, cantidad, cod_producto, cod_almacen, cod_pedido, num_linea)
      VALUES ('RES-' || v_ped || '-' || r.num_linea, 'CONFIRMADA', r.cantidad_solicitada, r.cod_producto, 'ALM-TRU', v_ped, r.num_linea);
    END LOOP;
    CONTINUE WHEN v_dest < 40;                                         -- 10 %: confirmado

    -- Despacho: el trigger registra la salida en el kárdex y consume la reserva
    UPDATE ventas.pedidos SET estado_pedido = 'EMBALADO', fecha_embalaje = v_fecha + interval '1 day' WHERE cod_pedido = v_ped;
    v_des := poblacion.fn_siguiente('inventario.despachos', 'cod_despacho', 'DES');
    INSERT INTO inventario.despachos (cod_despacho, fecha, transportista, referencia_seguimiento, cod_pedido)
    VALUES (v_des, v_fecha + interval '1 day 4 hours', (ARRAY['Olva Courier','Shalom','Serpost'])[1 + floor(random() * 3)::int], 'GUIA-' || substr(v_ped, 5), v_ped);
    CONTINUE WHEN v_dest < 50;                                         -- 10 %: despachado

    UPDATE ventas.pedidos SET estado_pedido = 'ENTREGADO', fecha_entrega = v_fecha + interval '3 days', referencia_entrega = 'Recibido por el titular'
    WHERE cod_pedido = v_ped;                                          -- 50 %: entregado
    c_entregados := c_entregados + 1;
  END LOOP;

  INSERT INTO seguridad.auditoria (cod_usuario, modulo, accion, entidad, id_registro, detalle)
  VALUES (NULL, 'poblacion', 'Ejecutó procedimiento de población', 'sp_poblar_novatech', NULL,
          jsonb_build_object('clientes', c_clientes, 'pedidos', c_pedidos, 'entregados', c_entregados));
  RAISE NOTICE 'Población terminada: % clientes, % pedidos (% entregados).', c_clientes, c_pedidos, c_entregados;
END $$;

COMMENT ON PROCEDURE poblacion.sp_poblar_novatech(INT, INT) IS
  'Genera clientes y pedidos de prueba recorriendo el flujo real (borrador, pago, confirmación, despacho, entrega) bajo las reglas del modelo.';

-- El procedimiento no debe poder ejecutarse desde la API pública de Supabase
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA poblacion FROM PUBLIC;
REVOKE ALL ON ALL PROCEDURES IN SCHEMA poblacion FROM PUBLIC;
