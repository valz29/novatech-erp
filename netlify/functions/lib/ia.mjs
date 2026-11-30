// ERP Novatech · Funciones de IA "modelo base" (explicables y sin dependencias externas).
// Cada recomendación es una sugerencia: una persona la revisa antes de actuar (RNF-063).
// Los resultados ejecutados se registran en ia.resultados con modelo, versión y entrada (RNF-064).
// Si un cálculo falla, el resto del ERP sigue operando (RNF-070).

const MODELOS = {
  demanda: ["Holt (suavizado exponencial con tendencia)", "PRO-v1.4"],
  flujo: ["Holt sobre flujo semanal", "FLU-v1.1"],
  riesgo: ["Reglas de cobertura de stock", "RSK-v1.2"],
  inusual: ["Puntaje z + reglas de control", "ANO-v1.0"],
  segmentos: ["RFM por reglas", "SEG-v1.0"],
  proveedores: ["Puntaje ponderado precio/plazo/calidad", "PRV-v1.0"],
  asistente: ["Intenciones + consultas al ERP", "AST-v1.0"]
};

// Holt: nivel + tendencia. Devuelve pronóstico de h periodos.
function holt(serie, h = 4, a = 0.5, b = 0.3) {
  if (!serie.length) return Array(h).fill(0);
  let l = serie[0], t = serie.length > 1 ? serie[1] - serie[0] : 0;
  for (let i = 1; i < serie.length; i++) { const l0 = l; l = a * serie[i] + (1 - a) * (l + t); t = b * (l - l0) + (1 - b) * t; }
  return Array.from({ length: h }, (_, k) => Math.max(0, l + (k + 1) * t));
}
const mae = (real, pred) => real.reduce((s, v, i) => s + Math.abs(v - pred[i]), 0) / (real.length || 1);
const r1 = (n) => Math.round(n * 10) / 10, r2 = (n) => Math.round(n * 100) / 100;
const media = (a) => a.reduce((s, v) => s + v, 0) / (a.length || 1);
const desv = (a) => { const m = media(a); return Math.sqrt(media(a.map((v) => (v - m) ** 2))); };
const mediana = (a) => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : 0; };

export function registrarIA(R, c) {
  const { sql, HttpError, exigir, auditar, siguiente } = c;
  const algun = (u, ...m) => { if (!m.some((x) => u.modulos.includes(x))) throw new HttpError(403, "Tu rol no tiene acceso a esta función de IA (RNF-069)."); };
  const registrarResultado = (u, funcion, clave, entrada, salida, revision = "INFORMATIVA") =>
    sql`insert into ia.resultados (funcion, modelo, version, entrada, salida, cod_usuario, revision)
        values (${funcion}, ${MODELOS[clave][0]}, ${MODELOS[clave][1]}, ${sql.json(entrada)}, ${sql.json(salida)}, ${u.sub}, ${revision}) returning cod_resultado`;

  /* ---------- Datos base ---------- */
  async function serieVentas() {
    // 16 semanas: histórico de demostración + ventas reales del ERP (pedidos no cancelados)
    const filas = await sql`with semanas as (select generate_series(date_trunc('week', current_date) - interval '16 weeks', date_trunc('week', current_date) - interval '1 week', interval '1 week')::date semana),
      reales as (select date_trunc('week', p.fecha_creacion)::date semana, d.cod_producto, sum(d.cantidad_solicitada) cant
                 from ventas.detalle_pedido d join ventas.pedidos p using (cod_pedido) where p.estado_pedido not in ('BORRADOR', 'CANCELADO') group by 1, 2)
      select pr.cod_producto, pr.nombre, s.semana, coalesce(h.cantidad, 0) + coalesce(r.cant, 0) cant
      from inventario.productos pr cross join semanas s
      left join ia.ventas_historicas h on h.cod_producto = pr.cod_producto and h.semana = s.semana
      left join reales r on r.cod_producto = pr.cod_producto and r.semana = s.semana
      where pr.estado = 'ACTIVO' order by pr.cod_producto, s.semana`;
    const m = new Map();
    for (const f of filas) { if (!m.has(f.cod_producto)) m.set(f.cod_producto, { cod: f.cod_producto, nombre: f.nombre, semanas: [], serie: [] }); const x = m.get(f.cod_producto); x.semanas.push(f.semana); x.serie.push(Number(f.cant)); }
    return [...m.values()];
  }
  async function stock() {
    return sql`select e.cod_producto, e.cod_almacen, a.nombre almacen, e.stock_fisico, e.stock_disponible,
        coalesce((select sum(l.cantidad - l.cantidad_recibida_conforme) from compras.lineas_compra l join compras.ordenes_compra o using (cod_orden)
                  where l.cod_producto = e.cod_producto and o.cod_almacen = e.cod_almacen and o.estado in ('PENDIENTE_APROBACION', 'LISTA_ENVIO', 'ENVIADA', 'PARCIALMENTE_RECIBIDA')), 0)::int en_compra,
        coalesce((select sum(s.cantidad_solicitada - s.cantidad_comprometida) from compras.solicitudes_reposicion s
                  where s.cod_producto = e.cod_producto and s.cod_almacen = e.cod_almacen and s.estado in ('PENDIENTE', 'PARCIALMENTE_EN_COMPRA')), 0)::int solicitado
      from inventario.existencias e join inventario.almacenes a using (cod_almacen) join inventario.productos p using (cod_producto) where p.estado = 'ACTIVO'`;
  }

  /* ---------- RF-018 · Pronóstico de demanda ---------- */
  function pronosticar(series) {
    return series.map((p) => {
      const entreno = p.serie.slice(0, 12), prueba = p.serie.slice(12);
      const predPrueba = holt(entreno, 4), ingenuo = Array(4).fill(entreno[entreno.length - 1] || 0);
      const pron = holt(p.serie, 4).map(r1);
      const e = mae(prueba, predPrueba), en = mae(prueba, ingenuo);
      const pendiente = (media(p.serie.slice(-4)) - media(p.serie.slice(0, 4))) / (media(p.serie.slice(0, 4)) || 1);
      return { cod: p.cod, nombre: p.nombre, semanas: p.semanas, serie: p.serie, pronostico: pron, semanal: r1(media(pron)), mae: r1(e), maeIngenuo: r1(en),
        mejora: en > 0 ? Math.round((1 - e / en) * 100) : 0, tendencia: Math.round(pendiente * 100) };
    });
  }

  /* ---------- RF-041 · Riesgos, RF-019 · promociones, RF-062 · compras, RF-042 · transferencias ---------- */
  const MINIMO = { "PRD-001": 20, "PRD-002": 50, "PRD-003": 15, "PRD-004": 10, "PRD-005": 5 };
  function analizarStock(pron, st) {
    const riesgos = [], promos = [], compras = [], transfer = [];
    for (const p of pron) {
      const ex = st.filter((e) => e.cod_producto === p.cod), venta = ex.find((e) => e.cod_almacen === "ALM-TRU") || { stock_disponible: 0, en_compra: 0, solicitado: 0, stock_fisico: 0 };
      const min = MINIMO[p.cod] ?? 10;
      if (p.semanal < 0.5 && p.serie.every((v) => v === 0)) { // sin historial: no hay base para recomendar
        riesgos.push({ cod: p.cod, nombre: p.nombre, disponible: venta.stock_disponible, enCompra: venta.en_compra, demanda: 0, cobertura: null, nivel: "sin datos",
          explicacion: "El producto no tiene ventas registradas; el modelo no hace recomendaciones hasta contar con historial." });
        continue;
      }
      const dem = Math.max(p.semanal, 0.1), cobertura = r1(venta.stock_disponible / dem);
      const nivel = cobertura < 1.5 ? "falta" : cobertura > 10 ? "exceso" : "normal";
      riesgos.push({ cod: p.cod, nombre: p.nombre, disponible: venta.stock_disponible, enCompra: venta.en_compra, demanda: p.semanal, cobertura, nivel,
        explicacion: nivel === "falta" ? `Con ${venta.stock_disponible} u. y una demanda prevista de ${p.semanal} u./semana, el stock alcanza ${cobertura} semanas; el plazo de reposición es de 1 a 2 semanas.`
          : nivel === "exceso" ? `El stock cubre ${cobertura} semanas de demanda prevista (${p.semanal} u./semana); hay capital inmovilizado.` : `Cobertura de ${cobertura} semanas, dentro del rango esperado.` });
      if (nivel === "exceso" || p.tendencia < -15)
        promos.push({ cod: p.cod, nombre: p.nombre, descuento: nivel === "exceso" && p.tendencia < 0 ? 15 : 10,
          explicacion: `${nivel === "exceso" ? `Cobertura de ${cobertura} semanas` : "Stock adecuado"} y tendencia de ventas ${p.tendencia > 0 ? "+" : ""}${p.tendencia} % en las últimas semanas. Una promoción puede rotar el inventario.` });
      const necesidad = Math.ceil(dem * 4 + min - venta.stock_disponible - venta.en_compra - venta.solicitado);
      if (nivel === "falta" && necesidad > 0)
        compras.push({ cod: p.cod, nombre: p.nombre, almacen: "ALM-TRU", cantidad: necesidad,
          explicacion: `Demanda prevista ${r1(dem * 4)} u. en 4 semanas + mínimo ${min} − disponible ${venta.stock_disponible} − en compra ${venta.en_compra} − ya solicitado ${venta.solicitado} = ${necesidad} u.` });
      // Transferencia: otro almacén con excedente sobre su mínimo hacia el almacén de venta en riesgo
      if (nivel === "falta") for (const o of ex.filter((e) => e.cod_almacen !== "ALM-TRU")) {
        const sobra = o.stock_disponible - Math.ceil(min / 2);
        const cant = Math.min(sobra, Math.ceil(dem * 3) - venta.stock_disponible);
        if (cant > 0) transfer.push({ cod: p.cod, nombre: p.nombre, origen: o.cod_almacen, origenNombre: o.almacen, destino: "ALM-TRU", cantidad: cant,
          explicacion: `${o.almacen} tiene ${o.stock_disponible} u. disponibles y el Almacén Central solo cubre ${cobertura} semanas; mover ${cant} u. evita una compra urgente.` });
      }
    }
    return { riesgos, promos, compras, transfer };
  }

  /* ---------- RF-092 · Pronóstico de ingresos y egresos ---------- */
  async function flujo() {
    const f = await sql`with semanas as (select generate_series(date_trunc('week', current_date) - interval '16 weeks', date_trunc('week', current_date) - interval '1 week', interval '1 week')::date semana),
      reales as (select date_trunc('week', fecha)::date semana, sum(importe) filter (where sentido = 'INGRESO') ing, sum(importe) filter (where sentido = 'EGRESO') egr from finanzas.operaciones_financieras group by 1)
      select s.semana, coalesce(h.ingresos, 0) + coalesce(r.ing, 0) ing, coalesce(h.egresos, 0) + coalesce(r.egr, 0) egr
      from semanas s left join ia.flujo_historico h using (semana) left join reales r using (semana) order by s.semana`;
    const ing = f.map((x) => Number(x.ing)), egr = f.map((x) => Number(x.egr));
    const pi = holt(ing, 4).map(r2), pe = holt(egr, 4).map(r2);
    const e1 = mae(ing.slice(12), holt(ing.slice(0, 12), 4)), e2 = mae(egr.slice(12), holt(egr.slice(0, 12), 4));
    const neto = pi.map((v, i) => r2(v - pe[i]));
    return { semanas: f.map((x) => x.semana), ingresos: ing, egresos: egr, pronIngresos: pi, pronEgresos: pe, pronNeto: neto, maeIngresos: r2(e1), maeEgresos: r2(e2),
      alerta: neto.some((n) => n < 0) ? `Se prevé flujo neto negativo en la semana ${neto.findIndex((n) => n < 0) + 1}: revisa pagos programados.` : null };
  }

  /* ---------- RF-091 · Operaciones inusuales (sin bloqueo automático, RNF-067) ---------- */
  async function inusuales() {
    const ops = await sql`select o.cod_operacion, o.fecha, o.importe, o.sentido, o.tipo_operacion, o.referencia, o.metodo from finanzas.operaciones_financieras o order by o.fecha`;
    const hist = await sql`select egresos from ia.flujo_historico`;
    const base = hist.map((h) => Number(h.egresos) / 6); // referencia histórica de un egreso típico (demostración)
    const alertas = [];
    const porTipo = {};
    ops.forEach((o) => (porTipo[o.tipo_operacion] = porTipo[o.tipo_operacion] || []).push(Number(o.importe)));
    for (const o of ops) {
      const imp = Number(o.importe), grupo = porTipo[o.tipo_operacion], razones = [];
      let puntaje = 0;
      const ref = o.tipo_operacion === "TRANSACCION_PAGO" ? grupo : [...grupo, ...base];
      const m = media(ref), s = desv(ref) || 1, z = (imp - m) / s;
      if (z > 2.2) { razones.push(`Importe ${z.toFixed(1)} desviaciones sobre el promedio de su tipo (S/ ${m.toFixed(2)}).`); puntaje += Math.min(z / 4, 0.6); }
      if (o.referencia && ops.filter((x) => x.referencia === o.referencia && x.tipo_operacion === o.tipo_operacion).length > 1) { razones.push(`La referencia ${o.referencia} se repite en otra operación del mismo tipo.`); puntaje += 0.35; }
      if (o.sentido === "EGRESO" && imp > 3 * mediana(grupo) && grupo.length >= 3) { razones.push(`Egreso más de 3 veces mayor que la mediana de su tipo (S/ ${mediana(grupo).toFixed(2)}).`); puntaje += 0.25; }
      const hora = new Date(o.fecha).getUTCHours() - 5;
      if (o.sentido === "EGRESO" && (hora < 6 && hora > -5)) { razones.push("Egreso registrado de madrugada (fuera del horario habitual)."); puntaje += 0.15; }
      if (razones.length) alertas.push({ op: o.cod_operacion, importe: imp, tipo: o.tipo_operacion, sentido: o.sentido, puntaje: Math.min(r2(puntaje), 0.99), razones });
    }
    return alertas.sort((a, b) => b.puntaje - a.puntaje);
  }

  /* ---------- RF-112 · Segmentación de clientes (RFM) ---------- */
  async function segmentos() {
    const cl = await sql`select c.cod_cliente, c.nombre_razon_social, c.estado,
        max(p.fecha_creacion) ultima, count(p.cod_pedido) filter (where p.estado_pedido not in ('BORRADOR', 'CANCELADO'))::int pedidos,
        coalesce(sum(p.total) filter (where p.estado_pago = 'PAGADO'), 0) monto
      from crm.clientes c left join ventas.pedidos p using (cod_cliente) group by c.cod_cliente order by c.nombre_razon_social`;
    const hoy = Date.now();
    return cl.map((x) => {
      const dias = x.ultima ? Math.round((hoy - new Date(x.ultima)) / 864e5) : null, monto = Number(x.monto);
      const seg = x.estado === "BLOQUEADO" ? "Bloqueado" : !x.pedidos ? "Sin compras" : monto >= 500 && x.pedidos >= 2 ? "Valioso" : dias > 60 ? "En riesgo" : x.pedidos >= 2 ? "Frecuente" : "Nuevo";
      const accion = { Valioso: "Fidelizar con beneficios exclusivos", Frecuente: "Ofrecer productos complementarios", Nuevo: "Incentivar la segunda compra", "En riesgo": "Campaña de reactivación con cupón", "Sin compras": "Mensaje de bienvenida con cupón", Bloqueado: "Excluir de campañas" }[seg];
      return { cod: x.cod_cliente, nombre: x.nombre_razon_social, recencia: dias, frecuencia: x.pedidos, monto: r2(monto), segmento: seg, accion };
    });
  }

  /* ---------- RF-063 · Recomendación de proveedores ---------- */
  async function proveedores(prod) {
    const of = await sql`select o.cod_oferta, o.ruc, p.razon_social, o.precio_unitario, o.plazo_entrega_dias, o.cond_pago, o.cod_producto,
        coalesce((select sum(d.cantidad_defectuosa)::numeric / nullif(sum(d.cantidad_recibida), 0) from compras.detalle_recepcion_compra d join compras.ordenes_compra oc using (cod_orden) where oc.ruc = o.ruc), 0) tasa
      from compras.ofertas_proveedor o join compras.proveedores p using (ruc)
      where o.estado = 'ACTIVO' and p.estado = 'ACTIVO' and current_date between o.fecha_inicio and o.fecha_fin and (${prod || null}::text is null or o.cod_producto = ${prod || null})`;
    const porProd = {};
    of.forEach((o) => (porProd[o.cod_producto] = porProd[o.cod_producto] || []).push(o));
    return Object.entries(porProd).map(([cod, lista]) => {
      const minP = Math.min(...lista.map((o) => Number(o.precio_unitario))), minD = Math.min(...lista.map((o) => o.plazo_entrega_dias));
      const rank = lista.map((o) => {
        const sp = minP / Number(o.precio_unitario), sd = (minD + 1) / (o.plazo_entrega_dias + 1), sq = 1 - Number(o.tasa);
        const puntaje = r2(0.6 * sp + 0.3 * sd + 0.1 * sq);
        return { oferta: o.cod_oferta, ruc: o.ruc, proveedor: o.razon_social, precio: Number(o.precio_unitario), plazo: o.plazo_entrega_dias, defectos: Math.round(Number(o.tasa) * 100), puntaje,
          explicacion: `Precio ${sp === 1 ? "más bajo" : `${Math.round((1 / sp - 1) * 100)} % sobre el más bajo`}, plazo ${o.plazo_entrega_dias} días, ${Math.round(Number(o.tasa) * 100)} % de unidades defectuosas en recepciones.` };
      }).sort((a, b) => b.puntaje - a.puntaje);
      return { cod, ranking: rank };
    });
  }

  const seguro = async (f) => { try { return await f(); } catch (e) { console.error("IA:", e.message); return { error: "La función de IA no está disponible en este momento; puedes continuar operando normalmente." }; } };

  /* ---------- Panel (cálculo en vivo, sin registrar) ---------- */
  R["GET /ia/panel"] = async (u) => {
    exigir(u, "ia");
    const puede = (m) => u.modulos.includes(m);
    const out = { modelos: MODELOS, actualizado: new Date().toISOString() };
    const pron = await seguro(async () => pronosticar(await serieVentas()));
    if (puede("m1") || puede("m2") || puede("m3")) {
      out.demanda = pron;
      if (!pron.error) { const a = await seguro(async () => analizarStock(pron, await stock())); Object.assign(out, a.error ? { analisisError: a.error } : a); }
    }
    if (puede("m3")) out.proveedores = await seguro(() => proveedores(null));
    if (puede("m4")) { out.flujo = await seguro(flujo); out.inusuales = await seguro(inusuales); }
    if (puede("m5")) out.segmentos = await seguro(segmentos);
    out.registro = (await sql`select r.cod_resultado, r.fecha, r.funcion, r.modelo, r.version, r.revision, r.salida, r.comentario_revision, coalesce(u.nombres || ' ' || u.apellidos, '') usuario
      from ia.resultados r left join seguridad.usuarios u using (cod_usuario) order by r.cod_resultado desc limit 40`)
      .map((r) => ({ cod: r.cod_resultado, fecha: c.fechaHora(r.fecha), funcion: r.funcion, modelo: r.modelo, version: r.version, revision: r.revision, salida: r.salida, comentario: r.comentario_revision, usuario: r.usuario }));
    return out;
  };

  /* ---------- Ejecutar: registra resultados y crea sugerencias para revisión humana ---------- */
  R["POST /ia/ejecutar"] = async (u, b) => {
    exigir(u, "ia");
    const f = b.funcion;
    if (f === "pronosticos") {
      algun(u, "m1", "m2", "m3");
      const pron = pronosticar(await serieVentas());
      const [r] = await registrarResultado(u, "Pronóstico de ventas", "demanda", { semanas: 16, horizonte: 4 }, pron.map((p) => ({ cod: p.cod, pronostico: p.pronostico, mae: p.mae, maeIngenuo: p.maeIngenuo })));
      return { mensaje: `Pronóstico registrado (${pron.length} productos) con el modelo ${MODELOS.demanda[1]}.`, cod: r.cod_resultado };
    }
    if (f === "reposicion") {
      algun(u, "m3", "m2");
      const { compras } = analizarStock(pronosticar(await serieVentas()), await stock());
      return sql.begin(async (tx) => {
        const creadas = [];
        for (const x of compras) {
          const cod = await siguiente(tx, "compras.solicitudes_reposicion", "cod_solicitud", "SOL");
          await tx`insert into compras.solicitudes_reposicion (cod_solicitud, motivo, cantidad_solicitada, cod_producto, cod_almacen)
                   values (${cod}, ${`Recomendación de IA: ${x.explicacion} (modelo ${MODELOS.riesgo[1]} sobre ${MODELOS.demanda[1]})`.slice(0, 255)}, ${x.cantidad}, ${x.cod}, ${x.almacen})`;
          creadas.push(cod);
        }
        await tx`insert into ia.resultados (funcion, modelo, version, entrada, salida, cod_usuario, revision) values ('Recomendación de compras', ${MODELOS.riesgo[0]}, ${MODELOS.riesgo[1]}, ${tx.json({ productos: compras.length })}, ${tx.json({ solicitudes: creadas, detalle: compras })}, ${u.sub}, 'PENDIENTE')`;
        await auditar(tx, u, "ia", "Generó solicitudes de reposición con IA", "solicitudes_reposicion", creadas.join(",") || "—");
        return { mensaje: creadas.length ? `Se crearon ${creadas.length} solicitud(es) de reposición para revisión: ${creadas.join(", ")}.` : "No hay productos con riesgo de falta que necesiten compra.", creadas };
      });
    }
    if (f === "transferencias") {
      exigir(u, "m2");
      const { transfer } = analizarStock(pronosticar(await serieVentas()), await stock());
      return sql.begin(async (tx) => {
        const creadas = [];
        for (const x of transfer) {
          const [dup] = await tx`select 1 from inventario.sugerencias_transferencia where cod_producto = ${x.cod} and cod_almacen_origen = ${x.origen} and cod_almacen_destino = ${x.destino} and estado = 'PENDIENTE'`;
          if (dup) continue;
          const cod = await siguiente(tx, "inventario.sugerencias_transferencia", "cod_sugerencia", "SUG");
          await tx`insert into inventario.sugerencias_transferencia (cod_sugerencia, cantidad_sugerida, motivo, cod_producto, cod_almacen_origen, cod_almacen_destino) values (${cod}, ${x.cantidad}, ${x.explicacion}, ${x.cod}, ${x.origen}, ${x.destino})`;
          creadas.push(cod);
        }
        await tx`insert into ia.resultados (funcion, modelo, version, entrada, salida, cod_usuario, revision) values ('Sugerencia de transferencias', ${MODELOS.riesgo[0]}, ${MODELOS.riesgo[1]}, ${tx.json({})}, ${tx.json({ sugerencias: creadas, detalle: transfer })}, ${u.sub}, 'PENDIENTE')`;
        return { mensaje: creadas.length ? `Se crearon ${creadas.length} sugerencia(s) de transferencia: ${creadas.join(", ")}.` : "No hay transferencias convenientes entre almacenes en este momento.", creadas };
      });
    }
    if (f === "alertas") {
      exigir(u, "m4");
      const al = await inusuales();
      for (const a of al) await registrarResultado(u, "Operación inusual " + a.op, "inusual", { operacion: a.op }, a, "PENDIENTE");
      return { mensaje: al.length ? `${al.length} alerta(s) registradas para revisión. Ninguna operación fue bloqueada.` : "No se detectaron operaciones inusuales." };
    }
    if (f === "flujo") {
      exigir(u, "m4");
      const fl = await flujo();
      await registrarResultado(u, "Pronóstico de ingresos y egresos", "flujo", { semanas: 16, horizonte: 4 }, { ingresos: fl.pronIngresos, egresos: fl.pronEgresos, neto: fl.pronNeto, alerta: fl.alerta });
      return { mensaje: "Pronóstico de flujo registrado." };
    }
    if (f === "segmentos") {
      exigir(u, "m5");
      const s = await segmentos();
      await registrarResultado(u, "Segmentación de clientes", "segmentos", { clientes: s.length }, s.map((x) => ({ cod: x.cod, segmento: x.segmento })));
      return { mensaje: `Segmentación registrada para ${s.length} clientes.` };
    }
    throw new HttpError(400, "Función de IA no válida.");
  };
  R["POST /ia/resultados/:id/revisar"] = async (u, b, { id }) => {
    exigir(u, "ia");
    if (!["ACEPTADA", "DESCARTADA"].includes(b.decision)) throw new HttpError(400, "Elige aceptar o descartar.");
    const r = await sql`update ia.resultados set revision = ${b.decision}, comentario_revision = ${b.comentario || null}, revisado_por = ${u.sub} where cod_resultado = ${+id} and revision = 'PENDIENTE' returning cod_resultado`;
    if (!r.length) throw new HttpError(400, "El resultado ya fue revisado.");
    await auditar(sql, u, "ia", `Revisó resultado de IA: ${b.decision}`, "resultados", String(id));
    return { ok: true };
  };

  /* ---------- RF-113 · Audiencia recomendada para una campaña ---------- */
  R["GET /ia/audiencia"] = async (u, q) => {
    exigir(u, "m5");
    const [k] = await sql`select cod_campania, cod_canal, nombre from crm.campanias where cod_campania = ${q.campania}`;
    if (!k) throw new HttpError(404, "La campaña no existe.");
    const prods = (await sql`select cod_producto from crm.campania_producto where cod_campania = ${k.cod_campania}`).map((x) => x.cod_producto);
    const cats = prods.length ? (await sql`select distinct cod_categoria from inventario.productos where cod_producto in ${sql(prods)}`).map((x) => x.cod_categoria) : [];
    const seg = await segmentos();
    const compras = await sql`select pe.cod_cliente, d.cod_producto, pr.cod_categoria from ventas.detalle_pedido d join ventas.pedidos pe using (cod_pedido)
      join inventario.productos pr using (cod_producto) where pe.estado_pedido <> 'CANCELADO'`;
    const cons = (await sql`select c.cod_cliente, coalesce(p.acepta, false) acepta from crm.clientes c
      left join crm.preferencias_contacto p on p.cod_cliente = c.cod_cliente and p.cod_canal = ${k.cod_canal}`)
      .map((x) => ({ ...x, afinidad: compras.filter((y) => y.cod_cliente === x.cod_cliente && (prods.includes(y.cod_producto) || cats.includes(y.cod_categoria))).length }));
    const PESO = { Valioso: 0.9, Frecuente: 0.8, "En riesgo": 0.7, Nuevo: 0.6, "Sin compras": 0.4, Bloqueado: 0 };
    const lista = seg.map((s) => {
      const x = cons.find((y) => y.cod_cliente === s.cod) || { acepta: false, afinidad: 0 };
      const puntaje = x.acepta && s.segmento !== "Bloqueado" ? r2(0.6 * PESO[s.segmento] + 0.4 * Math.min(x.afinidad / 2, 1)) : 0;
      return { cod: s.cod, nombre: s.nombre, segmento: s.segmento, consentimiento: x.acepta, afinidad: x.afinidad, puntaje,
        motivo: !x.acepta ? "Sin consentimiento en el canal de la campaña" : s.segmento === "Bloqueado" ? "Cliente bloqueado" : `Segmento ${s.segmento}${x.afinidad ? `; compró ${x.afinidad} producto(s) relacionados` : ""}` };
    }).sort((a, b) => b.puntaje - a.puntaje);
    await registrarResultado(u, "Audiencia recomendada " + k.cod_campania, "segmentos", { campania: k.cod_campania }, lista.filter((x) => x.puntaje > 0).map((x) => ({ cod: x.cod, puntaje: x.puntaje })));
    return lista;
  };

  /* ---------- RF-124 · Asistente del ERP ---------- */
  R["POST /ia/asistente"] = async (u, b) => {
    exigir(u, "ia");
    const p = String(b.pregunta || "").trim(); if (p.length < 3) throw new HttpError(400, "Escribe una pregunta.");
    const q = p.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    const puede = (...m) => m.some((x) => u.modulos.includes(x));
    const sinPermiso = (mod) => ({ respuesta: `Tu rol no tiene acceso a la información de ${mod}, así que no puedo responder eso.`, fuentes: [] });
    let r;
    const ped = /ped-\d+/i.exec(p);
    if (ped) {
      if (!puede("m1", "m4", "m5")) r = sinPermiso("pedidos");
      else {
        const [x] = await sql`select p.*, c.nombre_razon_social from ventas.pedidos p join crm.clientes c using (cod_cliente) where p.cod_pedido = ${ped[0].toUpperCase()}`;
        r = x ? { respuesta: `El pedido ${x.cod_pedido} de ${x.nombre_razon_social} está «${c.etq(x.estado_pedido)}», con pago ${c.etq(x.estado_pago).toLowerCase()} y un total de S/ ${Number(x.total).toFixed(2)}.${x.fecha_entrega ? ` Se entregó el ${c.fecha(x.fecha_entrega)}.` : ""}`, fuentes: ["M1 Pedidos y Ventas", "M4 Cobros"] }
          : { respuesta: `No encontré el pedido ${ped[0].toUpperCase()}.`, fuentes: ["M1 Pedidos y Ventas"] };
      }
    } else if (/stock|existencia|inventario|hay de|quedan/.test(q)) {
      if (!puede("m1", "m2", "m3")) r = sinPermiso("inventario");
      else {
        const prods = await sql`select p.cod_producto, p.nombre, sum(e.stock_disponible)::int disp, string_agg(a.nombre || ': ' || e.stock_disponible, ', ') detalle
          from inventario.productos p join inventario.existencias e using (cod_producto) join inventario.almacenes a using (cod_almacen) where p.estado = 'ACTIVO' group by 1, 2`;
        const hit = prods.filter((x) => x.nombre.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").split(/\s+/).some((w) => w.length > 3 && q.includes(w)));
        r = hit.length ? { respuesta: hit.map((x) => `${x.nombre}: ${x.disp} unidades disponibles (${x.detalle}).`).join(" "), fuentes: ["M2 Existencias"] }
          : { respuesta: `Productos con menos stock disponible: ${prods.sort((a, b) => a.disp - b.disp).slice(0, 3).map((x) => `${x.nombre} (${x.disp})`).join(", ")}. Pregunta por un producto para ver el detalle.`, fuentes: ["M2 Existencias"] };
      }
    } else if (/pronostico|demanda|vamos a vender|proyecci/.test(q)) {
      if (!puede("m1", "m2", "m3")) r = sinPermiso("ventas");
      else {
        const pr = pronosticar(await serieVentas());
        const hit = pr.filter((x) => x.nombre.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").split(/\s+/).some((w) => w.length > 3 && q.includes(w)));
        const lista = hit.length ? hit : pr.sort((a, b) => b.semanal - a.semanal).slice(0, 3);
        r = { respuesta: lista.map((x) => `${x.nombre}: ${x.pronostico.reduce((s, v) => s + v, 0).toFixed(0)} u. previstas en 4 semanas (error medio ${x.mae} u./semana).`).join(" "), fuentes: [`Modelo ${MODELOS.demanda[1]}`, "M1 Pedidos", "Histórico de demostración"] };
      }
    } else if (/venta|vendimos|facturamos|ingreso/.test(q)) {
      if (!puede("m1", "m4")) r = sinPermiso("ventas");
      else {
        const [x] = await sql`select count(*)::int n, coalesce(sum(total), 0) t from ventas.pedidos where estado_pago = 'PAGADO' and fecha_creacion > now() - interval '30 days'`;
        r = { respuesta: `En los últimos 30 días se cobraron ${x.n} pedido(s) por S/ ${Number(x.t).toFixed(2)}.`, fuentes: ["M1 Pedidos y Ventas", "M4 Cobros"] };
      }
    } else if (/pagar|proveedor|vencid|deuda/.test(q)) {
      if (!puede("m4")) r = sinPermiso("finanzas");
      else {
        const [x] = await sql`select coalesce(sum(saldo_pendiente), 0) s, count(*) filter (where vencimiento < current_date and estado <> 'PAGADA')::int v from finanzas.cuentas_por_pagar where estado <> 'PAGADA'`;
        r = { respuesta: `El saldo por pagar a proveedores es S/ ${Number(x.s).toFixed(2)}; ${x.v} cuenta(s) están vencidas.`, fuentes: ["M4 Cuentas por pagar"] };
      }
    } else if (/ticket|reclamo|atencion/.test(q)) {
      if (!puede("m5")) r = sinPermiso("atención al cliente");
      else {
        const t = await sql`select estado, count(*)::int n from crm.tickets group by 1`;
        r = { respuesta: `Tickets por estado: ${t.map((x) => `${c.etq(x.estado)} ${x.n}`).join(", ")}.`, fuentes: ["M5 Tickets"] };
      }
    } else if (/pendiente.*pago|por cobrar|sin pagar/.test(q)) {
      if (!puede("m1", "m4")) r = sinPermiso("cobros");
      else { const [x] = await sql`select count(*)::int n, coalesce(sum(total), 0) t from ventas.pedidos where estado_pedido = 'PENDIENTE_PAGO'`; r = { respuesta: `Hay ${x.n} pedido(s) pendientes de pago por S/ ${Number(x.t).toFixed(2)}.`, fuentes: ["M1 Pedidos", "M4 Cobros"] }; }
    }
    if (!r) r = { respuesta: "Puedo responder sobre: el estado de un pedido (por ejemplo «¿cómo va PED-0003?»), el stock de un producto, el pronóstico de demanda, las ventas de los últimos 30 días, las cuentas por pagar, los pedidos pendientes de pago y los tickets.", fuentes: [] };
    r.datosAl = c.fechaHora(new Date());
    r.aviso = "Respuesta generada a partir de los datos del ERP; verifícala antes de comunicarla (RNF-068).";
    await registrarResultado(u, "Asistente del ERP", "asistente", { pregunta: p.slice(0, 200) }, { respuesta: r.respuesta, fuentes: r.fuentes });
    return r;
  };
}
