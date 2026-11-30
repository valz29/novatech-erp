// ERP Novatech · Operaciones de los bloques finales:
// pedidos (edición, promociones, entrega, devoluciones), inventario (movimientos, conteos, transferencias),
// reembolsos, campañas, tickets, seguridad (contraseña, permisos, auditoría), integración (tienda, banco) y reportes.
// Las reglas de negocio siguen viviendo en los triggers; aquí se traducen peticiones a INSERT/UPDATE.

export function registrar(R, c) {
  const { sql, HttpError, exigir, auditar, siguiente, etq, fecha, fechaHora, num, r2, bcrypt } = c;
  const algun = (u, ...mods) => { if (!mods.some((m) => u.modulos.includes(m))) throw new HttpError(403, "Tu rol no tiene permiso para esta acción."); };
  const texto = (v, min, msg) => { const t = String(v ?? "").trim(); if (t.length < min) throw new HttpError(400, msg); return t; };
  const movCod = "'MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0')";

  /* ================= PEDIDOS: cálculo con cupón y promoción (RF-001, RF-002, RF-008) ================= */
  async function calcularPedido(tx, b) {
    const lineas = (b.lineas || []).filter((l) => l.cod && +l.cant > 0);
    if (!lineas.length) throw new HttpError(400, "Agrega al menos un producto.");
    const precios = await tx`select cod_producto, precio_venta, cod_categoria from inventario.productos where cod_producto in ${tx(lineas.map((l) => l.cod))} and estado = 'ACTIVO'`;
    const det = lineas.map((l, i) => {
      const p = precios.find((x) => x.cod_producto === l.cod); if (!p) throw new HttpError(400, `El producto ${l.cod} no está activo.`);
      return { num_linea: i + 1, cantidad_solicitada: +l.cant, precio_unitario: num(p.precio_venta), cod_producto: l.cod, cat: p.cod_categoria };
    });
    const sub = r2(det.reduce((s, l) => s + l.cantidad_solicitada * l.precio_unitario, 0));
    let descCupon = 0, cup = null, descPromo = 0, promo = null;
    if (b.cupon) {
      [cup] = await tx`select * from ventas.cupones where codigo = ${String(b.cupon).toUpperCase()}`;
      if (!cup) throw new HttpError(400, "El cupón no existe.");
      descCupon = cup.tipo_beneficio === "PORCENTUAL" ? r2(sub * num(cup.valor_beneficio) / 100) : cup.tipo_beneficio === "IMPORTE_FIJO" ? Math.min(num(cup.valor_beneficio), sub) : 0;
    }
    if (b.promocion) {
      [promo] = await tx`select * from ventas.promociones where cod_promocion = ${b.promocion}`;
      if (!promo) throw new HttpError(400, "La promoción no existe.");
      const prods = (await tx`select cod_producto from ventas.promocion_producto where cod_promocion = ${promo.cod_promocion}`).map((x) => x.cod_producto);
      const cats = (await tx`select cod_categoria from ventas.promocion_categoria where cod_promocion = ${promo.cod_promocion}`).map((x) => x.cod_categoria);
      const eleg = det.filter((l) => (!prods.length && !cats.length) || prods.includes(l.cod_producto) || cats.includes(l.cat));
      const subE = eleg.reduce((s, l) => s + l.cantidad_solicitada * l.precio_unitario, 0), cantE = eleg.reduce((s, l) => s + l.cantidad_solicitada, 0);
      const v = num(promo.valor_beneficio);
      if (promo.tipo_beneficio === "PORCENTUAL" || promo.tipo_beneficio === "POR_CANTIDAD") descPromo = r2(subE * v / 100);
      else if (promo.tipo_beneficio === "IMPORTE_FIJO") descPromo = Math.min(v, subE);
      else if (promo.tipo_beneficio === "COMPRE_X_LLEVE_Y") { const min = Math.min(...eleg.map((l) => l.precio_unitario)); descPromo = eleg.length ? r2(Math.min(v, cantE) * min) : 0; }
    }
    if (descCupon + descPromo > sub) throw new HttpError(400, "Los descuentos no pueden superar el subtotal.");
    const modalidad = b.modalidad === "RETIRO" ? "RETIRO" : "DOMICILIO";
    let numDir = null;
    if (modalidad === "DOMICILIO") {
      if (b.num_direccion) numDir = +b.num_direccion;
      else if (String(b.direccion || "").trim().length >= 5) {
        const [d] = await tx`select coalesce(max(num_direccion), 0) + 1 n from crm.direcciones_cliente where cod_cliente = ${b.cod_cliente}`;
        numDir = d.n;
        await tx`insert into crm.direcciones_cliente (cod_cliente, num_direccion, calle, numero, distrito, ciudad, es_principal)
                 values (${b.cod_cliente}, ${numDir}, ${String(b.direccion).trim()}, 's/n', 'Trujillo', 'Trujillo', false)`;
      }
    }
    return { det, sub, descCupon, cup, descPromo, promo, modalidad, numDir, total: r2(sub - descCupon - descPromo) };
  }
  async function guardarLineas(tx, cod, k) {
    await tx`insert into ventas.detalle_pedido ${tx(k.det.map(({ cat, ...l }) => ({ ...l, cod_pedido: cod })))}`;
    if (k.cup) await tx`insert into ventas.pedido_cupon (cod_pedido, codigo, monto_descuento) values (${cod}, ${k.cup.codigo}, ${k.descCupon})`;
    if (k.promo) await tx`insert into ventas.pedido_promocion (cod_pedido, cod_promocion, monto_descuento) values (${cod}, ${k.promo.cod_promocion}, ${k.descPromo})`;
  }
  R["POST /pedidos"] = async (u, b) => {
    exigir(u, "m1");
    return sql.begin(async (tx) => {
      const k = await calcularPedido(tx, b);
      const cod = await siguiente(tx, "ventas.pedidos", "cod_pedido", "PED");
      await tx`insert into ventas.pedidos (cod_pedido, modalidad_entrega, canal_origen, subtotal, descuento_total, total, cod_cliente, num_direccion, cod_almacen, cod_campania)
               values (${cod}, ${k.modalidad}, 'INTERNO', ${k.sub}, ${r2(k.descCupon + k.descPromo)}, ${k.total}, ${b.cod_cliente}, ${k.numDir}, 'ALM-TRU', ${b.campania || null})`;
      await guardarLineas(tx, cod, k);
      await auditar(tx, u, "ventas", "Creó pedido en borrador", "pedidos", cod, { total: k.total });
      return { cod };
    });
  };
  R["POST /pedidos/:cod/editar"] = async (u, b, { cod }) => {
    exigir(u, "m1");
    return sql.begin(async (tx) => {
      const [p] = await tx`select estado_pedido from ventas.pedidos where cod_pedido = ${cod} for update`;
      if (!p || p.estado_pedido !== "BORRADOR") throw new HttpError(400, "Solo se modifica un pedido en borrador.");
      await tx`delete from ventas.pedido_cupon where cod_pedido = ${cod}`;
      await tx`delete from ventas.pedido_promocion where cod_pedido = ${cod}`;
      await tx`delete from ventas.detalle_pedido where cod_pedido = ${cod}`;
      await tx`update ventas.pedidos set subtotal = 0, descuento_total = 0, total = 0 where cod_pedido = ${cod}`;
      const k = await calcularPedido(tx, b);
      await tx`update ventas.pedidos set modalidad_entrega = ${k.modalidad}, cod_cliente = ${b.cod_cliente}, num_direccion = ${k.numDir},
               subtotal = ${k.sub}, descuento_total = ${r2(k.descCupon + k.descPromo)}, total = ${k.total} where cod_pedido = ${cod}`;
      await guardarLineas(tx, cod, k);
      await auditar(tx, u, "ventas", "Modificó pedido en borrador", "pedidos", cod, { total: k.total });
      return { cod };
    });
  };
  // RF-033 · Preparar (marca líneas preparadas) y RF-013 · registrar entrega
  R["POST /pedidos/:cod/preparar"] = async (u, b, { cod }) => {
    exigir(u, "m2");
    return sql.begin(async (tx) => {
      const r = await tx`update ventas.pedidos set estado_pedido = 'EN_PREPARACION' where cod_pedido = ${cod} and estado_pedido = 'CONFIRMADO' returning cod_pedido`;
      if (!r.length) throw new HttpError(400, "Solo se prepara un pedido confirmado.");
      await tx`update ventas.detalle_pedido set cantidad_preparada = cantidad_solicitada where cod_pedido = ${cod}`;
      await auditar(tx, u, "inventario", "Inició preparación del pedido", "pedidos", cod);
      return { ok: true };
    });
  };
  R["POST /pedidos/:cod/entregar"] = async (u, b, { cod }) => {
    algun(u, "m1", "m2");
    const ref = texto(b.referencia, 3, "Indica quién recibió o la constancia de entrega.");
    return sql.begin(async (tx) => {
      const r = await tx`update ventas.pedidos set estado_pedido = 'ENTREGADO', fecha_entrega = now(), referencia_entrega = ${ref} where cod_pedido = ${cod} and estado_pedido = 'DESPACHADO' returning cod_pedido`;
      if (!r.length) throw new HttpError(400, "Solo se registra la entrega de un pedido despachado.");
      await auditar(tx, u, "ventas", "Registró entrega del pedido", "pedidos", cod, { ref });
      return { ok: true };
    });
  };

  /* ================= DEVOLUCIONES Y REEMBOLSOS (RF-014, RF-016, RF-036, RF-068 a RF-070) ================= */
  R["POST /devoluciones"] = async (u, b) => {
    algun(u, "m1", "m5");
    const motivo = texto(b.motivo, 3, "Elige el motivo de la devolución.");
    const lineas = (b.lineas || []).filter((l) => +l.cant > 0);
    if (!lineas.length) throw new HttpError(400, "Indica al menos una unidad a devolver.");
    return sql.begin(async (tx) => {
      const cod = await siguiente(tx, "ventas.solicitudes_devolucion", "cod_devolucion", "DEV");
      await tx`insert into ventas.solicitudes_devolucion (cod_devolucion, motivo, descripcion, cod_pedido) values (${cod}, ${motivo}, ${b.descripcion || null}, ${b.pedido})`;
      for (const [i, l] of lineas.entries())
        await tx`insert into ventas.detalle_devolucion (cod_devolucion, num_linea, cantidad_solicitada, cod_pedido, num_linea_pedido) values (${cod}, ${i + 1}, ${+l.cant}, ${b.pedido}, ${+l.linea})`;
      await auditar(tx, u, "ventas", "Registró solicitud de devolución", "solicitudes_devolucion", cod, { pedido: b.pedido });
      return { cod };
    });
  };
  R["POST /devoluciones/:cod/recepcion"] = async (u, b, { cod }) => {
    exigir(u, "m2");
    const lineas = (b.lineas || []).filter((l) => +l.cant > 0);
    if (!lineas.length) throw new HttpError(400, "Registra al menos una unidad recibida.");
    return sql.begin(async (tx) => {
      const cods = [];
      for (const l of lineas) {
        const rd = await siguiente(tx, "inventario.recepciones_devolucion", "cod_recepcion_dev", "RDV");
        await tx`insert into inventario.recepciones_devolucion (cod_recepcion_dev, cantidad_recibida, condicion, cod_devolucion, num_linea, cod_almacen)
                 values (${rd}, ${+l.cant}, ${l.condicion === "MERMA" ? "MERMA" : "REINTEGRABLE"}, ${cod}, ${+l.linea}, ${b.almacen || "ALM-TRU"})`;
        cods.push(rd);
      }
      const [d] = await tx`select estado from ventas.solicitudes_devolucion where cod_devolucion = ${cod}`;
      await auditar(tx, u, "inventario", "Procesó devolución recibida", "recepciones_devolucion", cods.join(","), { devolucion: cod });
      return { estado: etq(d.estado) };
    });
  };
  R["POST /reembolsos"] = async (u, b) => {
    exigir(u, "m4");
    const imp = r2(+b.importe || 0); if (!(imp > 0)) throw new HttpError(400, "El importe debe ser mayor que cero.");
    const origen = ["CANCELACION", "DEVOLUCION", "OTRO"].includes(b.origen) ? b.origen : "OTRO";
    return sql.begin(async (tx) => {
      const cod = await siguiente(tx, "finanzas.reembolsos", "cod_reembolso", "RMB");
      await tx`insert into finanzas.reembolsos (cod_reembolso, origen, importe_original, cod_pedido, cod_devolucion) values (${cod}, ${origen}, ${imp}, ${b.pedido}, ${origen === "DEVOLUCION" ? b.devolucion : null})`;
      await auditar(tx, u, "finanzas", "Generó reembolso pendiente", "reembolsos", cod, { pedido: b.pedido, importe: imp });
      return { cod };
    });
  };
  R["POST /reembolsos/:cod/abonar"] = async (u, b, { cod }) => {
    exigir(u, "m4");
    const imp = r2(+b.importe || 0); if (!(imp > 0)) throw new HttpError(400, "El importe debe ser mayor que cero.");
    const ref = texto(b.ref, 4, "Indica la referencia del abono.");
    return sql.begin(async (tx) => {
      const [r] = await tx`select saldo_pendiente from finanzas.reembolsos where cod_reembolso = ${cod} for update`;
      if (!r) throw new HttpError(404, "El reembolso no existe.");
      if (imp > num(r.saldo_pendiente)) throw new HttpError(400, `El abono supera el saldo pendiente (S/ ${num(r.saldo_pendiente).toFixed(2)}).`);
      const op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
      await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
               values (${op}, now(), ${imp}, 'EGRESO', ${String(b.metodo || "TRANSFERENCIA").toUpperCase()}, ${ref}, 'ABONO_REEMBOLSO', ${b.cuenta || null})`;
      await tx`insert into finanzas.abonos_reembolso (cod_operacion, cod_reembolso) values (${op}, ${cod})`;
      const [x] = await tx`select estado from finanzas.reembolsos where cod_reembolso = ${cod}`;
      await auditar(tx, u, "finanzas", "Registró ejecución de reembolso", "abonos_reembolso", op, { reembolso: cod, importe: imp });
      return { cod: op, estado: etq(x.estado) };
    });
  };

  /* ================= INVENTARIO (RF-027, RF-028, RF-032, RF-042) ================= */
  R["POST /inventario/movimientos"] = async (u, b) => {
    exigir(u, "m2");
    const motivo = texto(b.motivo, 5, "Explica el motivo del movimiento.");
    const tipo = ["ENTRADA", "SALIDA", "AJUSTE"].includes(b.tipo) ? b.tipo : null; if (!tipo) throw new HttpError(400, "Elige el tipo de movimiento.");
    return sql.begin(async (tx) => {
      await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select ${b.producto}, ${b.almacen}, 0 where not exists (select 1 from inventario.existencias where cod_producto = ${b.producto} and cod_almacen = ${b.almacen})`;
      const [e] = await tx`select stock_fisico from inventario.existencias where cod_producto = ${b.producto} and cod_almacen = ${b.almacen}`;
      let cant = parseInt(b.cantidad, 10), saldo = null;
      if (tipo === "AJUSTE") { saldo = parseInt(b.saldo, 10); if (!(saldo >= 0)) throw new HttpError(400, "Indica el stock correcto (0 o más)."); cant = Math.abs(saldo - e.stock_fisico); if (!cant) throw new HttpError(400, "El stock indicado es igual al actual."); }
      else if (!(cant > 0)) throw new HttpError(400, "La cantidad debe ser mayor que cero.");
      const [m] = await tx.unsafe(`insert into inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, referencia, origen, cod_producto, cod_almacen, saldo_resultante)
        values (${movCod}, $1, $2, $3, $4, 'MANUAL', $5, $6, $7) returning cod_movimiento, saldo_resultante`, [tipo, cant, motivo, b.referencia || null, b.producto, b.almacen, saldo]);
      await auditar(tx, u, "inventario", `Registró movimiento manual (${tipo})`, "movimientos_inventario", m.cod_movimiento, { cantidad: cant });
      return { cod: m.cod_movimiento, saldo: m.saldo_resultante };
    });
  };
  R["POST /inventario/conteos"] = async (u, b) => {
    exigir(u, "m2");
    const contada = parseInt(b.contada, 10); if (!(contada >= 0)) throw new HttpError(400, "Indica la cantidad contada.");
    return sql.begin(async (tx) => {
      const cod = await siguiente(tx, "inventario.conteos_fisicos", "cod_conteo", "CNT");
      await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select ${b.producto}, ${b.almacen}, 0 where not exists (select 1 from inventario.existencias where cod_producto = ${b.producto} and cod_almacen = ${b.almacen})`;
      await tx`insert into inventario.conteos_fisicos (cod_conteo, cantidad_contada, stock_registrado, observacion, cod_producto, cod_almacen) values (${cod}, ${contada}, 0, ${b.observacion || null}, ${b.producto}, ${b.almacen})`;
      const [x] = await tx`select diferencia, stock_registrado from inventario.conteos_fisicos where cod_conteo = ${cod}`;
      await auditar(tx, u, "inventario", "Registró conteo físico", "conteos_fisicos", cod, { diferencia: x.diferencia });
      return { cod, diferencia: x.diferencia, registrado: x.stock_registrado };
    });
  };
  R["POST /inventario/conteos/:cod/confirmar"] = async (u, b, { cod }) => {
    exigir(u, "m2");
    return sql.begin(async (tx) => {
      const r = await tx`update inventario.conteos_fisicos set estado = 'CONFIRMADO' where cod_conteo = ${cod} and estado = 'REGISTRADO' returning diferencia`;
      if (!r.length) throw new HttpError(400, "El conteo ya fue confirmado o no existe.");
      await auditar(tx, u, "inventario", "Confirmó conteo y ajustó existencias", "conteos_fisicos", cod, { diferencia: r[0].diferencia });
      return { diferencia: r[0].diferencia };
    });
  };
  R["POST /inventario/transferencias"] = async (u, b) => {
    exigir(u, "m2");
    const cant = parseInt(b.cantidad, 10); if (!(cant > 0)) throw new HttpError(400, "La cantidad debe ser mayor que cero.");
    if (b.origen === b.destino) throw new HttpError(400, "El almacén de origen y el de destino deben ser distintos.");
    const motivo = texto(b.motivo, 5, "Explica el motivo de la transferencia.");
    return sql.begin(async (tx) => {
      await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select ${b.producto}, ${b.destino}, 0 where not exists (select 1 from inventario.existencias where cod_producto = ${b.producto} and cod_almacen = ${b.destino})`;
      const [e] = await tx`select stock_disponible from inventario.existencias where cod_producto = ${b.producto} and cod_almacen = ${b.origen}`;
      if (!e || e.stock_disponible < cant) throw new HttpError(409, `Stock disponible insuficiente en el origen: ${e ? e.stock_disponible : 0} unidades.`);
      const cod = await siguiente(tx, "inventario.transferencias", "cod_transferencia", "TRF");
      await tx`insert into inventario.transferencias (cod_transferencia, cantidad, referencia, motivo, estado, cod_producto, cod_almacen_origen, cod_almacen_destino, cod_sugerencia)
               values (${cod}, ${cant}, ${b.referencia || null}, ${motivo}, 'CONFIRMADA', ${b.producto}, ${b.origen}, ${b.destino}, ${b.sugerencia || null})`;
      await auditar(tx, u, "inventario", "Transfirió existencias entre almacenes", "transferencias", cod, { cantidad: cant });
      return { cod };
    });
  };
  R["POST /inventario/sugerencias/:cod/descartar"] = async (u, b, { cod }) => {
    exigir(u, "m2");
    const r = await sql`update inventario.sugerencias_transferencia set estado = 'DESCARTADA' where cod_sugerencia = ${cod} and estado = 'PENDIENTE' returning cod_sugerencia`;
    if (!r.length) throw new HttpError(400, "La sugerencia ya fue atendida.");
    await auditar(sql, u, "inventario", "Descartó sugerencia de transferencia de IA: " + (b.motivo || ""), "sugerencias_transferencia", cod);
    return { ok: true };
  };

  /* ================= COMPRAS: orden en borrador y su modificación (RF-049) ================= */
  R["POST /ordenes/:cod/editar"] = async (u, b, { cod }) => {
    exigir(u, "m3");
    const lineas = (b.lineas || []).filter((l) => +l.cant > 0);
    if (!lineas.length) throw new HttpError(400, "La orden necesita al menos una línea.");
    return sql.begin(async (tx) => {
      const [o] = await tx`select estado from compras.ordenes_compra where cod_orden = ${cod} for update`;
      if (!o || o.estado !== "BORRADOR") throw new HttpError(400, "Solo se modifica una orden en borrador.");
      await tx`delete from compras.asignaciones_reposicion where cod_orden = ${cod}`;
      await tx`delete from compras.lineas_compra where cod_orden = ${cod}`;
      await tx`update compras.ordenes_compra set entrega_prevista = ${b.entrega} where cod_orden = ${cod}`;
      await tx`insert into compras.lineas_compra ${tx(lineas.map((l, i) => ({ cod_orden: cod, num_linea: i + 1, cantidad: +l.cant, precio_unitario: +l.precio, cod_producto: l.prod, cod_oferta: l.oferta || null })))}`;
      await auditar(tx, u, "compras", "Modificó orden en borrador", "ordenes_compra", cod);
      return { cod };
    });
  };
  R["POST /ordenes/:cod/confirmar"] = async (u, b, { cod }) => {
    exigir(u, "m3");
    return sql.begin(async (tx) => {
      const [o] = await tx`select estado, importe_total from compras.ordenes_compra where cod_orden = ${cod} for update`;
      if (!o || o.estado !== "BORRADOR") throw new HttpError(400, "Solo se confirma una orden en borrador.");
      const [um] = await tx`select importe from compras.umbrales_aprobacion where fecha_vigencia <= current_date order by fecha_vigencia desc limit 1`;
      const estado = um && num(o.importe_total) >= num(um.importe) ? "PENDIENTE_APROBACION" : "LISTA_ENVIO";
      await tx`update compras.ordenes_compra set estado = ${estado} where cod_orden = ${cod}`;
      await auditar(tx, u, "compras", "Confirmó orden en borrador", "ordenes_compra", cod, { estado });
      return { estado: etq(estado) };
    });
  };

  /* ================= CAMPAÑAS (RF-106 a RF-111) ================= */
  async function guardarCampania(tx, cod, b, creando) {
    const nombre = texto(b.nombre, 3, "Escribe el nombre de la campaña."), objetivo = texto(b.objetivo, 5, "Describe el objetivo.");
    if (!b.inicio || !b.fin || b.fin < b.inicio) throw new HttpError(400, "La fecha de fin debe ser posterior al inicio.");
    const fila = { nombre, objetivo, contenido: b.contenido || null, fecha_inicio: b.inicio, fecha_fin: b.fin, cod_canal: b.canal, cod_promocion: b.promocion || null, codigo_cupon: b.cupon || null };
    if (creando) await tx`insert into crm.campanias ${tx({ cod_campania: cod, ...fila })}`;
    else await tx`update crm.campanias set ${tx(fila)} where cod_campania = ${cod}`;
    await tx`delete from crm.campania_producto where cod_campania = ${cod}`;
    for (const p of b.productos || []) await tx`insert into crm.campania_producto (cod_campania, cod_producto) values (${cod}, ${p})`;
  }
  R["POST /campanias"] = async (u, b) => {
    exigir(u, "m5");
    return sql.begin(async (tx) => {
      const cod = await siguiente(tx, "crm.campanias", "cod_campania", "CAM");
      await guardarCampania(tx, cod, b, true);
      await auditar(tx, u, "crm", "Creó campaña comercial", "campanias", cod);
      return { cod };
    });
  };
  R["POST /campanias/:cod"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    return sql.begin(async (tx) => {
      const [c0] = await tx`select estado from crm.campanias where cod_campania = ${cod} for update`;
      if (!c0 || !["BORRADOR", "PROGRAMADA"].includes(c0.estado)) throw new HttpError(400, "Solo se modifica una campaña en borrador o programada.");
      await guardarCampania(tx, cod, b, false);
      await auditar(tx, u, "crm", "Modificó campaña comercial", "campanias", cod);
      return { cod };
    });
  };
  // Selección de audiencia: solo entran los clientes con consentimiento vigente en el canal (RNF-055)
  R["POST /campanias/:cod/audiencia"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    const clientes = [...new Set(b.clientes || [])];
    return sql.begin(async (tx) => {
      const [c0] = await tx`select estado, cod_canal from crm.campanias where cod_campania = ${cod} for update`;
      if (!c0 || !["BORRADOR", "PROGRAMADA"].includes(c0.estado)) throw new HttpError(400, "La audiencia solo se cambia antes de ejecutar la campaña.");
      await tx`delete from crm.envios_campania where cod_campania = ${cod}`;
      const ok = [], excluidos = [];
      for (const cl of clientes) {
        const [x] = await tx`select c.estado, coalesce(p.acepta, false) acepta, c.nombre_razon_social from crm.clientes c
          left join crm.preferencias_contacto p on p.cod_cliente = c.cod_cliente and p.cod_canal = ${c0.cod_canal} where c.cod_cliente = ${cl}`;
        if (!x) continue;
        if (x.estado === "BLOQUEADO") excluidos.push({ cliente: x.nombre_razon_social, motivo: "Cliente bloqueado" });
        else if (!x.acepta) excluidos.push({ cliente: x.nombre_razon_social, motivo: "Sin consentimiento en el canal" });
        else { await tx`insert into crm.envios_campania (cod_campania, cod_cliente) values (${cod}, ${cl})`; ok.push(cl); }
      }
      await auditar(tx, u, "crm", "Seleccionó audiencia de campaña", "campanias", cod, { incluidos: ok.length, excluidos: excluidos.length });
      return { incluidos: ok.length, excluidos };
    });
  };
  R["POST /campanias/:cod/programar"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    return sql.begin(async (tx) => {
      const [n] = await tx`select count(*)::int n from crm.envios_campania where cod_campania = ${cod}`;
      if (!n.n) throw new HttpError(400, "Selecciona la audiencia antes de programar la campaña.");
      const r = await tx`update crm.campanias set estado = 'PROGRAMADA' where cod_campania = ${cod} and estado = 'BORRADOR' returning cod_campania`;
      if (!r.length) throw new HttpError(400, "Solo se programa una campaña en borrador.");
      await auditar(tx, u, "crm", "Programó campaña", "campanias", cod);
      return { ok: true };
    });
  };
  // Ejecución: en el prototipo el envío es simulado (no hay proveedor de correo/WhatsApp); se registra cada envío
  R["POST /campanias/:cod/ejecutar"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    return sql.begin(async (tx) => {
      const r = await tx`update crm.campanias set estado = 'EN_EJECUCION' where cod_campania = ${cod} and estado = 'PROGRAMADA' returning cod_campania`;
      if (!r.length) throw new HttpError(400, "Solo se ejecuta una campaña programada.");
      const env = await tx`update crm.envios_campania set estado_envio = 'ENVIADO', fecha_hora = now(), respuesta_canal = 'Entregado (envío simulado en el prototipo)'
                           where cod_campania = ${cod} and estado_envio = 'PENDIENTE' returning cod_cliente`;
      await tx`update crm.campanias set estado = 'FINALIZADA' where cod_campania = ${cod}`;
      await auditar(tx, u, "crm", "Ejecutó campaña", "campanias", cod, { enviados: env.length });
      return { enviados: env.length };
    });
  };
  R["POST /campanias/:cod/cancelar"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    const motivo = texto(b.motivo, 3, "Indica el motivo de la cancelación.");
    return sql.begin(async (tx) => {
      const r = await tx`update crm.campanias set estado = 'CANCELADA', fecha_cancelacion = now(), motivo_cancelacion = ${motivo} where cod_campania = ${cod} and estado in ('BORRADOR', 'PROGRAMADA') returning cod_campania`;
      if (!r.length) throw new HttpError(400, "Solo se cancela una campaña en borrador o programada.");
      await auditar(tx, u, "crm", "Canceló campaña: " + motivo, "campanias", cod);
      return { ok: true };
    });
  };

  /* ================= TICKETS (RF-100 a RF-105) ================= */
  R["POST /tickets/:cod/asignar"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    return sql.begin(async (tx) => {
      const [n] = await tx`select coalesce(max(num_asignacion), 0) + 1 n from crm.asignaciones_ticket where cod_ticket = ${cod}`;
      await tx`insert into crm.asignaciones_ticket (cod_ticket, num_asignacion, cod_usuario) values (${cod}, ${n.n}, ${b.usuario})`;
      await auditar(tx, u, "crm", n.n > 1 ? "Reasignó ticket" : "Asignó ticket", "tickets", cod, { usuario: b.usuario });
      return { ok: true };
    });
  };
  R["POST /tickets/:cod/seguimiento"] = async (u, b, { cod }) => {
    exigir(u, "m5");
    const comentario = texto(b.comentario, 5, "Escribe el comentario o la respuesta.");
    const estado = ["ABIERTO", "EN_ATENCION", "EN_ESPERA", "RESUELTO", "CERRADO"].includes(b.estado) ? b.estado : "EN_ATENCION";
    return sql.begin(async (tx) => {
      const [t] = await tx`select estado from crm.tickets where cod_ticket = ${cod} for update`;
      if (!t) throw new HttpError(404, "El ticket no existe.");
      if (t.estado === "CERRADO" && estado !== "ABIERTO") throw new HttpError(400, "El ticket está cerrado: reábrelo primero.");
      const [n] = await tx`select coalesce(max(num_seguimiento), 0) + 1 n from crm.seguimientos_ticket where cod_ticket = ${cod}`;
      const accion = estado === "ABIERTO" && ["RESUELTO", "CERRADO"].includes(t.estado) ? "REAPERTURA" : estado === "RESUELTO" ? "RESOLUCION" : estado === "CERRADO" ? "CIERRE" : "RESPUESTA";
      await tx`insert into crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario) values (${cod}, ${n.n}, now(), ${comentario}, ${accion}, ${estado}, ${u.sub})`;
      if (estado === "RESUELTO") {
        const [m] = await tx`select coalesce(max(num_resolucion), 0) + 1 n from crm.resoluciones_ticket where cod_ticket = ${cod}`;
        await tx`insert into crm.resoluciones_ticket (cod_ticket, num_resolucion, descripcion_solucion, operaciones_relacionadas, cod_usuario) values (${cod}, ${m.n}, ${comentario}, ${b.operaciones || null}, ${u.sub})`;
      }
      await auditar(tx, u, "crm", { REAPERTURA: "Reabrió ticket", RESOLUCION: "Resolvió ticket", CIERRE: "Cerró ticket", RESPUESTA: "Registró seguimiento de ticket" }[accion], "tickets", cod);
      return { ok: true };
    });
  };

  /* ================= SEGURIDAD (RF-117, RF-120, RF-121, RF-123) ================= */
  const POLITICA = /^(?=.*[A-Za-z])(?=.*\d).{8,64}$/;
  R["POST /clave"] = async (u, b) => {
    if (!POLITICA.test(String(b.nueva || ""))) throw new HttpError(400, "La nueva contraseña debe tener entre 8 y 64 caracteres, con letras y números (RNF-037).");
    if (b.nueva === b.actual) throw new HttpError(400, "La nueva contraseña debe ser distinta de la actual.");
    const [c0] = await sql`select hash_clave from seguridad.credenciales where cod_usuario = ${u.sub}`;
    if (!c0 || !(await bcrypt.compare(String(b.actual || ""), c0.hash_clave))) throw new HttpError(400, "La contraseña actual no es correcta.");
    await sql`update seguridad.credenciales set hash_clave = ${await bcrypt.hash(b.nueva, 10)}, actualizado = now() where cod_usuario = ${u.sub}`;
    await auditar(sql, u, "seguridad", "Cambió su contraseña", "credenciales", u.sub);
    return { ok: true };
  };
  // Restablecimiento por el administrador: genera una contraseña temporal que se muestra una sola vez
  R["POST /usuarios/:cod/restablecer"] = async (u, b, { cod }) => {
    exigir(u, "admin");
    const abc = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
    const temp = "Nt" + Array.from(crypto.getRandomValues(new Uint32Array(8)), (x) => abc[x % abc.length]).join("") + "9";
    const r = await sql`update seguridad.credenciales set hash_clave = ${await bcrypt.hash(temp, 10)}, intentos_fallidos = 0, bloqueado_hasta = null, actualizado = now() where cod_usuario = ${cod} returning cod_usuario`;
    if (!r.length) throw new HttpError(404, "El usuario no tiene credenciales.");
    await auditar(sql, u, "seguridad", "Restableció contraseña de usuario", "credenciales", cod);
    return { temporal: temp };
  };
  R["POST /permisos"] = async (u, b) => {
    exigir(u, "admin");
    const mods = (b.modulos || []).filter((m) => ["m1", "m2", "m3", "m4", "m5", "admin", "priv", "ia"].includes(m));
    return sql.begin(async (tx) => {
      const [r] = await tx`select cod_rol, nombre from seguridad.roles where cod_rol = ${b.rol}`;
      if (!r) throw new HttpError(404, "El rol no existe.");
      if (r.cod_rol === "ROL-ADM" && !mods.includes("admin")) throw new HttpError(400, "El rol Administrador debe conservar el acceso a Administración.");
      await tx`delete from seguridad.rol_permisos where cod_rol = ${r.cod_rol} and cod_permiso in (select cod_permiso from seguridad.permisos where accion = 'Acceder al módulo')`;
      if (mods.length) await tx`insert into seguridad.rol_permisos (cod_rol, cod_permiso) select ${r.cod_rol}, cod_permiso from seguridad.permisos where accion = 'Acceder al módulo' and modulo in ${tx(mods)}`;
      await auditar(tx, u, "seguridad", "Actualizó permisos del rol " + r.nombre, "rol_permisos", r.cod_rol, { modulos: mods });
      return { ok: true };
    });
  };
  R["GET /auditoria"] = async (u, q) => {
    algun(u, "admin", "priv");
    const rows = await sql`select a.cod_auditoria, a.fecha_hora, a.modulo, a.accion, a.entidad, a.id_registro, a.detalle, coalesce(us.nombres || ' ' || us.apellidos, 'Sistema / anónimo') usuario
      from seguridad.auditoria a left join seguridad.usuarios us using (cod_usuario)
      where (${q.usuario || null}::text is null or a.cod_usuario = ${q.usuario || null})
        and (${q.modulo || null}::text is null or a.modulo = ${q.modulo || null})
        and (${q.texto || null}::text is null or a.accion ilike ${"%" + (q.texto || "") + "%"} or a.id_registro ilike ${"%" + (q.texto || "") + "%"})
        and (${q.desde || null}::date is null or a.fecha_hora >= ${q.desde || null}::date)
        and (${q.hasta || null}::date is null or a.fecha_hora < ${q.hasta || null}::date + 1)
      order by a.cod_auditoria desc limit 300`;
    return rows.map((a) => ({ cod: a.cod_auditoria, fecha: fechaHora(a.fecha_hora), modulo: a.modulo, accion: a.accion, entidad: a.entidad, id: a.id_registro, usuario: a.usuario, detalle: a.detalle }));
  };

  /* ================= INTEGRACIÓN: tienda virtual (RF-010) y extracto bancario (RF-083) ================= */
  R["POST /importaciones/tienda"] = async (u, b) => { exigir(u, "m1"); return importarTienda(b.pedidos, u); };
  async function importarTienda(pedidos, u) {
    if (!Array.isArray(pedidos) || !pedidos.length) throw new HttpError(400, "Envía una lista de pedidos.");
    if (pedidos.length > 100) throw new HttpError(400, "Máximo 100 pedidos por envío.");
    const res = { creados: [], duplicados: [], errores: [] };
    for (const p of pedidos) {
      const idx = String(p.id_externo || "").trim();
      try {
        if (!idx) throw new Error("Falta id_externo.");
        await sql.begin(async (tx) => {
          const [dup] = await tx`select cod_pedido from ventas.pedidos where canal_origen = 'TIENDA_WEB' and id_externo = ${idx}`;
          if (dup) { res.duplicados.push({ id: idx, pedido: dup.cod_pedido }); return; } // RNF-015: mismo pedido, un solo efecto
          const c0 = p.cliente || {};
          let [cli] = await tx`select cod_cliente from crm.clientes where tipo_documento = ${c0.tipo_documento || "DNI"} and numero_documento = ${String(c0.numero_documento || "")}`;
          if (!cli) {
            const codc = await siguiente(tx, "crm.clientes", "cod_cliente", "CLI", 3);
            await tx`insert into crm.clientes (cod_cliente, tipo_cliente, tipo_documento, numero_documento, nombre_razon_social, correo, telefono)
                     values (${codc}, ${c0.tipo_documento === "RUC" ? "EMPRESA" : "PERSONA_NATURAL"}, ${c0.tipo_documento || "DNI"}, ${String(c0.numero_documento || "")}, ${c0.nombre}, ${c0.correo || null}, ${c0.telefono || null})`;
            cli = { cod_cliente: codc };
          }
          const skus = (p.lineas || []).map((l) => String(l.sku).toUpperCase());
          const prods = skus.length ? await tx`select cod_producto, sku from inventario.productos where upper(sku) in ${tx(skus)}` : [];
          const lineas = (p.lineas || []).map((l) => { const x = prods.find((y) => y.sku.toUpperCase() === String(l.sku).toUpperCase()); if (!x) throw new Error(`SKU ${l.sku} no existe en el catálogo.`); return { cod: x.cod_producto, cant: +l.cantidad }; });
          const k = await calcularPedido(tx, { lineas, cupon: p.cupon, modalidad: p.modalidad, direccion: p.direccion, cod_cliente: cli.cod_cliente });
          const cod = await siguiente(tx, "ventas.pedidos", "cod_pedido", "PED");
          await tx`insert into ventas.pedidos (cod_pedido, estado_pedido, modalidad_entrega, canal_origen, id_externo, subtotal, descuento_total, total, cod_cliente, num_direccion, cod_almacen)
                   values (${cod}, 'PENDIENTE_PAGO', ${k.modalidad}, 'TIENDA_WEB', ${idx}, ${k.sub}, ${r2(k.descCupon + k.descPromo)}, ${k.total}, ${cli.cod_cliente}, ${k.numDir}, 'ALM-TRU')`;
          await guardarLineas(tx, cod, k);
          await auditar(tx, u, "ventas", "Importó pedido de la tienda virtual", "pedidos", cod, { id_externo: idx });
          res.creados.push({ id: idx, pedido: cod, total: k.total });
        });
      } catch (e) { res.errores.push({ id: idx || "?", error: e.message }); }
    }
    return res;
  }
  c.importarTienda = importarTienda;

  R["POST /importaciones/banco"] = async (u, b) => {
    exigir(u, "m4");
    const filas = Array.isArray(b.filas) ? b.filas : [];
    if (!filas.length) throw new HttpError(400, "El archivo no tiene movimientos.");
    if (filas.length > 500) throw new HttpError(400, "Máximo 500 movimientos por archivo (RNF-050).");
    const errores = [], validas = [];
    filas.forEach((f, i) => {
      const fechaOk = /^\d{4}-\d{2}-\d{2}$/.test(String(f.fecha || "")), imp = Number(String(f.importe).replace(",", "."));
      if (!fechaOk) errores.push(`Fila ${i + 2}: fecha no válida (usa AAAA-MM-DD).`);
      else if (!Number.isFinite(imp) || imp === 0) errores.push(`Fila ${i + 2}: importe no válido.`);
      else if (String(f.concepto || "").trim().length < 3) errores.push(`Fila ${i + 2}: falta el concepto.`);
      else validas.push({ fecha: f.fecha, concepto: String(f.concepto).trim().slice(0, 150), importe: imp, ref: String(f.referencia || "").trim().slice(0, 100) || null });
    });
    if (errores.length) throw new HttpError(400, "El archivo tiene errores y no se importó: " + errores.slice(0, 5).join(" ") + (errores.length > 5 ? ` (+${errores.length - 5} más)` : ""));
    return sql.begin(async (tx) => {
      const fechas = validas.map((v) => v.fecha).sort();
      const imp = await siguiente(tx, "finanzas.importaciones_bancarias", "cod_importacion", "IMP");
      await tx`insert into finanzas.importaciones_bancarias (cod_importacion, fecha_desde, fecha_hasta, resultado_validacion, cod_cuenta_bancaria)
               values (${imp}, ${fechas[0]}, ${fechas[fechas.length - 1]}, ${"Válida: " + validas.length + " movimientos" + (b.archivo ? " · " + String(b.archivo).slice(0, 60) : "")}, ${b.cuenta})`;
      let creados = 0, duplicados = 0;
      for (const v of validas) {
        const [d] = await tx`select 1 from finanzas.movimientos_bancarios m join finanzas.importaciones_bancarias i using (cod_importacion)
          where i.cod_cuenta_bancaria = ${b.cuenta} and m.fecha::date = ${v.fecha}::date and m.importe = ${Math.abs(v.importe)} and coalesce(m.referencia, '') = ${v.ref || ""} and m.concepto = ${v.concepto}`;
        if (d) { duplicados++; continue; }
        const cod = await siguiente(tx, "finanzas.movimientos_bancarios", "cod_movimiento_bancario", "MBK");
        await tx`insert into finanzas.movimientos_bancarios (cod_movimiento_bancario, fecha, concepto, importe, sentido, referencia, cod_importacion)
                 values (${cod}, ${v.fecha}, ${v.concepto}, ${Math.abs(v.importe)}, ${v.importe > 0 ? "INGRESO" : "EGRESO"}, ${v.ref}, ${imp})`;
        creados++;
      }
      await auditar(tx, u, "finanzas", "Importó movimientos bancarios", "importaciones_bancarias", imp, { creados, duplicados });
      return { cod: imp, creados, duplicados };
    });
  };

  /* ================= DIFERENCIAS DE CONCILIACIÓN (RF-086, RF-087) ================= */
  R["POST /diferencias"] = async (u, b) => {
    exigir(u, "m4");
    return sql.begin(async (tx) => {
      const [m] = await tx`select importe from finanzas.movimientos_bancarios where cod_movimiento_bancario = ${b.mov}`;
      if (!m) throw new HttpError(404, "El movimiento no existe.");
      const cod = await siguiente(tx, "finanzas.diferencias_conciliacion", "cod_diferencia", "DIF");
      await tx`insert into finanzas.diferencias_conciliacion (cod_diferencia, tipo, saldo_diferencia, cod_movimiento_bancario) values (${cod}, ${b.tipo || "SOLO_BANCO"}, ${m.importe}, ${b.mov})`;
      await auditar(tx, u, "finanzas", "Registró diferencia de conciliación", "diferencias_conciliacion", cod, { mov: b.mov, nota: b.motivo || null });
      return { cod };
    });
  };
  R["POST /diferencias/:cod/resolver"] = async (u, b, { cod }) => {
    exigir(u, "m4");
    const motivo = texto(b.motivo, 5, "Explica cómo se resolvió la diferencia.");
    return sql.begin(async (tx) => {
      const [d] = await tx`select d.*, m.importe, m.sentido, m.fecha, m.concepto, i.cod_cuenta_bancaria from finanzas.diferencias_conciliacion d
        left join finanzas.movimientos_bancarios m using (cod_movimiento_bancario) left join finanzas.importaciones_bancarias i using (cod_importacion)
        where d.cod_diferencia = ${cod} for update of d`;
      if (!d || d.estado !== "ABIERTA") throw new HttpError(400, "La diferencia ya fue resuelta.");
      let op = null;
      if (b.forma === "REGISTRAR_OPERACION" && d.cod_movimiento_bancario) {
        op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
        await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
                 values (${op}, ${d.fecha}, ${d.importe}, ${d.sentido}, 'DEBITO', ${d.concepto}, 'OTRO', ${d.cod_cuenta_bancaria})`;
        await tx`insert into finanzas.otros_movimientos_financieros (cod_operacion, categoria, concepto, observacion) values (${op}, ${b.categoria || "Gastos bancarios"}, ${d.concepto}, ${motivo})`;
        await tx`update finanzas.diferencias_conciliacion set estado = 'RESUELTA', forma_resolucion = 'REGISTRAR_OPERACION', motivo_resolucion = ${motivo}, fecha_resolucion = now(), cod_operacion = ${op} where cod_diferencia = ${cod}`;
        const con = await siguiente(tx, "finanzas.conciliaciones", "cod_conciliacion", "CON");
        await tx`insert into finanzas.conciliaciones (cod_conciliacion, importe_conciliado, estado, cod_movimiento_bancario, cod_operacion) values (${con}, ${d.importe}, 'VIGENTE', ${d.cod_movimiento_bancario}, ${op})`;
      } else {
        await tx`update finanzas.diferencias_conciliacion set estado = 'RESUELTA', forma_resolucion = 'AJUSTE_SIN_OPERACION', motivo_resolucion = ${motivo}, fecha_resolucion = now() where cod_diferencia = ${cod}`;
      }
      if (d.cod_movimiento_bancario) await tx`update finanzas.movimientos_bancarios set estado_conciliacion = estado_conciliacion where cod_movimiento_bancario = ${d.cod_movimiento_bancario}`;
      await auditar(tx, u, "finanzas", "Resolvió diferencia de conciliación: " + motivo, "diferencias_conciliacion", cod, { operacion: op });
      return { op };
    });
  };

  /* ================= REPORTES (RF-090) ================= */
  R["GET /reportes"] = async (u, q) => {
    const desde = q.desde || "2000-01-01", hasta = q.hasta || "2999-12-31";
    const T = {
      "ingresos-egresos": { mod: "m4", titulo: "Ingresos y egresos", cols: ["Fecha", "Operación", "Tipo", "Sentido", "Método", "Referencia", "Importe"],
        q: () => sql`select to_char(fecha, 'DD/MM/YYYY') f, cod_operacion, tipo_operacion, sentido, metodo, coalesce(referencia, ''), case when sentido = 'EGRESO' then -importe else importe end
                    from finanzas.operaciones_financieras where fecha::date between ${desde} and ${hasta} order by fecha`, total: 6 },
      "ventas-producto": { mod: "m1", titulo: "Ventas por producto", cols: ["Código", "Producto", "Pedidos", "Unidades", "Importe bruto"],
        q: () => sql`select d.cod_producto, pr.nombre, count(distinct d.cod_pedido), sum(d.cantidad_solicitada), sum(d.cantidad_solicitada * d.precio_unitario)
                    from ventas.detalle_pedido d join ventas.pedidos p using (cod_pedido) join inventario.productos pr using (cod_producto)
                    where p.estado_pedido not in ('BORRADOR', 'CANCELADO') and p.fecha_creacion::date between ${desde} and ${hasta} group by 1, 2 order by 5 desc`, total: 4 },
      "cobros": { mod: "m4", titulo: "Cobros de pedidos", cols: ["Fecha", "Operación", "Pedido", "Cliente", "Método", "Importe"],
        q: () => sql`select to_char(o.fecha, 'DD/MM/YYYY'), o.cod_operacion, t.cod_pedido, c.nombre_razon_social, o.metodo, o.importe
                    from finanzas.transacciones_pago t join finanzas.operaciones_financieras o using (cod_operacion) join ventas.pedidos p using (cod_pedido) join crm.clientes c using (cod_cliente)
                    where t.estado = 'PAGADO' and o.fecha::date between ${desde} and ${hasta} order by o.fecha`, total: 5 },
      "cuentas-pagar": { mod: "m4", titulo: "Cuentas por pagar", cols: ["Cuenta", "Proveedor", "Factura", "Vencimiento", "Estado", "Importe", "Saldo"],
        q: () => sql`select c.cod_cuenta_pagar, pr.razon_social, f.numero, to_char(c.vencimiento, 'DD/MM/YYYY'), c.estado, c.importe, c.saldo_pendiente
                    from finanzas.cuentas_por_pagar c join finanzas.facturas_proveedor f using (cod_factura_proveedor) join compras.proveedores pr on pr.ruc = f.ruc order by c.vencimiento`, total: 6 },
      "inventario": { mod: "m2", titulo: "Inventario valorizado", cols: ["Código", "Producto", "Almacén", "Físico", "Disponible", "Precio", "Valor"],
        q: () => sql`select e.cod_producto, p.nombre, a.nombre, e.stock_fisico, e.stock_disponible, p.precio_venta, e.stock_fisico * p.precio_venta
                    from inventario.existencias e join inventario.productos p using (cod_producto) join inventario.almacenes a using (cod_almacen) order by 1, 3`, total: 6 }
    };
    const t = T[q.tipo]; if (!t) throw new HttpError(400, "Reporte no válido.");
    exigir(u, t.mod);
    const filas = (await t.q().values()).map((r) => r.map((v) => (typeof v === "string" && /^-?\d+(\.\d+)?$/.test(v) ? Number(v) : v)));
    const total = filas.reduce((s, r) => s + Number(r[t.total] || 0), 0);
    await auditar(sql, u, t.mod, "Generó reporte: " + t.titulo, "reportes", q.tipo, { desde, hasta, filas: filas.length });
    return { titulo: t.titulo, columnas: t.cols, filas, total: r2(total), totalCol: t.total, desde, hasta, generado: fechaHora(new Date()) };
  };
}

// Datos adicionales para /datos según el rol
export async function cargarExtra(u, c) {
  const { sql, etq, fecha, fechaHora, num } = c;
  const puede = (m) => u.modulos.includes(m), out = {};
  const tareas = [];
  if (puede("m1") || puede("m5") || puede("m2") || puede("m4")) tareas.push((async () => {
    out.devoluciones = (await sql`select d.*, p.cod_cliente, c.nombre_razon_social cliente,
        (select json_agg(json_build_object('linea', x.num_linea, 'lineaPedido', x.num_linea_pedido, 'prod', dp.cod_producto, 'solicitada', x.cantidad_solicitada, 'recibida', x.cantidad_recibida, 'precio', dp.precio_unitario) order by x.num_linea)
         from ventas.detalle_devolucion x join ventas.detalle_pedido dp on dp.cod_pedido = x.cod_pedido and dp.num_linea = x.num_linea_pedido where x.cod_devolucion = d.cod_devolucion) lineas,
        (select r.cod_reembolso from finanzas.reembolsos r where r.cod_devolucion = d.cod_devolucion) reembolso
      from ventas.solicitudes_devolucion d join ventas.pedidos p using (cod_pedido) join crm.clientes c using (cod_cliente) order by d.fecha desc`)
      .map((d) => ({ cod: d.cod_devolucion, pedido: d.cod_pedido, cliente: d.cliente, fecha: fecha(d.fecha), motivo: d.motivo, descripcion: d.descripcion,
        estado: { SOLICITADA: "Solicitada", PARCIALMENTE_RECIBIDA: "Parcialmente recibida", PROCESADA: "Procesada" }[d.estado], estadoCod: d.estado,
        reembolso: d.reembolso, lineas: (d.lineas || []).map((l) => ({ ...l, precio: num(l.precio) })) }));
  })());
  if (puede("m4") || puede("m1")) tareas.push((async () => {
    out.reembolsos = (await sql`select r.*, c.nombre_razon_social cliente,
        (select json_agg(json_build_object('op', o.cod_operacion, 'fecha', o.fecha, 'importe', o.importe, 'metodo', o.metodo, 'ref', o.referencia) order by o.fecha)
         from finanzas.abonos_reembolso a join finanzas.operaciones_financieras o using (cod_operacion) where a.cod_reembolso = r.cod_reembolso) abonos
      from finanzas.reembolsos r join ventas.pedidos p using (cod_pedido) join crm.clientes c using (cod_cliente) order by r.cod_reembolso desc`)
      .map((r) => ({ cod: r.cod_reembolso, pedido: r.cod_pedido, devolucion: r.cod_devolucion, cliente: r.cliente, origen: { CANCELACION: "Cancelación", DEVOLUCION: "Devolución", OTRO: "Otro" }[r.origen],
        importe: num(r.importe_original), reembolsado: num(r.importe_reembolsado), saldo: num(r.saldo_pendiente),
        estado: { PENDIENTE: "Pendiente", PARCIALMENTE_REEMBOLSADO: "Parcialmente reembolsado", REEMBOLSADO: "Reembolsado" }[r.estado], estadoCod: r.estado,
        abonos: (r.abonos || []).map((a) => ({ ...a, fecha: fechaHora(a.fecha), importe: num(a.importe) })) }));
    // Candidatos a reembolso: pedidos pagados y cancelados, y devoluciones recibidas sin reembolso
    out.candidatosReembolso = (await sql`select p.cod_pedido, p.total, c.nombre_razon_social cliente, 'CANCELACION' origen, null::varchar cod_devolucion
        from ventas.pedidos p join crm.clientes c using (cod_cliente)
        where p.estado_pedido = 'CANCELADO' and exists (select 1 from finanzas.transacciones_pago t where t.cod_pedido = p.cod_pedido and t.estado = 'PAGADO')
          and not exists (select 1 from finanzas.reembolsos r where r.cod_pedido = p.cod_pedido and r.origen = 'CANCELACION')
      union all
      select d.cod_pedido, round(sum(x.cantidad_recibida * dp.precio_unitario) * (p.total / nullif(p.subtotal, 0)), 2), c.nombre_razon_social, 'DEVOLUCION', d.cod_devolucion
        from ventas.solicitudes_devolucion d join ventas.detalle_devolucion x using (cod_devolucion) join ventas.detalle_pedido dp on dp.cod_pedido = x.cod_pedido and dp.num_linea = x.num_linea_pedido
        join ventas.pedidos p on p.cod_pedido = d.cod_pedido join crm.clientes c on c.cod_cliente = p.cod_cliente
        where d.estado in ('PARCIALMENTE_RECIBIDA', 'PROCESADA') and not exists (select 1 from finanzas.reembolsos r where r.cod_devolucion = d.cod_devolucion)
        group by d.cod_pedido, d.cod_devolucion, c.nombre_razon_social, p.total, p.subtotal`)
      .map((x) => ({ pedido: x.cod_pedido, cliente: x.cliente, origen: x.origen, devolucion: x.cod_devolucion, importe: num(x.total) })).filter((x) => x.importe > 0);
  })());
  if (puede("m2")) tareas.push((async () => {
    out.transferencias = (await sql`select t.*, p.nombre producto, ao.nombre origen, ad.nombre destino from inventario.transferencias t
        join inventario.productos p using (cod_producto) join inventario.almacenes ao on ao.cod_almacen = t.cod_almacen_origen join inventario.almacenes ad on ad.cod_almacen = t.cod_almacen_destino order by t.fecha desc`)
      .map((t) => ({ cod: t.cod_transferencia, fecha: fecha(t.fecha), producto: t.producto, origen: t.origen, destino: t.destino, cantidad: t.cantidad, motivo: t.motivo, estado: etq(t.estado), sugerencia: t.cod_sugerencia }));
    out.conteos = (await sql`select c.*, p.nombre producto, a.nombre almacen from inventario.conteos_fisicos c join inventario.productos p using (cod_producto) join inventario.almacenes a using (cod_almacen) order by c.fecha desc`)
      .map((c0) => ({ cod: c0.cod_conteo, fecha: fecha(c0.fecha), producto: c0.producto, almacen: c0.almacen, contada: c0.cantidad_contada, registrado: c0.stock_registrado, diferencia: c0.diferencia,
        observacion: c0.observacion, estado: c0.estado === "CONFIRMADO" ? "Confirmado" : "Registrado", estadoCod: c0.estado }));
    out.sugerencias = (await sql`select s.*, p.nombre producto, ao.nombre origen, ad.nombre destino from inventario.sugerencias_transferencia s
        join inventario.productos p using (cod_producto) join inventario.almacenes ao on ao.cod_almacen = s.cod_almacen_origen join inventario.almacenes ad on ad.cod_almacen = s.cod_almacen_destino order by s.cod_sugerencia desc`)
      .map((s) => ({ cod: s.cod_sugerencia, prod: s.cod_producto, producto: s.producto, origen: s.origen, destino: s.destino, codOrigen: s.cod_almacen_origen, codDestino: s.cod_almacen_destino,
        cantidad: s.cantidad_sugerida, motivo: s.motivo, estado: { PENDIENTE: "Pendiente", ACEPTADA: "Aceptada", MODIFICADA: "Modificada", DESCARTADA: "Descartada" }[s.estado], estadoCod: s.estado }));
  })());
  if (puede("m5")) tareas.push((async () => {
    out.campanias = (await sql`select k.*, cc.nombre canal, pr.nombre promocion,
        (select json_agg(cod_producto) from crm.campania_producto cp where cp.cod_campania = k.cod_campania) productos,
        (select json_agg(json_build_object('cliente', e.cod_cliente, 'nombre', cl.nombre_razon_social, 'estado', e.estado_envio, 'fecha', e.fecha_hora)) from crm.envios_campania e join crm.clientes cl using (cod_cliente) where e.cod_campania = k.cod_campania) envios,
        (select count(*)::int from ventas.pedidos p where p.cod_campania = k.cod_campania) pedidos,
        (select coalesce(sum(total), 0) from ventas.pedidos p where p.cod_campania = k.cod_campania and p.estado_pago = 'PAGADO') ventas
      from crm.campanias k join crm.canales_comunicacion cc using (cod_canal) left join ventas.promociones pr using (cod_promocion) order by k.fecha_inicio desc`)
      .map((k) => ({ cod: k.cod_campania, nombre: k.nombre, objetivo: k.objetivo, contenido: k.contenido, canal: k.canal, codCanal: k.cod_canal, promocion: k.promocion, codPromocion: k.cod_promocion,
        cupon: k.codigo_cupon, inicio: fecha(k.fecha_inicio), fin: fecha(k.fecha_fin), inicioISO: String(new Date(k.fecha_inicio).toISOString()).slice(0, 10), finISO: String(new Date(k.fecha_fin).toISOString()).slice(0, 10),
        estado: { BORRADOR: "Borrador", PROGRAMADA: "Programada", EN_EJECUCION: "En ejecución", FINALIZADA: "Finalizada", CANCELADA: "Cancelada" }[k.estado], estadoCod: k.estado,
        motivoCancelacion: k.motivo_cancelacion, productos: k.productos || [], envios: (k.envios || []).map((e) => ({ ...e, fecha: e.fecha ? fechaHora(e.fecha) : "" })), pedidos: k.pedidos, ventas: num(k.ventas) }));
    out.asignables = (await sql`select u.cod_usuario id, u.nombres || ' ' || u.apellidos nombre from seguridad.usuarios u where u.estado = 'ACTIVO'
        and exists (select 1 from seguridad.usuario_roles ur join seguridad.rol_permisos rp using (cod_rol) where ur.cod_usuario = u.cod_usuario and rp.cod_permiso = 'PER-M5') order by 2`);
  })());
  if (puede("m1")) tareas.push((async () => {
    out.promociones = (await sql`select pr.*, (select json_agg(cod_producto) from ventas.promocion_producto x where x.cod_promocion = pr.cod_promocion) productos,
        (select json_agg(cod_categoria) from ventas.promocion_categoria x where x.cod_promocion = pr.cod_promocion) categorias
      from ventas.promociones pr where pr.estado = 'ACTIVA' and now() between pr.fecha_hora_inicio and pr.fecha_hora_fin order by pr.prioridad`)
      .map((p) => ({ cod: p.cod_promocion, nombre: p.nombre, tipo: p.tipo_beneficio, valor: num(p.valor_beneficio), minimo: p.monto_minimo == null ? null : num(p.monto_minimo),
        cantMin: p.cantidad_minima, acumulable: p.acumulable, productos: p.productos || [], categorias: p.categorias || [] }));
  })());
  if (puede("m4")) tareas.push((async () => {
    out.diferencias = (await sql`select d.*, m.concepto, m.fecha, m.sentido from finanzas.diferencias_conciliacion d left join finanzas.movimientos_bancarios m using (cod_movimiento_bancario) order by d.cod_diferencia desc`)
      .map((d) => ({ cod: d.cod_diferencia, tipo: { SOLO_BANCO: "Solo en el banco", SOLO_ERP: "Solo en el ERP", DIFERENCIA_IMPORTE: "Diferencia de importe", DIFERENCIA_CUENTA: "Diferencia de cuenta" }[d.tipo],
        importe: num(d.saldo_diferencia), mov: d.cod_movimiento_bancario, concepto: d.concepto, fecha: d.fecha ? fecha(d.fecha) : "", estado: d.estado === "ABIERTA" ? "Abierta" : "Resuelta", estadoCod: d.estado,
        forma: d.forma_resolucion, motivo: d.motivo_resolucion, resuelta: d.fecha_resolucion ? fechaHora(d.fecha_resolucion) : "", op: d.cod_operacion }));
    out.importaciones = (await sql`select i.*, c.nombre_identificador cuenta, (select count(*)::int from finanzas.movimientos_bancarios m where m.cod_importacion = i.cod_importacion) n
      from finanzas.importaciones_bancarias i join finanzas.cuentas_bancarias c using (cod_cuenta_bancaria) order by i.fecha_carga desc`)
      .map((i) => ({ cod: i.cod_importacion, cuenta: i.cuenta, desde: fecha(i.fecha_desde), hasta: fecha(i.fecha_hasta), carga: fechaHora(i.fecha_carga), resultado: i.resultado_validacion, movimientos: i.n }));
  })());
  if (puede("admin")) tareas.push((async () => {
    out.matrizPermisos = (await sql`select r.cod_rol, r.nombre, coalesce((select json_agg(p.modulo) from seguridad.rol_permisos rp join seguridad.permisos p using (cod_permiso)
        where rp.cod_rol = r.cod_rol and p.accion = 'Acceder al módulo'), '[]') modulos from seguridad.roles r where r.estado = 'ACTIVO' order by r.nombre`);
  })());
  await Promise.all(tareas);
  return out;
}
