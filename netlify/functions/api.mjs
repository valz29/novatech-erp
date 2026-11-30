// ERP Novatech · API del prototipo (Netlify Functions + Supabase/PostgreSQL)
// Las reglas de negocio viven en los triggers de la base de datos del grupo:
// la API solo traduce peticiones a INSERT/UPDATE y devuelve los mensajes de esas reglas.
import postgres from "postgres";
import bcrypt from "bcryptjs";
import { SignJWT, jwtVerify } from "jose";
import { MAESTROS, REFERENCIAS } from "./lib/maestros.mjs";
import { registrar, cargarExtra } from "./lib/operaciones.mjs";
import { registrarIA } from "./lib/ia.mjs";

const sql = postgres({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT || 5432), // modo sesión del pooler: admite consultas en paralelo
  database: "postgres",
  username: `${process.env.DB_USER}.${process.env.DB_PROJECT_REF}`,
  password: process.env.DB_PASSWORD,
  ssl: "require",
  prepare: false,
  max: Number(process.env.DB_POOL || 4), // consultas de /datos en paralelo
  idle_timeout: 20,
  connect_timeout: 15,
  // Las columnas DATE se devuelven como texto 'AAAA-MM-DD' para no correrlas un día por la zona horaria
  types: { fechaPura: { to: 1082, from: [1082], serialize: (x) => x, parse: (x) => x } }
});
const SECRET = new TextEncoder().encode(process.env.JWT_SECRET || "dev-secret-cambiar");
const COOKIE = "nt_session";

/* ---------------- Roles → módulos visibles (mínimo privilegio) ---------------- */
const PERMISOS = {
  "Administrador": ["m1", "m2", "m3", "m4", "m5", "admin", "priv"],
  "Gerente": ["m1", "m2", "m3", "m4", "m5", "priv"],
  "Personal de Ventas": ["m1", "m5"],
  "Almacenero": ["m2", "m3"],
  "Personal de compras": ["m3", "m2"],
  "Personal financiero": ["m4", "m1"],
  "Atención al cliente": ["m5", "priv"]
};
const STOCK_MINIMO = { "PRD-001": 20, "PRD-002": 50, "PRD-003": 15, "PRD-004": 10, "PRD-005": 5 };
const ALMACEN_VENTAS = "ALM-TRU";
const CUENTA_RECAUDADORA = "CTA-BCP-01";

/* ---------------- Etiquetas legibles para los estados del modelo ---------------- */
const ETQ = {
  BORRADOR: "Borrador", PENDIENTE_PAGO: "Pendiente de pago", CONFIRMADO: "Confirmado", PENDIENTE_STOCK: "Pendiente de stock",
  EN_PREPARACION: "En preparación", EMBALADO: "Embalado", DESPACHADO: "Despachado", ENTREGADO: "Entregado", CANCELADO: "Cancelado",
  PENDIENTE: "Pendiente", PAGADO: "Pagado", ACTIVO: "Activo", INACTIVO: "Inactivo", BLOQUEADO: "Bloqueado",
  PENDIENTE_APROBACION: "Pendiente de aprobación", RECHAZADA: "Rechazada", LISTA_ENVIO: "Lista para envío", ENVIADA: "Enviada",
  PARCIALMENTE_RECIBIDA: "Parcialmente recibida", RECIBIDA: "Recibida", CERRADA: "Cerrada", CANCELADA: "Cancelada",
  PARCIALMENTE_EN_COMPRA: "Parcialmente en compra", EN_COMPRA: "En compra", PARCIALMENTE_ATENDIDA: "Parcialmente atendida", ATENDIDA: "Atendida", DESCARTADA: "Descartada",
  ABIERTO: "Abierto", EN_ATENCION: "En atención", EN_ESPERA: "En espera", RESUELTO: "Resuelto", CERRADO: "Cerrado",
  BAJA: "Baja", MEDIA: "Media", ALTA: "Alta", CRITICA: "Crítica", CONCILIADO: "Conciliado", PARCIAL: "Parcial", CON_DIFERENCIA: "Con diferencia",
  PAGADA: "Pagada", PARCIALMENTE_PAGADA: "Parcialmente pagada", CONFIRMADA: "Confirmada", REGISTRADO: "Registrado",
  DOMICILIO: "Domicilio", RETIRO: "Retiro en tienda", PERSONA_NATURAL: "Persona natural", EMPRESA: "Empresa", BOLETA: "Boleta", FACTURA: "Factura"
};
const etq = (v) => ETQ[v] || v;
// Un timestamp exactamente a medianoche UTC representa una fecha sin hora (p. ej. la fecha de un movimiento bancario):
// se muestra tal cual, sin convertir a la hora de Lima, para no correrlo al día anterior.
const esFechaPura = (d) => d instanceof Date && d.getUTCHours() === 0 && d.getUTCMinutes() === 0 && d.getUTCSeconds() === 0 && d.getUTCMilliseconds() === 0;
const fecha = (d) => typeof d === "string" && /^\d{4}-\d{2}-\d{2}$/.test(d) ? d.split("-").reverse().join("/") : esFechaPura(d) ? d.toISOString().slice(0, 10).split("-").reverse().join("/") : d ? new Date(d).toLocaleDateString("es-PE", { day: "2-digit", month: "2-digit", year: "numeric", timeZone: "America/Lima" }) : "";
const fechaHora = (d) => d ? new Date(typeof d === "string" && !/[zZ]|[+-]\d\d:?\d\d$/.test(d) ? d + "Z" : d).toLocaleString("es-PE", { timeZone: "America/Lima" }) : "";
const num = (v) => Number(v);
const maskDoc = (t, n) => `${t} ${String(n).slice(0, 1)}${"X".repeat(Math.max(String(n).length - 1, 0))}`;
const maskMail = (m) => m ? m.replace(/^(.)(.*)(@.*)$/, (x, a, b, c) => a + "•".repeat(Math.min(b.length, 6)) + c) : "";
const maskTel = (t) => t ? "••• ••• " + String(t).slice(-3) : "";

class HttpError extends Error { constructor(status, msg) { super(msg); this.status = status; } }
// Mensajes claros para las restricciones CHECK del modelo relacional
const REGLAS_CHECK = {
  ck_almacenes_regla1: "Un punto de retiro necesita un horario de retiro.",
  ck_opciones_entrega_regla1: "La entrega con retiro en tienda necesita un almacén o punto de retiro.",
  ck_clientes_regla1: "Para bloquear un cliente hay que indicar el motivo.",
  ck_cupones_regla1: "La fecha de fin del cupón debe ser posterior a la de inicio.",
  ck_cupones_regla2: "El límite total no puede ser menor que los usos ya registrados.",
  ck_promociones_regla1: "La fecha de fin de la promoción debe ser posterior a la de inicio.",
  ck_ofertas_proveedor_regla1: "La vigencia de la oferta debe terminar después de empezar.",
  ck_decisiones_aprobacion_regla1: "Para rechazar una orden hay que indicar el motivo.",
  ck_pedidos_regla1: "Un pedido a domicilio necesita una dirección de entrega.",
  ck_pedidos_regla3: "Para cancelar un pedido hay que indicar el motivo.",
  ck_pedidos_regla4: "Un pedido entregado necesita la fecha de entrega.",
  ck_conciliaciones_regla1: "Para deshacer una conciliación hay que indicar el motivo.",
  ck_ordenes_compra_regla1: "Una orden enviada necesita la fecha de envío.",
  ck_ordenes_compra_regla2: "Para cancelar una orden hay que indicar el motivo."
};
const R = {}; // "METODO /ruta" → handler(u, body, params)
const json = (data, status = 200, headers = {}) => new Response(JSON.stringify(data), { status, headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", ...headers } });

/* ---------------- Sesión ---------------- */
async function leerSesion(req) {
  const c = (req.headers.get("cookie") || "").split(/;\s*/).find((x) => x.startsWith(COOKIE + "="));
  if (!c) throw new HttpError(401, "Inicia sesión para continuar.");
  try { const { payload } = await jwtVerify(c.slice(COOKIE.length + 1), SECRET); return payload; }
  catch { throw new HttpError(401, "Tu sesión expiró. Vuelve a iniciar sesión."); }
}
const exigir = (u, mod) => { if (!u.modulos.includes(mod)) throw new HttpError(403, "Tu rol no tiene permiso para esta acción."); };
const cookie = (val, maxAge) => `${COOKIE}=${val}; HttpOnly; Path=/; SameSite=Strict; Max-Age=${maxAge}${process.env.NETLIFY_DEV ? "" : "; Secure"}`;

async function auditar(tx, u, modulo, accion, entidad, id, detalle = null) {
  await tx`insert into seguridad.auditoria (cod_usuario, modulo, accion, entidad, id_registro, detalle)
           values (${u?.sub ?? null}, ${modulo}, ${String(accion).slice(0, 80)}, ${entidad}, ${id == null ? null : String(id).slice(0, 80)}, ${detalle ? sql.json(detalle) : null})`;
}
// Siguiente código correlativo: PED-0004, OPF-0003, etc.
async function siguiente(tx, tabla, col, prefijo, ancho = 4) {
  const [r] = await tx.unsafe(`select coalesce(max(nullif(regexp_replace(${col}, '\\D', '', 'g'), '')::int), 0) + 1 n from ${tabla} where ${col} like $1`, [prefijo + "-%"]);
  return `${prefijo}-${String(r.n).padStart(ancho, "0")}`;
}

/* ================= LOGIN ================= */
async function login(body) {
  const correo = String(body.correo || "").trim().toLowerCase(), clave = String(body.clave || "");
  const [u] = await sql`select u.cod_usuario, u.nombres, u.apellidos, u.correo, u.estado, c.hash_clave, c.intentos_fallidos, c.bloqueado_hasta,
      coalesce((select r.nombre from seguridad.usuario_roles ur join seguridad.roles r using (cod_rol) where ur.cod_usuario = u.cod_usuario order by ur.fecha_asignacion limit 1), 'Sin rol') rol
    from seguridad.usuarios u left join seguridad.credenciales c using (cod_usuario) where lower(u.correo) = ${correo}`;
  const generico = "Correo o contraseña incorrectos.";
  if (!u || !u.hash_clave) throw new HttpError(401, generico);
  if (u.bloqueado_hasta && new Date(u.bloqueado_hasta) > new Date()) throw new HttpError(423, "Cuenta bloqueada temporalmente por 3 intentos fallidos. Intenta de nuevo en 15 minutos (RNF-042).");
  if (!(await bcrypt.compare(clave, u.hash_clave))) {
    const n = u.intentos_fallidos + 1;
    if (n >= 3) {
      await sql`update seguridad.credenciales set intentos_fallidos = 0, bloqueado_hasta = now() + interval '15 minutes' where cod_usuario = ${u.cod_usuario}`;
      throw new HttpError(423, "Cuenta bloqueada temporalmente por 3 intentos fallidos (RNF-042).");
    }
    await sql`update seguridad.credenciales set intentos_fallidos = ${n} where cod_usuario = ${u.cod_usuario}`;
    throw new HttpError(401, `${generico} Te quedan ${3 - n} intento(s).`);
  }
  if (u.estado !== "ACTIVO") throw new HttpError(403, "Tu cuenta está inactiva. Contacta al administrador.");
  await sql`update seguridad.credenciales set intentos_fallidos = 0, bloqueado_hasta = null where cod_usuario = ${u.cod_usuario}`;
  const mods = (await sql`select distinct p.modulo from seguridad.usuario_roles ur join seguridad.rol_permisos rp using (cod_rol)
    join seguridad.permisos p using (cod_permiso) where ur.cod_usuario = ${u.cod_usuario} and p.accion = 'Acceder al módulo'`).map((x) => x.modulo);
  const orden = ["m1", "m2", "m3", "m4", "m5", "admin", "priv", "ia"];
  const user = { sub: u.cod_usuario, nombre: `${u.nombres} ${u.apellidos}`, correo: u.correo, rol: u.rol,
    modulos: (mods.length ? mods : PERMISOS[u.rol] || []).sort((a, b) => orden.indexOf(a) - orden.indexOf(b)) };
  await auditar(sql, user, "seguridad", "Inicio de sesión", "usuarios", u.cod_usuario);
  const token = await new SignJWT(user).setProtectedHeader({ alg: "HS256" }).setIssuedAt().setExpirationTime("12h").sign(SECRET);
  return json({ user }, 200, { "set-cookie": cookie(token, 12 * 3600) });
}

/* ================= LECTURA: todo lo que la interfaz necesita según el rol ================= */
// Órdenes de compra con sus líneas: pedido, recibido conforme, facturado y pendiente
async function leerOrdenes() {
  const filas = await sql`select o.*, p.razon_social, a.nombre almacen,
      (select json_agg(json_build_object('linea', l.num_linea, 'prod', l.cod_producto, 'cant', l.cantidad, 'precio', l.precio_unitario, 'oferta', l.cod_oferta,
         'recibido', l.cantidad_recibida_conforme,
         'facturado', coalesce((select sum(d.cantidad) from finanzas.detalle_factura d join finanzas.facturas_proveedor f using (cod_factura_proveedor)
                                where d.cod_orden = l.cod_orden and d.num_linea_compra = l.num_linea and f.estado <> 'RECHAZADA'), 0)) order by l.num_linea)
       from compras.lineas_compra l where l.cod_orden = o.cod_orden) lineas,
      (select string_agg(distinct a2.cod_solicitud, ', ') from compras.asignaciones_reposicion a2 where a2.cod_orden = o.cod_orden) solicitudes,
      (select d.motivo from compras.decisiones_aprobacion d where d.cod_orden = o.cod_orden order by d.fecha desc limit 1) decision
    from compras.ordenes_compra o join compras.proveedores p using (ruc) join inventario.almacenes a using (cod_almacen) order by o.fecha desc, o.cod_orden desc`;
  return filas.map((o) => ({ cod: o.cod_orden, proveedor: o.razon_social, ruc: o.ruc, estado: etq(o.estado), estadoCod: o.estado, almacen: o.almacen, cod_almacen: o.cod_almacen,
    entrega: fecha(o.entrega_prevista), fecha: fecha(o.fecha), envio: o.fecha_envio ? fechaHora(o.fecha_envio) : "", refEnvio: o.referencia_envio, condPago: o.cond_pago,
    motivoCancelacion: o.motivo_cancelacion, decision: o.decision, solicitudes: o.solicitudes || "", total: num(o.importe_total),
    lineas: (o.lineas || []).map((l) => ({ ...l, precio: num(l.precio), recibido: l.recibido || 0, facturado: num(l.facturado) })) }));
}

async function datos(u) {
  const puede = (m) => u.modulos.includes(m);
  const out = { user: u, permisos: PERMISOS };

  // Consultas independientes en paralelo (el pooler admite varias conexiones)
  await Promise.all([
    (async () => {
    const prods = await sql`select p.cod_producto, p.sku, p.nombre, p.precio_venta, p.estado, p.cod_categoria, c.nombre categoria from inventario.productos p join inventario.categorias c using (cod_categoria) order by 1`;
    const exis = await sql`select e.*, a.nombre almacen from inventario.existencias e join inventario.almacenes a using (cod_almacen) order by e.cod_producto, a.nombre`;
    out.productos = prods.map((p) => {
      const e = exis.find((x) => x.cod_producto === p.cod_producto && x.cod_almacen === ALMACEN_VENTAS);
      return { cod: p.cod_producto, sku: p.sku, nombre: p.nombre, precio: num(p.precio_venta), categoria: p.categoria, codCategoria: p.cod_categoria, stock: e ? e.stock_disponible : 0, minimo: STOCK_MINIMO[p.cod_producto] ?? 10, almacen: e ? e.almacen : "—" };
    });
    out.existencias = exis.map((e) => ({ cod: e.cod_producto, nombre: prods.find((p) => p.cod_producto === e.cod_producto)?.nombre, almacen: e.almacen, cod_almacen: e.cod_almacen,
      fisico: e.stock_fisico, reservado: e.stock_reserva_confirmada + e.stock_reserva_temporal, stock: e.stock_disponible, minimo: STOCK_MINIMO[e.cod_producto] ?? 10 }));
    out.almacenes = await sql`select cod_almacen cod, nombre from inventario.almacenes where estado = 'ACTIVO' order by nombre`;
    out.canales = (await sql`select nombre from crm.canales_comunicacion where estado = 'ACTIVO' order by nombre`).map((c) => c.nombre);
    })(),
    (async () => {
    const clientes = await sql`select c.*, coalesce(json_object_agg(p.cod_canal, p.acepta) filter (where p.cod_canal is not null), '{}') prefs,
        (select json_agg(json_build_object('num', d.num_direccion, 'texto', d.calle || ' ' || d.numero || ', ' || d.distrito)) from crm.direcciones_cliente d where d.cod_cliente = c.cod_cliente) dirs
      from crm.clientes c left join crm.preferencias_contacto p using (cod_cliente) group by c.cod_cliente order by c.nombre_razon_social`;
    out.clientes = clientes.map((c) => ({ cod: c.cod_cliente, nombre: c.nombre_razon_social, tipo: etq(c.tipo_cliente), doc: maskDoc(c.tipo_documento, c.numero_documento),
      correo: maskMail(c.correo), tel: maskTel(c.telefono), estado: etq(c.estado), motivoBloqueo: c.motivo_bloqueo, dirs: c.dirs || [],
      consent: { correo: !!c.prefs["CAN-MAIL"], whatsapp: !!c.prefs["CAN-WSP"], sms: !!c.prefs["CAN-SMS"] } }));
  
    })(),
    (async () => {
    const peds = await sql`select p.*, c.nombre_razon_social cliente, d.calle || ' ' || d.numero || ', ' || d.distrito direccion,
        (select json_agg(json_build_object('linea', num_linea, 'cod', cod_producto, 'cant', cantidad_solicitada, 'precio', precio_unitario) order by num_linea) from ventas.detalle_pedido x where x.cod_pedido = p.cod_pedido) lineas,
        (select json_build_object('codigo', codigo, 'monto', monto_descuento) from ventas.pedido_cupon pc where pc.cod_pedido = p.cod_pedido and estado_uso <> 'ANULADO' limit 1) cupon,
      (select json_build_object('cod', pp.cod_promocion, 'nombre', pr.nombre, 'monto', pp.monto_descuento) from ventas.pedido_promocion pp join ventas.promociones pr using (cod_promocion) where pp.cod_pedido = p.cod_pedido limit 1) promo,
        exists (select 1 from finanzas.comprobantes f where f.cod_pedido = p.cod_pedido and f.tipo in ('BOLETA','FACTURA')) con_comprobante
      from ventas.pedidos p join crm.clientes c using (cod_cliente)
      left join crm.direcciones_cliente d on d.cod_cliente = p.cod_cliente and d.num_direccion = p.num_direccion
      order by p.fecha_creacion desc, p.cod_pedido desc`;
    out.pedidos = peds.map((p) => ({ cod: p.cod_pedido, cliente: p.cliente, cod_cliente: p.cod_cliente, fecha: fecha(p.fecha_creacion), estado: etq(p.estado_pedido), estadoCod: p.estado_pedido,
      pago: etq(p.estado_pago), modalidad: etq(p.modalidad_entrega), direccion: p.direccion || "—", canal: p.canal_origen,
      lineas: (p.lineas || []).map((l) => ({ ...l, precio: num(l.precio) })), cupon: p.cupon ? { codigo: p.cupon.codigo, monto: num(p.cupon.monto) } : null,
      subtotal: num(p.subtotal), descuento: num(p.descuento_total), total: num(p.total), conComprobante: p.con_comprobante, motivoCancelacion: p.motivo_cancelacion,
    promo: p.promo ? { cod: p.promo.cod, nombre: p.promo.nombre, monto: num(p.promo.monto) } : null, modalidadCod: p.modalidad_entrega, numDireccion: p.num_direccion,
    entrega: p.fecha_entrega ? fechaHora(p.fecha_entrega) : "", refEntrega: p.referencia_entrega, idExterno: p.id_externo, campania: p.cod_campania }));
    out.cupones = (await sql`select codigo, tipo_beneficio, valor_beneficio, monto_minimo from ventas.cupones where estado = 'ACTIVO' and now() between fecha_hora_inicio and fecha_hora_fin`)
      .map((c) => ({ codigo: c.codigo, tipo: c.tipo_beneficio, valor: num(c.valor_beneficio), minimo: c.monto_minimo == null ? null : num(c.monto_minimo) }));
    })(),
  ]);
  out.despachos = out.pedidos.filter((p) => ["CONFIRMADO", "EN_PREPARACION", "EMBALADO", "DESPACHADO"].includes(p.estadoCod))
    .map((p) => ({ pedido: p.cod, cliente: p.cliente, estado: p.estado, estadoCod: p.estadoCod, lineas: p.lineas.length, modalidad: p.modalidad, detalle: p.lineas }));

  await Promise.all([
    (async () => {
    if (puede("m2")) {
      out.kardex = (await sql`select m.*, a.nombre almacen from inventario.movimientos_inventario m join inventario.almacenes a using (cod_almacen) order by m.fecha, m.cod_movimiento`)
        .map((m) => ({ cod: m.cod_movimiento, fecha: fecha(m.fecha), tipo: m.tipo, origen: m.origen, ref: m.referencia || m.cod_despacho || m.cod_transferencia || m.cod_recepcion_compra || m.motivo,
          cant: ["ENTRADA", "SOBRANTE"].includes(m.tipo) ? m.cantidad : -m.cantidad, saldo: m.saldo_resultante, prod: m.cod_producto, cod_almacen: m.cod_almacen, almacen: m.almacen }));
    }
    })(),
    (async () => {
    if (puede("m3")) {
      out.solicitudes = (await sql`select s.*, a.nombre almacen from compras.solicitudes_reposicion s join inventario.almacenes a using (cod_almacen) order by s.fecha desc, s.cod_solicitud desc`)
        .map((s) => ({ cod: s.cod_solicitud, prod: s.cod_producto, almacen: s.almacen, cod_almacen: s.cod_almacen, cant: s.cantidad_solicitada, estado: etq(s.estado), estadoCod: s.estado,
          comprometida: s.cantidad_comprometida, recibida: s.cantidad_recibida, fecha: fecha(s.fecha), motivoDescarte: s.motivo_descarte,
          origen: /IA/.test(s.motivo) ? "Recomendación de IA" : "Manual", motivo: s.motivo, ia: /IA/.test(s.motivo) ? s.motivo.replace(/^Recomendación de IA:\s*/, "") : "" }));
      out.recepciones = (await sql`select r.cod_recepcion, r.fecha, r.cod_orden, p.razon_social,
          (select json_agg(json_build_object('linea', d.num_linea, 'prod', l.cod_producto, 'recibida', d.cantidad_recibida, 'conforme', d.cantidad_conforme, 'defectuosa', d.cantidad_defectuosa,
             'incidencia', (select i.descripcion from compras.incidencias_recepcion i where i.cod_recepcion = d.cod_recepcion and i.num_linea_recepcion = d.num_linea)) order by d.num_linea)
           from compras.detalle_recepcion_compra d join compras.lineas_compra l on l.cod_orden = d.cod_orden and l.num_linea = d.num_linea_compra where d.cod_recepcion = r.cod_recepcion) lineas
        from compras.recepciones_compra r join compras.ordenes_compra o using (cod_orden) join compras.proveedores p using (ruc) order by r.fecha desc`)
        .map((r) => ({ cod: r.cod_recepcion, fecha: fechaHora(r.fecha), orden: r.cod_orden, proveedor: r.razon_social, lineas: r.lineas || [] }));
      out.ofertas = (await sql`select o.*, p.razon_social from compras.ofertas_proveedor o join compras.proveedores p using (ruc) where o.estado = 'ACTIVO' and current_date between o.fecha_inicio and o.fecha_fin order by o.cod_producto, o.precio_unitario`)
        .map((o) => ({ cod: o.cod_oferta, prod: o.cod_producto, precio: num(o.precio_unitario), plazo: o.plazo_entrega_dias, ruc: o.ruc, proveedor: o.razon_social, cond: o.cond_pago }));
      out.proveedores = await sql`select ruc, razon_social nombre from compras.proveedores where estado = 'ACTIVO' order by 2`;
      out.ordenes = await leerOrdenes();
      const [um] = await sql`select importe from compras.umbrales_aprobacion where fecha_vigencia <= current_date order by fecha_vigencia desc limit 1`;
      out.umbralAprobacion = um ? num(um.importe) : 5000;
    }
    })(),
    (async () => {
    if (puede("m4")) {
      out.cobros = out.pedidos.filter((p) => p.estadoCod === "PENDIENTE_PAGO" && p.pago === "Pendiente").map((p) => ({ pedido: p.cod, cliente: p.cliente, fecha: p.fecha, total: p.total }));
      out.porFacturar = out.pedidos.filter((p) => p.pago === "Pagado" && !p.conComprobante && p.estadoCod !== "CANCELADO");
      out.comprobantes = (await sql`select f.*, p.cod_cliente from finanzas.comprobantes f join ventas.pedidos p using (cod_pedido) order by f.fecha desc`)
        .map((f) => ({ cod: f.cod_comprobante, tipo: etq(f.tipo), serie: f.serie, numero: f.numero, fecha: fecha(f.fecha), pedido: f.cod_pedido, total: num(f.total), impuestos: num(f.impuestos), subtotal: num(f.subtotal) }));
      const movs = await sql`select m.*, i.cod_cuenta_bancaria,
          (select c.cod_conciliacion || '|' || c.cod_operacion from finanzas.conciliaciones c where c.cod_movimiento_bancario = m.cod_movimiento_bancario and c.estado = 'VIGENTE' limit 1) conc,
          (select o.cod_operacion || '|' || coalesce(t.cod_pedido, o.tipo_operacion) from finanzas.operaciones_financieras o left join finanzas.transacciones_pago t using (cod_operacion)
            where o.sentido = m.sentido and o.importe = m.importe and o.cod_cuenta_bancaria = i.cod_cuenta_bancaria
            and not exists (select 1 from finanzas.conciliaciones c2 where c2.cod_operacion = o.cod_operacion and c2.estado = 'VIGENTE') limit 1) sug
        from finanzas.movimientos_bancarios m join finanzas.importaciones_bancarias i using (cod_importacion) order by m.fecha desc, m.cod_movimiento_bancario desc`;
      out.movBanco = movs.map((m) => {
        const [concCod, concOp] = (m.conc || "").split("|"), [sugOp, sugRef] = (m.sug || "").split("|");
        const estado = m.estado_conciliacion === "CONCILIADO" ? "Conciliado" : sugOp ? "Sugerido" : "Sin conciliar";
        return { cod: m.cod_movimiento_bancario, fecha: fecha(m.fecha), concepto: m.concepto, importe: m.sentido === "EGRESO" ? -num(m.importe) : num(m.importe), estado,
          sugerido: concCod ? concOp : sugOp ? `${sugOp} · ${sugRef}` : "", op: sugOp || null, conciliacion: concCod || null };
      });
      const [ordenes, facturas, cxp, ops, cuentas] = await Promise.all([
        leerOrdenes(),
        sql`select f.*, p.razon_social,
            (select json_agg(json_build_object('linea', d.num_linea, 'lineaOC', d.num_linea_compra, 'prod', l.cod_producto, 'cant', d.cantidad, 'precio', d.precio, 'precioOC', l.precio_unitario, 'recibido', l.cantidad_recibida_conforme) order by d.num_linea)
             from finanzas.detalle_factura d join compras.lineas_compra l on l.cod_orden = d.cod_orden and l.num_linea = d.num_linea_compra where d.cod_factura_proveedor = f.cod_factura_proveedor) lineas
          from finanzas.facturas_proveedor f join compras.proveedores p using (ruc) order by f.fecha_emision desc, f.cod_factura_proveedor desc`,
        sql`select c.*, f.numero, f.ruc, p.razon_social, f.cod_orden,
            (select json_agg(json_build_object('op', o.cod_operacion, 'fecha', o.fecha, 'importe', o.importe, 'metodo', o.metodo, 'ref', o.referencia) order by o.fecha)
             from finanzas.pagos_proveedor pp join finanzas.operaciones_financieras o using (cod_operacion) where pp.cod_cuenta_pagar = c.cod_cuenta_pagar) pagos
          from finanzas.cuentas_por_pagar c join finanzas.facturas_proveedor f using (cod_factura_proveedor) join compras.proveedores p on p.ruc = f.ruc order by c.vencimiento`,
        sql`select o.*, t.cod_pedido, pp.cod_cuenta_pagar, om.categoria, om.concepto, cb.nombre_identificador cuenta
          from finanzas.operaciones_financieras o left join finanzas.transacciones_pago t using (cod_operacion) left join finanzas.pagos_proveedor pp using (cod_operacion)
          left join finanzas.otros_movimientos_financieros om using (cod_operacion) left join finanzas.cuentas_bancarias cb using (cod_cuenta_bancaria) order by o.fecha desc, o.cod_operacion desc`,
        sql`select cod_cuenta_bancaria cod, banco || ' · ' || nombre_identificador nombre from finanzas.cuentas_bancarias where estado = 'ACTIVA' order by 2`
      ]);
      // Órdenes con unidades recibidas conformes que aún no se facturan
      out.ocFacturables = ordenes.filter((o) => o.lineas.some((l) => l.recibido - l.facturado > 0));
      out.facturas = facturas.map((f) => ({ cod: f.cod_factura_proveedor, numero: f.numero, ruc: f.ruc, proveedor: f.razon_social, orden: f.cod_orden,
        emision: fecha(f.fecha_emision), vence: fecha(f.fecha_vencimiento), subtotal: num(f.subtotal), igv: num(f.impuestos), total: num(f.total),
        estado: { REGISTRADA: "Registrada", OBSERVADA: "Observada", VALIDADA: "Validada", RECHAZADA: "Rechazada" }[f.estado], estadoCod: f.estado,
        diferencias: f.diferencias, motivoRechazo: f.motivo_rechazo, lineas: (f.lineas || []).map((l) => ({ ...l, precio: num(l.precio), precioOC: num(l.precioOC), cant: num(l.cant) })) }));
      out.cxp = cxp.map((c) => ({ cod: c.cod_cuenta_pagar, factura: c.cod_factura_proveedor, numero: c.numero, proveedor: c.razon_social, orden: c.cod_orden,
        importe: num(c.importe), saldo: num(c.saldo_pendiente), vence: fecha(c.vencimiento), venceISO: c.vencimiento,
        estado: { PENDIENTE: "Pendiente", PARCIALMENTE_PAGADA: "Parcialmente pagada", PAGADA: "Pagada" }[c.estado], estadoCod: c.estado,
        pagos: (c.pagos || []).map((p) => ({ ...p, fecha: fechaHora(p.fecha), importe: num(p.importe) })) }));
      const TIPOS = { TRANSACCION_PAGO: "Cobro de pedido", PAGO_PROVEEDOR: "Pago a proveedor", ABONO_REEMBOLSO: "Reembolso", OTRO: "Otro movimiento" };
      out.operaciones = ops.map((o) => ({ cod: o.cod_operacion, fecha: fecha(o.fecha), tipo: TIPOS[o.tipo_operacion] || o.tipo_operacion, tipoCod: o.tipo_operacion, sentido: o.sentido,
        importe: num(o.importe), metodo: o.metodo, ref: o.referencia, cuenta: o.cuenta || "—",
        detalle: o.cod_pedido ? "Pedido " + o.cod_pedido : o.cod_cuenta_pagar ? "Cuenta por pagar " + o.cod_cuenta_pagar : o.concepto ? `${o.categoria} · ${o.concepto}` : "" }));
      out.cuentasBancarias = cuentas;
    }
    })(),
    (async () => {
    if (puede("m5") || puede("m1")) {
      out.tickets = (await sql`select t.*, c.nombre_razon_social cliente,
          (select json_agg(json_build_object('fecha', s.fecha, 'comentario', s.comentario, 'estado', s.estado_nuevo, 'accion', s.accion, 'usuario', us.nombres || ' ' || us.apellidos) order by s.num_seguimiento)
           from crm.seguimientos_ticket s left join seguridad.usuarios us using (cod_usuario) where s.cod_ticket = t.cod_ticket) seg,
          (select us.cod_usuario || '|' || us.nombres || ' ' || us.apellidos from crm.asignaciones_ticket a join seguridad.usuarios us using (cod_usuario) where a.cod_ticket = t.cod_ticket order by a.num_asignacion desc limit 1) asignado
        from crm.tickets t join crm.clientes c using (cod_cliente) order by t.fecha_creacion desc`)
        .map((t) => ({ cod: t.cod_ticket, cliente: t.cliente, cod_cliente: t.cod_cliente, pedido: t.cod_pedido || "—", asunto: t.asunto, descripcion: t.descripcion,
          prioridad: etq(t.prioridad), estado: etq(t.estado), estadoCod: t.estado, canal: t.canal_origen, asignadoA: t.asignado ? t.asignado.split("|")[0] : null, asignado: t.asignado ? t.asignado.split("|")[1] : null, fecha: fecha(t.fecha_creacion), seguimientos: (t.seg || []).map((s) => ({ ...s, fecha: fechaHora(s.fecha), estado: etq(s.estado) })) }));
    }
    })(),
    (async () => {
    if (puede("admin")) {
      out.usuarios = (await sql`select u.*, coalesce((select r.nombre from seguridad.usuario_roles ur join seguridad.roles r using (cod_rol) where ur.cod_usuario = u.cod_usuario order by ur.fecha_asignacion limit 1), 'Sin rol') rol
        from seguridad.usuarios u order by cod_usuario`).map((x) => ({ id: x.cod_usuario, nombre: `${x.nombres} ${x.apellidos}`, correo: x.correo, rol: x.rol, estado: etq(x.estado) }));
      out.roles = await sql`select cod_rol, nombre from seguridad.roles where estado = 'ACTIVO' order by nombre`;
    }
    })(),
    (async () => {
    if (puede("priv") || puede("admin")) {
      out.auditoria = (await sql`select a.fecha_hora, a.modulo, a.accion, a.entidad, a.id_registro, coalesce(u.nombres || ' ' || u.apellidos, '-') usuario
        from seguridad.auditoria a left join seguridad.usuarios u using (cod_usuario) order by a.cod_auditoria desc limit 25`)
        .map((a) => ({ fecha: fechaHora(a.fecha_hora), usuario: a.usuario, accion: a.accion, entidad: `${a.entidad}${a.id_registro ? " · " + a.id_registro : ""}` }));
    }
    })(),
    (async () => { Object.assign(out, await cargarMaestros(u)); })(),
    (async () => { Object.assign(out, await cargarExtra(u, ctx)); })(),
  ]);
  return out;
}

/* ================= MANTENIMIENTOS (datos maestros) ================= */
// Los nombres de tablas y columnas salen de la definición fija de MAESTROS, nunca de la petición.
const camposBD = (d) => d.campos.filter((c) => !c.virtual);
function selectMaestro(d) {
  const cols = [d.pk, ...(d.estado ? [d.estado.campo] : []), ...(d.estado?.motivo ? [d.estado.motivo] : []), ...camposBD(d).map((c) => c.k)]
    .filter((c, i, a) => a.indexOf(c) === i)
    .map((c) => {
      const f = d.campos.find((x) => x.k === c);
      if (f && f.t === "datetime") return `to_char(${c}, 'YYYY-MM-DD"T"HH24:MI') ${c}`;
      if (f && f.t === "date") return `to_char(${c}, 'YYYY-MM-DD') ${c}`;
      return c;
    });
  if (d.tabla === "seguridad.usuarios") cols.push(`(select r.nombre from seguridad.usuario_roles ur join seguridad.roles r using (cod_rol) where ur.cod_usuario = t.cod_usuario order by ur.fecha_asignacion limit 1) rol`);
  return `select ${cols.join(", ")} from ${d.tabla} t`;
}
const MASCARAS = { doc: (v) => v ? String(v).slice(0, 1) + "X".repeat(Math.max(String(v).length - 1, 0)) : v, correo: maskMail, tel: maskTel };
function filaMaestro(d, r, enmascarar) {
  const o = { id: r[d.pk] };
  for (const c of d.campos) {
    let v = r[c.k];
    if (v != null && ["money", "number"].includes(c.t)) v = Number(v);
    if (enmascarar && c.mascara && v) v = MASCARAS[c.mascara](v);
    o[c.k] = v ?? null;
  }
  if (d.estado) { o._estado = r[d.estado.campo]; if (d.estado.motivo) o._motivo = r[d.estado.motivo]; }
  return o;
}
async function cargarMaestros(u) {
  const visibles = Object.entries(MAESTROS).filter(([, d]) => u.modulos.includes(d.modulo));
  if (!visibles.length) return {};
  const defs = {}, maestros = {}, refs = {};
  const necesarias = new Set();
  await Promise.all(visibles.map(async ([nombre, d]) => {
    const { tabla, ...pub } = d; defs[nombre] = pub;
    d.campos.filter((c) => c.t === "ref").forEach((c) => necesarias.add(c.ref));
    const filas = await sql.unsafe(`${selectMaestro(d)} order by ${d.orden || d.pk}`);
    maestros[nombre] = filas.map((r) => filaMaestro(d, r, d.sensible));
  }));
  await Promise.all([...necesarias].map(async (r) => { refs[r] = (await sql.unsafe(REFERENCIAS[r])).map((x) => [x.id, x.etq]); }));
  return { maestrosDef: defs, maestros, refs };
}
function validarMaestro(d, b, creando) {
  const fila = {};
  for (const c of d.campos) {
    if (c.soloLectura || (!creando && c.soloCrear)) continue;
    let v = b[c.k];
    if (typeof v === "string") v = v.trim();
    if (c.mayus && typeof v === "string") v = v.toUpperCase();
    if (c.t === "bool") v = !!v;
    if (v === "" || v === undefined) v = null;
    if (v == null) { if (c.req) throw new HttpError(400, `${c.l}: es obligatorio.`); fila[c.k] = null; continue; }
    if (["money", "number"].includes(c.t)) {
      v = Number(v); if (!Number.isFinite(v)) throw new HttpError(400, `${c.l}: debe ser un número.`);
      if (c.min != null && v < c.min) throw new HttpError(400, `${c.l}: debe ser mayor o igual a ${c.min}.`);
    }
    if (c.max && String(v).length > c.max) throw new HttpError(400, `${c.l}: máximo ${c.max} caracteres.`);
    if (c.t === "email" && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v)) throw new HttpError(400, `${c.l}: correo no válido.`);
    if (c.patron && !new RegExp(c.patron).test(v)) throw new HttpError(400, `${c.l}: ${c.msg}`);
    if (c.patronPor) { const p = c.patronPor[b[c.patronPor.campo]]; if (p && !new RegExp(p[0]).test(v)) throw new HttpError(400, `${c.l}: ${p[1]}`); }
    if (c.despuesDe && b[c.despuesDe] && String(v) <= String(b[c.despuesDe])) throw new HttpError(400, `${c.l}: debe ser posterior a ${d.campos.find((x) => x.k === c.despuesDe).l.toLowerCase()}.`);
    fila[c.k] = v;
  }
  return fila;
}
const defMaestro = (u, ent) => {
  const d = MAESTROS[ent]; if (!d) throw new HttpError(404, "Mantenimiento no encontrado.");
  exigir(u, d.modulo); return d;
};
R["POST /maestros/:ent"] = async (u, b, { ent }) => {
  const d = defMaestro(u, ent);
  const fila = validarMaestro(d, b, true);
  const virtuales = Object.fromEntries(d.campos.filter((c) => c.virtual).map((c) => [c.k, fila[c.k]]));
  for (const k of Object.keys(virtuales)) delete fila[k];
  return sql.begin(async (tx) => {
    const id = d.pkManual ? fila[d.pk] : await siguiente(tx, d.tabla, d.pk, d.prefijo, d.ancho || 4);
    fila[d.pk] = id;
    await tx`insert into ${tx(d.tabla)} ${tx(fila)}`;
    if (ent === "productos") await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select ${id}, cod_almacen, 0 from inventario.almacenes on conflict do nothing`;
    if (ent === "almacenes") await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select cod_producto, ${id}, 0 from inventario.productos on conflict do nothing`;
    if (ent === "usuarios") {
      const [r] = await tx`select cod_rol from seguridad.roles where nombre = ${virtuales.rol}`;
      if (!r) throw new HttpError(400, "El rol no existe.");
      await tx`insert into seguridad.usuario_roles (cod_usuario, cod_rol) values (${id}, ${r.cod_rol})`;
      await tx`insert into seguridad.credenciales (cod_usuario, hash_clave) values (${id}, ${await bcrypt.hash(virtuales.clave, 10)})`;
    }
    await auditar(tx, u, d.modulo, `Registró ${d.singular}`, d.tabla.split(".")[1], id);
    return { id };
  });
};
R["POST /maestros/:ent/:id"] = async (u, b, { ent, id }) => {
  const d = defMaestro(u, ent);
  if (d.sinEdicion) throw new HttpError(400, `Los registros de ${d.titulo.toLowerCase()} no se editan: registra uno nuevo.`);
  const fila = validarMaestro(d, b, false);
  const rol = fila.rol; for (const c of d.campos) if (c.virtual) delete fila[c.k];
  return sql.begin(async (tx) => {
    const r = await tx`update ${tx(d.tabla)} set ${tx(fila)} where ${tx(d.pk)} = ${id} returning ${tx(d.pk)}`;
    if (!r.length) throw new HttpError(404, "El registro no existe.");
    if (ent === "usuarios" && rol) {
      const [x] = await tx`select cod_rol from seguridad.roles where nombre = ${rol}`;
      await tx`delete from seguridad.usuario_roles where cod_usuario = ${id}`;
      await tx`insert into seguridad.usuario_roles (cod_usuario, cod_rol) values (${id}, ${x.cod_rol})`;
    }
    await auditar(tx, u, d.modulo, `Actualizó ${d.singular}`, d.tabla.split(".")[1], id, { campos: Object.keys(fila) });
    return { id };
  });
};
R["POST /maestros/:ent/:id/estado"] = async (u, b, { ent, id }) => {
  const d = defMaestro(u, ent), e = d.estado;
  if (!e) throw new HttpError(400, "Este registro no tiene estado.");
  const activar = !!b.activar, motivo = String(b.motivo || "").trim();
  if (!activar && (e.motivo || e.pideMotivo) && motivo.length < 3) throw new HttpError(400, "Indica el motivo.");
  if (ent === "usuarios" && id === u.sub && !activar) throw new HttpError(400, "No puedes desactivar tu propia cuenta.");
  const cambios = { [e.campo]: activar ? e.activo : e.inactivo };
  if (e.motivo) cambios[e.motivo] = activar ? null : motivo;
  if (e.fecha) cambios[e.fecha] = activar ? null : new Date();
  return sql.begin(async (tx) => {
    const r = await tx`update ${tx(d.tabla)} set ${tx(cambios)} where ${tx(d.pk)} = ${id} returning ${tx(d.pk)}`;
    if (!r.length) throw new HttpError(404, "El registro no existe.");
    const verbo = activar ? (e.verboActivar || "Activó") : (e.verboInactivar || "Desactivó");
    await auditar(tx, u, d.modulo, `${verbo.replace(/r$/, "ó")} ${d.singular}${motivo ? ": " + motivo : ""}`, d.tabla.split(".")[1], id);
    return { id };
  });
};
// Ficha completa de un registro con datos personales: queda auditada (RNF-054)
R["POST /maestros/:ent/:id/ficha"] = async (u, b, { ent, id }) => {
  const d = defMaestro(u, ent);
  const [r] = await sql.unsafe(`${selectMaestro(d)} where t.${d.pk} = $1`, [id]);
  if (!r) throw new HttpError(404, "El registro no existe.");
  if (d.sensible) await auditar(sql, u, d.modulo, "Abrió ficha completa para edición", d.tabla.split(".")[1], id);
  return filaMaestro(d, r, false);
};

/* ================= ESCRITURA ================= */


// M1 · Crear pedido en borrador
R["POST /pedidos"] = async (u, b) => {
  exigir(u, "m1");
  const lineas = (b.lineas || []).filter((l) => l.cod && +l.cant > 0);
  if (!lineas.length) throw new HttpError(400, "Agrega al menos un producto.");
  return sql.begin(async (tx) => {
    const cod = await siguiente(tx, "ventas.pedidos", "cod_pedido", "PED");
    const precios = await tx`select cod_producto, precio_venta from inventario.productos where cod_producto in ${tx(lineas.map((l) => l.cod))} and estado = 'ACTIVO'`;
    const det = lineas.map((l, i) => {
      const p = precios.find((x) => x.cod_producto === l.cod); if (!p) throw new HttpError(400, `El producto ${l.cod} no está activo.`);
      return { cod_pedido: cod, num_linea: i + 1, cantidad_solicitada: +l.cant, precio_unitario: num(p.precio_venta), cod_producto: l.cod };
    });
    const sub = +det.reduce((s, l) => s + l.cantidad_solicitada * l.precio_unitario, 0).toFixed(2);
    let desc = 0, cup = null;
    if (b.cupon) {
      [cup] = await tx`select * from ventas.cupones where codigo = ${String(b.cupon).toUpperCase()}`;
      if (!cup) throw new HttpError(400, "El cupón no existe.");
      desc = cup.tipo_beneficio === "PORCENTUAL" ? +(sub * num(cup.valor_beneficio) / 100).toFixed(2) : cup.tipo_beneficio === "IMPORTE_FIJO" ? Math.min(num(cup.valor_beneficio), sub) : 0;
    }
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
    await tx`insert into ventas.pedidos (cod_pedido, modalidad_entrega, canal_origen, subtotal, descuento_total, total, cod_cliente, num_direccion, cod_almacen)
             values (${cod}, ${modalidad}, 'INTERNO', ${sub}, ${desc}, ${+(sub - desc).toFixed(2)}, ${b.cod_cliente}, ${numDir}, ${ALMACEN_VENTAS})`;
    await tx`insert into ventas.detalle_pedido ${tx(det)}`;
    if (cup) await tx`insert into ventas.pedido_cupon (cod_pedido, codigo, monto_descuento) values (${cod}, ${cup.codigo}, ${desc})`;
    await auditar(tx, u, "ventas", "Creó pedido en borrador", "pedidos", cod, { total: sub - desc });
    return { cod };
  });
};

// M1 · Enviar a pago, confirmar (reserva stock) o cancelar
R["POST /pedidos/:cod/accion"] = async (u, b, { cod }) => {
  exigir(u, "m1");
  return sql.begin(async (tx) => {
    const [p] = await tx`select * from ventas.pedidos where cod_pedido = ${cod} for update`;
    if (!p) throw new HttpError(404, "El pedido no existe.");
    if (b.accion === "enviar_pago") {
      if (p.estado_pedido !== "BORRADOR") throw new HttpError(400, "Solo un pedido en borrador se envía a pago.");
      if (p.modalidad_entrega === "DOMICILIO" && !p.num_direccion) throw new HttpError(400, "Registra la dirección de entrega antes de enviar a pago.");
      await tx`update ventas.pedidos set estado_pedido = 'PENDIENTE_PAGO' where cod_pedido = ${cod}`;
      await auditar(tx, u, "ventas", "Envió pedido a pago", "pedidos", cod);
    } else if (b.accion === "confirmar") {
      await tx`update ventas.pedidos set estado_pedido = 'CONFIRMADO' where cod_pedido = ${cod}`; // el trigger exige pago aprobado y cliente no bloqueado
      const det = await tx`select d.*, coalesce(e.stock_disponible, 0) disp from ventas.detalle_pedido d
                           left join inventario.existencias e on e.cod_producto = d.cod_producto and e.cod_almacen = ${p.cod_almacen} where d.cod_pedido = ${cod}`;
      for (const l of det) {
        if (l.disp < l.cantidad_solicitada) throw new HttpError(409, `Stock insuficiente de ${l.cod_producto}: disponible ${l.disp}, pedido ${l.cantidad_solicitada}.`);
        await tx`insert into inventario.reservas (cod_reserva, tipo, cantidad, cod_producto, cod_almacen, cod_pedido, num_linea)
                 values (${`RES-${cod}-${l.num_linea}`}, 'CONFIRMADA', ${l.cantidad_solicitada}, ${l.cod_producto}, ${p.cod_almacen}, ${cod}, ${l.num_linea})
                 on conflict (cod_reserva) do nothing`;
      }
      await auditar(tx, u, "ventas", "Confirmó pedido y reservó stock", "pedidos", cod);
    } else if (b.accion === "cancelar") {
      const motivo = String(b.motivo || "").trim(); if (motivo.length < 3) throw new HttpError(400, "Indica el motivo de la cancelación.");
      await tx`update ventas.pedidos set estado_pedido = 'CANCELADO', fecha_cancelacion = now(), motivo_cancelacion = ${motivo} where cod_pedido = ${cod}`;
      await tx`update inventario.reservas set estado = 'LIBERADA' where cod_pedido = ${cod} and estado = 'VIGENTE'`;
      await tx`update ventas.pedido_cupon set estado_uso = 'ANULADO' where cod_pedido = ${cod} and estado_uso <> 'ANULADO'`;
      await auditar(tx, u, "ventas", "Canceló pedido", "pedidos", cod, { motivo });
    } else throw new HttpError(400, "Acción no válida.");
    return { ok: true };
  });
};

// M2 · Embalaje y despacho (el trigger genera las salidas del kárdex y consume las reservas)
R["POST /pedidos/:cod/embalar"] = async (u, b, { cod }) => {
  exigir(u, "m2");
  return sql.begin(async (tx) => {
    const r = await tx`update ventas.pedidos set estado_pedido = 'EMBALADO', fecha_embalaje = now() where cod_pedido = ${cod} and estado_pedido in ('CONFIRMADO', 'EN_PREPARACION') returning cod_pedido`;
    if (!r.length) throw new HttpError(400, "Solo se embalan pedidos confirmados o en preparación.");
    await auditar(tx, u, "inventario", "Confirmó embalaje", "pedidos", cod);
    return { ok: true };
  });
};
R["POST /despachos"] = async (u, b) => {
  exigir(u, "m2");
  return sql.begin(async (tx) => {
    const cod = await siguiente(tx, "inventario.despachos", "cod_despacho", "DES");
    await tx`insert into inventario.despachos (cod_despacho, transportista, referencia_seguimiento, cod_pedido) values (${cod}, ${b.transportista}, ${b.guia}, ${b.pedido})`;
    await auditar(tx, u, "inventario", "Registró despacho", "despachos", cod, { pedido: b.pedido });
    return { cod };
  });
};

// M3 · Orden de compra desde solicitudes y decisión de aprobación
R["POST /ordenes"] = async (u, b) => {
  exigir(u, "m3");
  const lineas = (b.lineas || []).filter((l) => +l.cant > 0);
  if (!lineas.length) throw new HttpError(400, "La orden necesita al menos una línea.");
  return sql.begin(async (tx) => {
    const cod = await siguiente(tx, "compras.ordenes_compra", "cod_orden", "OC");
    const [of] = await tx`select cond_pago from compras.ofertas_proveedor where ruc = ${b.ruc} limit 1`;
    await tx`insert into compras.ordenes_compra (cod_orden, entrega_prevista, cond_pago, importe_total, estado, ruc, cod_almacen)
             values (${cod}, ${b.entrega}, ${of ? of.cond_pago : "Contado"}, 0, 'BORRADOR', ${b.ruc}, ${b.almacen})`;
    await tx`insert into compras.lineas_compra ${tx(lineas.map((l, i) => ({ cod_orden: cod, num_linea: i + 1, cantidad: +l.cant, precio_unitario: +l.precio, cod_producto: l.prod, cod_oferta: l.oferta || null })))}`;
    // RF-048: la orden atiende las solicitudes de reposición de las que salió (asignaciones)
    for (const [i, l] of lineas.entries()) {
      if (!l.sol) continue;
      const [s] = await tx`select cantidad_solicitada - cantidad_comprometida libre from compras.solicitudes_reposicion where cod_solicitud = ${l.sol} and estado <> 'DESCARTADA'`;
      const cant = s ? Math.min(+l.cant, s.libre) : 0;
      if (cant > 0) await tx`insert into compras.asignaciones_reposicion (cod_orden, num_linea_compra, cod_solicitud, cantidad_comprometida) values (${cod}, ${i + 1}, ${l.sol}, ${cant})`;
    }
    const [{ importe_total }] = await tx`select importe_total from compras.ordenes_compra where cod_orden = ${cod}`;
    if (b.borrador) { // RF-049: la orden queda en borrador para revisarla y modificarla antes de confirmarla
      await auditar(tx, u, "compras", "Guardó orden de compra en borrador", "ordenes_compra", cod, { total: num(importe_total) });
      return { cod, estado: "Borrador", total: num(importe_total) };
    }
    const [um] = await tx`select importe from compras.umbrales_aprobacion where fecha_vigencia <= current_date order by fecha_vigencia desc limit 1`;
    const estado = um && num(importe_total) >= num(um.importe) ? "PENDIENTE_APROBACION" : "LISTA_ENVIO";
    await tx`update compras.ordenes_compra set estado = ${estado} where cod_orden = ${cod}`;
    await auditar(tx, u, "compras", "Confirmó orden de compra", "ordenes_compra", cod, { total: num(importe_total), estado });
    return { cod, estado: etq(estado), total: num(importe_total) };
  });
};
R["POST /ordenes/:cod/decision"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  if (!["APROBADA", "RECHAZADA"].includes(b.resultado)) throw new HttpError(400, "Elige el resultado.");
  if (b.resultado === "RECHAZADA" && !String(b.motivo || "").trim()) throw new HttpError(400, "Explica el motivo del rechazo.");
  return sql.begin(async (tx) => {
    const dec = await siguiente(tx, "compras.decisiones_aprobacion", "cod_decision", "DEC");
    await tx`insert into compras.decisiones_aprobacion (cod_decision, resultado, motivo, cod_orden, cod_usuario) values (${dec}, ${b.resultado}, ${b.motivo || null}, ${cod}, ${u.sub})`;
    await auditar(tx, u, "compras", "Resolvió orden: " + b.resultado, "ordenes_compra", cod);
    return { ok: true };
  });
};

// M3 · Envío, recepción, cierre y cancelación de la orden (RF-054 a RF-057)
R["POST /ordenes/:cod/enviar"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  const ref = String(b.referencia || "").trim(); if (ref.length < 3) throw new HttpError(400, "Indica cómo se envió la orden (correo, portal, etc.).");
  return sql.begin(async (tx) => {
    const r = await tx`update compras.ordenes_compra set estado = 'ENVIADA', fecha_envio = now(), referencia_envio = ${ref} where cod_orden = ${cod} and estado = 'LISTA_ENVIO' returning cod_orden`;
    if (!r.length) throw new HttpError(400, "Solo se envía una orden lista para envío.");
    await auditar(tx, u, "compras", "Registró envío de la orden", "ordenes_compra", cod, { ref });
    return { ok: true };
  });
};
R["POST /ordenes/:cod/recepcion"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  const lineas = (b.lineas || []).map((l) => ({ linea: +l.linea, conforme: +l.conforme || 0, defectuosa: +l.defectuosa || 0, incidencia: String(l.incidencia || "").trim() }))
    .filter((l) => l.conforme + l.defectuosa > 0);
  if (!lineas.length) throw new HttpError(400, "Registra al menos una cantidad recibida.");
  return sql.begin(async (tx) => {
    const [o] = await tx`select * from compras.ordenes_compra where cod_orden = ${cod} for update`;
    if (!o || !["ENVIADA", "PARCIALMENTE_RECIBIDA"].includes(o.estado)) throw new HttpError(400, "Solo se recibe mercadería de una orden enviada.");
    const lc = await tx`select num_linea, cod_producto, cantidad, cantidad_recibida_conforme from compras.lineas_compra where cod_orden = ${cod}`;
    const rec = await siguiente(tx, "compras.recepciones_compra", "cod_recepcion", "REC");
    await tx`insert into compras.recepciones_compra (cod_recepcion, cod_orden) values (${rec}, ${cod})`;
    let n = 0;
    for (const l of lineas) {
      const x = lc.find((y) => y.num_linea === l.linea); if (!x) throw new HttpError(400, `La línea ${l.linea} no existe.`);
      if (l.conforme > x.cantidad - x.cantidad_recibida_conforme) throw new HttpError(400, `Línea ${l.linea}: solo quedan ${x.cantidad - x.cantidad_recibida_conforme} unidades por recibir conformes.`);
      if (l.defectuosa > 0 && l.incidencia.length < 5) throw new HttpError(400, `Línea ${l.linea}: describe la incidencia de las unidades defectuosas.`);
      n++;
      await tx`insert into compras.detalle_recepcion_compra (cod_recepcion, num_linea, cantidad_recibida, cantidad_conforme, cantidad_defectuosa, cod_orden, num_linea_compra)
               values (${rec}, ${n}, ${l.conforme + l.defectuosa}, ${l.conforme}, ${l.defectuosa}, ${cod}, ${l.linea})`;
      if (l.conforme > 0) { // entrada al kárdex: solo las unidades conformes
        await tx`insert into inventario.existencias (cod_producto, cod_almacen, stock_fisico) select ${x.cod_producto}, ${o.cod_almacen}, 0 where not exists (select 1 from inventario.existencias where cod_producto = ${x.cod_producto} and cod_almacen = ${o.cod_almacen})`;
        await tx`insert into inventario.movimientos_inventario (cod_movimiento, tipo, cantidad, motivo, referencia, origen, cod_producto, cod_almacen, cod_recepcion_compra, num_linea_recepcion)
                 values ('MOV-A' || lpad(nextval('inventario.seq_movimientos')::text, 8, '0'), 'ENTRADA', ${l.conforme}, ${"Recepción de la orden " + cod}, ${rec}, 'COMPRA', ${x.cod_producto}, ${o.cod_almacen}, ${rec}, ${n})`;
      }
      if (l.defectuosa > 0) {
        const inc = await siguiente(tx, "compras.incidencias_recepcion", "cod_incidencia", "INC");
        await tx`insert into compras.incidencias_recepcion (cod_incidencia, descripcion, cod_recepcion, num_linea_recepcion) values (${inc}, ${l.incidencia}, ${rec}, ${n})`;
      }
    }
    const [e] = await tx`select estado from compras.ordenes_compra where cod_orden = ${cod}`;
    await auditar(tx, u, "compras", "Registró recepción de mercadería", "recepciones_compra", rec, { orden: cod });
    return { cod: rec, estado: etq(e.estado) };
  });
};
R["POST /ordenes/:cod/cerrar"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  return sql.begin(async (tx) => {
    const r = await tx`update compras.ordenes_compra set estado = 'CERRADA' where cod_orden = ${cod} and estado in ('RECIBIDA', 'PARCIALMENTE_RECIBIDA') returning cod_orden`;
    if (!r.length) throw new HttpError(400, "Solo se cierra una orden recibida total o parcialmente.");
    await auditar(tx, u, "compras", "Cerró orden de compra" + (b.motivo ? ": " + b.motivo : ""), "ordenes_compra", cod);
    return { ok: true };
  });
};
R["POST /ordenes/:cod/cancelar"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  const motivo = String(b.motivo || "").trim(); if (motivo.length < 3) throw new HttpError(400, "Indica el motivo de la cancelación.");
  return sql.begin(async (tx) => {
    const [o] = await tx`select estado, (select coalesce(sum(cantidad_recibida_conforme), 0) from compras.lineas_compra where cod_orden = ${cod}) rec from compras.ordenes_compra where cod_orden = ${cod} for update`;
    if (!o || !["BORRADOR", "PENDIENTE_APROBACION", "LISTA_ENVIO", "ENVIADA", "RECHAZADA"].includes(o.estado) || o.rec > 0) throw new HttpError(400, "Solo se cancela una orden sin mercadería recibida.");
    const sols = await tx`delete from compras.asignaciones_reposicion where cod_orden = ${cod} returning cod_solicitud`;
    await tx`update compras.ordenes_compra set estado = 'CANCELADA', fecha_cancelacion = now(), motivo_cancelacion = ${motivo} where cod_orden = ${cod}`;
    await auditar(tx, u, "compras", "Canceló orden de compra: " + motivo, "ordenes_compra", cod, { solicitudesLiberadas: sols.map((s) => s.cod_solicitud) });
    return { ok: true };
  });
};
// RF-037 y RF-058 · Solicitudes de reposición
R["POST /solicitudes"] = async (u, b) => {
  if (!u.modulos.includes("m3") && !u.modulos.includes("m2")) throw new HttpError(403, "Tu rol no tiene permiso para esta acción.");
  const cant = parseInt(b.cantidad, 10), motivo = String(b.motivo || "").trim();
  if (!(cant > 0)) throw new HttpError(400, "La cantidad debe ser mayor que cero.");
  if (motivo.length < 5) throw new HttpError(400, "Explica el motivo de la solicitud.");
  return sql.begin(async (tx) => {
    const cod = await siguiente(tx, "compras.solicitudes_reposicion", "cod_solicitud", "SOL");
    await tx`insert into compras.solicitudes_reposicion (cod_solicitud, motivo, cantidad_solicitada, cod_producto, cod_almacen) values (${cod}, ${"Manual: " + motivo}, ${cant}, ${b.producto}, ${b.almacen})`;
    await auditar(tx, u, "compras", "Registró solicitud de reposición", "solicitudes_reposicion", cod);
    return { cod };
  });
};
R["POST /solicitudes/:cod/descartar"] = async (u, b, { cod }) => {
  exigir(u, "m3");
  const motivo = String(b.motivo || "").trim(); if (motivo.length < 3) throw new HttpError(400, "Indica el motivo del descarte.");
  return sql.begin(async (tx) => {
    const r = await tx`update compras.solicitudes_reposicion set estado = 'DESCARTADA', motivo_descarte = ${motivo} where cod_solicitud = ${cod} returning cod_solicitud`;
    if (!r.length) throw new HttpError(404, "La solicitud no existe.");
    await auditar(tx, u, "compras", "Descartó solicitud: " + motivo, "solicitudes_reposicion", cod);
    return { ok: true };
  });
};

// M4 · Facturas de proveedor, cuentas por pagar y pagos (RF-071 a RF-078)
const r2 = (n) => Math.round(n * 100) / 100;
async function generarCxP(tx, u, fac) {
  const [f] = await tx`select total, fecha_vencimiento from finanzas.facturas_proveedor where cod_factura_proveedor = ${fac}`;
  const cxp = await siguiente(tx, "finanzas.cuentas_por_pagar", "cod_cuenta_pagar", "CXP");
  await tx`insert into finanzas.cuentas_por_pagar (cod_cuenta_pagar, importe, vencimiento, saldo_pendiente, cod_factura_proveedor) values (${cxp}, ${f.total}, ${f.fecha_vencimiento}, ${f.total}, ${fac})`;
  await auditar(tx, u, "finanzas", "Generó cuenta por pagar", "cuentas_por_pagar", cxp, { factura: fac });
  return cxp;
}
R["POST /facturas"] = async (u, b) => {
  exigir(u, "m4");
  const numero = String(b.numero || "").trim().toUpperCase();
  if (!/^[A-Z0-9]{4}-\d{1,8}$/.test(numero)) throw new HttpError(400, "El número de factura tiene la forma F001-00001234.");
  if (!b.emision || !b.vencimiento || b.vencimiento < b.emision) throw new HttpError(400, "El vencimiento debe ser igual o posterior a la emisión.");
  const lineas = (b.lineas || []).map((l) => ({ linea: +l.linea, cant: +l.cant || 0, precio: r2(+l.precio || 0) })).filter((l) => l.cant > 0);
  if (!lineas.length) throw new HttpError(400, "La factura necesita al menos una línea.");
  return sql.begin(async (tx) => {
    const [o] = await tx`select ruc from compras.ordenes_compra where cod_orden = ${b.orden}`;
    if (!o) throw new HttpError(404, "La orden no existe.");
    const sub = r2(lineas.reduce((s, l) => s + l.cant * l.precio, 0)), igv = r2(sub * 0.18);
    const cod = await siguiente(tx, "finanzas.facturas_proveedor", "cod_factura_proveedor", "FAC");
    await tx`insert into finanzas.facturas_proveedor (cod_factura_proveedor, numero, fecha_emision, fecha_vencimiento, subtotal, impuestos, total, ruc, cod_orden)
             values (${cod}, ${numero}, ${b.emision}, ${b.vencimiento}, ${sub}, ${igv}, ${r2(sub + igv)}, ${o.ruc}, ${b.orden})`;
    for (const [i, l] of lineas.entries())
      await tx`insert into finanzas.detalle_factura (cod_factura_proveedor, num_linea, cantidad, precio, cod_orden, num_linea_compra) values (${cod}, ${i + 1}, ${l.cant}, ${l.precio}, ${b.orden}, ${l.linea})`;
    await auditar(tx, u, "finanzas", "Registró factura de proveedor " + numero, "facturas_proveedor", cod, { orden: b.orden, total: r2(sub + igv) });
    return { cod };
  });
};
// RF-072 · Conciliación de tres vías: factura ↔ orden (precio) ↔ recepción (cantidad)
R["POST /facturas/:cod/conciliar"] = async (u, b, { cod }) => {
  exigir(u, "m4");
  return sql.begin(async (tx) => {
    const [f] = await tx`select * from finanzas.facturas_proveedor where cod_factura_proveedor = ${cod} for update`;
    if (!f || f.estado !== "REGISTRADA") throw new HttpError(400, "Solo se concilia una factura registrada.");
    const det = await tx`select d.num_linea, d.cantidad, d.precio, l.precio_unitario, l.cantidad_recibida_conforme, l.cod_producto, l.num_linea linea_oc
      from finanzas.detalle_factura d join compras.lineas_compra l on l.cod_orden = d.cod_orden and l.num_linea = d.num_linea_compra where d.cod_factura_proveedor = ${cod}`;
    const dif = [];
    for (const d of det) {
      if (num(d.precio) !== num(d.precio_unitario)) dif.push(`Línea ${d.linea_oc} (${d.cod_producto}): precio facturado S/ ${num(d.precio).toFixed(2)} y en la orden S/ ${num(d.precio_unitario).toFixed(2)}`);
      if (num(d.cantidad) > d.cantidad_recibida_conforme) dif.push(`Línea ${d.linea_oc} (${d.cod_producto}): se factura ${num(d.cantidad)} y se recibió conforme ${d.cantidad_recibida_conforme}`);
    }
    let cxp = null;
    if (dif.length) await tx`update finanzas.facturas_proveedor set estado = 'OBSERVADA', diferencias = ${dif.join("\n")} where cod_factura_proveedor = ${cod}`;
    else { await tx`update finanzas.facturas_proveedor set estado = 'VALIDADA', diferencias = null where cod_factura_proveedor = ${cod}`; cxp = await generarCxP(tx, u, cod); }
    await auditar(tx, u, "finanzas", dif.length ? "Factura observada en conciliación" : "Factura validada en conciliación", "facturas_proveedor", cod, { diferencias: dif.length });
    return { estado: dif.length ? "Observada" : "Validada", diferencias: dif, cxp };
  });
};
R["POST /facturas/:cod/resolver"] = async (u, b, { cod }) => {
  exigir(u, "m4");
  const motivo = String(b.motivo || "").trim(); if (motivo.length < 5) throw new HttpError(400, "Explica la resolución.");
  return sql.begin(async (tx) => {
    const [f] = await tx`select estado from finanzas.facturas_proveedor where cod_factura_proveedor = ${cod} for update`;
    if (!f || f.estado !== "OBSERVADA") throw new HttpError(400, "Solo se resuelve una factura observada.");
    let cxp = null;
    if (b.aceptar) { await tx`update finanzas.facturas_proveedor set estado = 'VALIDADA' where cod_factura_proveedor = ${cod}`; cxp = await generarCxP(tx, u, cod); }
    else {
      // El trigger de detalle cuenta todas las líneas facturadas; se quitan las de la factura rechazada
      // para que el proveedor pueda emitir la factura corregida. La cabecera conserva total, diferencias y motivo.
      await tx`update finanzas.facturas_proveedor set estado = 'RECHAZADA', motivo_rechazo = ${motivo} where cod_factura_proveedor = ${cod}`;
      await tx`delete from finanzas.detalle_factura where cod_factura_proveedor = ${cod}`;
    }
    await auditar(tx, u, "finanzas", `${b.aceptar ? "Aceptó" : "Rechazó"} factura observada: ${motivo}`, "facturas_proveedor", cod);
    return { cxp };
  });
};
R["POST /cxp/:cod/pagar"] = async (u, b, { cod }) => {
  exigir(u, "m4");
  const imp = r2(+b.importe || 0); if (!(imp > 0)) throw new HttpError(400, "El importe debe ser mayor que cero.");
  if (String(b.ref || "").trim().length < 4) throw new HttpError(400, "Indica la referencia de la transferencia u operación.");
  return sql.begin(async (tx) => {
    const [c] = await tx`select saldo_pendiente from finanzas.cuentas_por_pagar where cod_cuenta_pagar = ${cod} for update`;
    if (!c) throw new HttpError(404, "La cuenta por pagar no existe.");
    if (imp > num(c.saldo_pendiente)) throw new HttpError(400, `El pago supera el saldo pendiente (S/ ${num(c.saldo_pendiente).toFixed(2)}).`);
    const op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
    await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
             values (${op}, now(), ${imp}, 'EGRESO', ${String(b.metodo || "TRANSFERENCIA").toUpperCase()}, ${String(b.ref).trim()}, 'PAGO_PROVEEDOR', ${b.cuenta})`;
    await tx`insert into finanzas.pagos_proveedor (cod_operacion, cod_cuenta_pagar) values (${op}, ${cod})`;
    const [x] = await tx`select estado, saldo_pendiente from finanzas.cuentas_por_pagar where cod_cuenta_pagar = ${cod}`;
    await auditar(tx, u, "finanzas", "Registró pago a proveedor", "pagos_proveedor", op, { cxp: cod, importe: imp });
    return { cod: op, estado: etq(x.estado), saldo: num(x.saldo_pendiente) };
  });
};
R["POST /movimientos"] = async (u, b) => {
  exigir(u, "m4");
  const imp = r2(+b.importe || 0); if (!(imp > 0)) throw new HttpError(400, "El importe debe ser mayor que cero.");
  if (!["INGRESO", "EGRESO"].includes(b.sentido)) throw new HttpError(400, "Elige si es ingreso o egreso.");
  if (String(b.concepto || "").trim().length < 3) throw new HttpError(400, "Escribe el concepto.");
  return sql.begin(async (tx) => {
    const op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
    await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
             values (${op}, ${b.fecha || new Date()}, ${imp}, ${b.sentido}, ${String(b.metodo || "TRANSFERENCIA").toUpperCase()}, ${b.ref || null}, 'OTRO', ${b.cuenta || null})`;
    await tx`insert into finanzas.otros_movimientos_financieros (cod_operacion, categoria, concepto, observacion) values (${op}, ${b.categoria}, ${String(b.concepto).trim()}, ${b.observacion || null})`;
    await auditar(tx, u, "finanzas", `Registró ${b.sentido === "INGRESO" ? "otro ingreso" : "otro egreso"}`, "operaciones_financieras", op, { importe: imp });
    return { cod: op };
  });
};

// M4 · Cobro, comprobante y conciliación
R["POST /pagos"] = async (u, b) => {
  exigir(u, "m4");
  return sql.begin(async (tx) => {
    const op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
    await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
             values (${op}, now(), ${+b.importe}, 'INGRESO', ${String(b.metodo || "TARJETA").toUpperCase()}, ${b.ref}, 'TRANSACCION_PAGO', ${CUENTA_RECAUDADORA})`;
    await tx`insert into finanzas.transacciones_pago (cod_operacion, canal, id_externo, estado, cod_pedido) values (${op}, 'ERP · registro manual', ${b.ref}, 'PAGADO', ${b.pedido})`;
    await auditar(tx, u, "finanzas", "Registró pago " + b.metodo, "transacciones_pago", op, { pedido: b.pedido, importe: +b.importe });
    return { cod: op };
  });
};
R["POST /comprobantes"] = async (u, b) => {
  exigir(u, "m4");
  return sql.begin(async (tx) => {
    const [p] = await tx`select total, descuento_total from ventas.pedidos where cod_pedido = ${b.pedido}`;
    if (!p) throw new HttpError(404, "El pedido no existe.");
    const tipo = b.tipo === "FACTURA" ? "FACTURA" : "BOLETA";
    const total = num(p.total), sub = +(total / 1.18).toFixed(2), igv = +(total - sub).toFixed(2);
    const cod = await siguiente(tx, "finanzas.comprobantes", "cod_comprobante", "CPE");
    const [n] = await tx`select count(*) + 1 n from finanzas.comprobantes where serie = ${b.serie}`;
    const numero = String(n.n).padStart(6, "0");
    await tx`insert into finanzas.comprobantes (cod_comprobante, tipo, serie, numero, subtotal, descuentos, impuestos, total, cod_pedido)
             values (${cod}, ${tipo}, ${b.serie}, ${numero}, ${sub}, ${num(p.descuento_total)}, ${igv}, ${total}, ${b.pedido})`;
    await auditar(tx, u, "finanzas", "Emitió comprobante", "comprobantes", cod, { pedido: b.pedido });
    return { cod, serie: b.serie, numero, tipo: etq(tipo), subtotal: sub, igv, total };
  });
};
R["POST /conciliaciones"] = async (u, b) => {
  exigir(u, "m4");
  return sql.begin(async (tx) => {
    const [m] = await tx`select m.*, i.cod_cuenta_bancaria from finanzas.movimientos_bancarios m join finanzas.importaciones_bancarias i using (cod_importacion) where cod_movimiento_bancario = ${b.mov}`;
    if (!m) throw new HttpError(404, "El movimiento no existe.");
    let op = b.op;
    if (!op) { // diferencia: se registra como otro movimiento financiero (p. ej., comisión bancaria)
      op = await siguiente(tx, "finanzas.operaciones_financieras", "cod_operacion", "OPF");
      await tx`insert into finanzas.operaciones_financieras (cod_operacion, fecha, importe, sentido, metodo, referencia, tipo_operacion, cod_cuenta_bancaria)
               values (${op}, ${m.fecha}, ${m.importe}, ${m.sentido}, 'DEBITO', ${b.motivo || m.concepto}, 'OTRO', ${m.cod_cuenta_bancaria})`;
    }
    const [o] = await tx`select importe from finanzas.operaciones_financieras where cod_operacion = ${op}`;
    const cod = await siguiente(tx, "finanzas.conciliaciones", "cod_conciliacion", "CON");
    await tx`insert into finanzas.conciliaciones (cod_conciliacion, importe_conciliado, estado, cod_movimiento_bancario, cod_operacion)
             values (${cod}, ${Math.min(num(m.importe), num(o.importe))}, 'VIGENTE', ${b.mov}, ${op})`;
    await auditar(tx, u, "finanzas", b.op ? "Concilió movimiento" : "Registró diferencia: " + (b.motivo || ""), "conciliaciones", cod, { mov: b.mov, op });
    return { cod };
  });
};
R["POST /conciliaciones/:cod/revertir"] = async (u, b, { cod }) => {
  exigir(u, "m4");
  return sql.begin(async (tx) => {
    const r = await tx`update finanzas.conciliaciones set estado = 'REVERTIDA', motivo_reversion = ${b.motivo} where cod_conciliacion = ${cod} and estado = 'VIGENTE' returning cod_conciliacion`;
    if (!r.length) throw new HttpError(400, "La conciliación no está vigente.");
    await auditar(tx, u, "finanzas", "Deshizo conciliación: " + b.motivo, "conciliaciones", cod);
    return { ok: true };
  });
};

// M5 · Clientes y tickets
R["POST /clientes/:cod/datos"] = async (u, b, { cod }) => {
  exigir(u, "m5");
  if (String(b.motivo || "").trim().length < 3) throw new HttpError(400, "Indica el motivo del acceso.");
  const [c] = await sql`select tipo_documento, numero_documento, correo, telefono from crm.clientes where cod_cliente = ${cod}`;
  await auditar(sql, u, "crm", "Mostró datos completos: " + b.motivo, "clientes", cod);
  return { doc: `${c.tipo_documento} ${c.numero_documento}`, correo: c.correo, tel: c.telefono };
};
R["POST /clientes/:cod/consentimiento"] = async (u, b, { cod }) => {
  exigir(u, "m5");
  const canal = { correo: "CAN-MAIL", whatsapp: "CAN-WSP", sms: "CAN-SMS" }[b.canal];
  if (!canal) throw new HttpError(400, "Canal no válido.");
  return sql.begin(async (tx) => {
    await tx`insert into crm.preferencias_contacto (cod_cliente, cod_canal, acepta, origen, fecha_hora) values (${cod}, ${canal}, ${!!b.acepta}, 'Atención interna ERP', now())
             on conflict (cod_cliente, cod_canal) do update set acepta = excluded.acepta, origen = excluded.origen, fecha_hora = excluded.fecha_hora`;
    await auditar(tx, u, "crm", `Consentimiento ${b.acepta ? "otorgado" : "revocado"} · ${b.canal}`, "preferencias_contacto", cod);
    return { ok: true };
  });
};
R["POST /tickets"] = async (u, b) => {
  exigir(u, "m5");
  return sql.begin(async (tx) => {
    const cod = await siguiente(tx, "crm.tickets", "cod_ticket", "TCK");
    await tx`insert into crm.tickets (cod_ticket, tipo, canal_origen, prioridad, asunto, descripcion, cod_cliente, cod_pedido)
             values (${cod}, 'CONSULTA', ${b.canal || "Correo"}, ${String(b.prioridad || "MEDIA").toUpperCase()}, ${b.asunto}, ${b.descripcion}, ${b.cod_cliente}, ${b.pedido || null})`;
    await auditar(tx, u, "crm", "Registró ticket", "tickets", cod);
    return { cod };
  });
};
R["POST /tickets/:cod/seguimiento"] = async (u, b, { cod }) => {
  exigir(u, "m5");
  return sql.begin(async (tx) => {
    const [n] = await tx`select coalesce(max(num_seguimiento), 0) + 1 n from crm.seguimientos_ticket where cod_ticket = ${cod}`;
    await tx`insert into crm.seguimientos_ticket (cod_ticket, num_seguimiento, fecha, comentario, accion, estado_nuevo, cod_usuario)
             values (${cod}, ${n.n}, now(), ${b.comentario}, 'RESPUESTA', ${b.estado}, ${u.sub})`;
    await auditar(tx, u, "crm", "Atendió ticket → " + etq(b.estado), "tickets", cod);
    return { ok: true };
  });
};

// Administración · usuarios
R["POST /usuarios/:cod"] = async (u, b, { cod }) => {
  exigir(u, "admin");
  const partes = String(b.nombre || "").trim().split(/\s+/);
  if (partes.length < 2) throw new HttpError(400, "Escribe nombres y apellidos.");
  return sql.begin(async (tx) => {
    await tx`update seguridad.usuarios set nombres = ${partes[0]}, apellidos = ${partes.slice(1).join(" ")}, correo = ${b.correo}, estado = ${b.estado === "Inactivo" ? "INACTIVO" : "ACTIVO"} where cod_usuario = ${cod}`;
    const [r] = await tx`select cod_rol from seguridad.roles where nombre = ${b.rol}`;
    if (r) {
      await tx`delete from seguridad.usuario_roles where cod_usuario = ${cod}`;
      await tx`insert into seguridad.usuario_roles (cod_usuario, cod_rol) values (${cod}, ${r.cod_rol})`;
    }
    await auditar(tx, u, "seguridad", "Actualizó usuario" + (b.motivo ? ": " + b.motivo : ""), "usuarios", cod);
    return { ok: true };
  });
};

/* ================= Módulos adicionales ================= */
const ctx = { sql, HttpError, exigir, auditar, siguiente, etq, fecha, fechaHora, num, r2, bcrypt };
registrar(R, ctx);
registrarIA(R, ctx);

/* ================= Enrutador ================= */
export default async (req) => {
  const url = new URL(req.url);
  const ruta = url.pathname.replace(/^\/(\.netlify\/functions\/api|api)/, "") || "/";
  try {
    if (req.method === "POST" && ruta === "/login") return await login(await req.json().catch(() => ({})));
    if (req.method === "POST" && ruta === "/logout") return json({ ok: true }, 200, { "set-cookie": cookie("", 0) });
    if (req.method === "GET" && ruta === "/salud") { await sql`select 1`; return json({ ok: true }); }
    // RF-010 · Integración con la tienda virtual: autenticación por clave de API (RNF-013, RNF-060)
    if (req.method === "POST" && ruta === "/tienda/pedidos") {
      const clave = req.headers.get("x-api-key") || "";
      if (!process.env.TIENDA_API_KEY || clave !== process.env.TIENDA_API_KEY) return json({ error: "Clave de integración no válida." }, 401);
      const b = await req.json().catch(() => ({}));
      return json(await ctx.importarTienda(Array.isArray(b) ? b : b.pedidos || [b], { sub: null }));
    }
    // RF-120 · Solicitud de recuperación: se registra para que un administrador restablezca la contraseña
    if (req.method === "POST" && ruta === "/recuperar") {
      const b = await req.json().catch(() => ({}));
      const [x] = await sql`select cod_usuario from seguridad.usuarios where lower(correo) = ${String(b.correo || "").trim().toLowerCase()}`;
      if (x) await auditar(sql, null, "seguridad", "Solicitó recuperación de contraseña", "usuarios", x.cod_usuario);
      return json({ ok: true }); // misma respuesta exista o no la cuenta
    }
    const u = await leerSesion(req);
    if (req.method === "GET" && ruta === "/datos") return json(await datos(u));
    for (const [clave, fn] of Object.entries(R)) {
      const [m, patron] = clave.split(" ");
      if (m !== req.method) continue;
      const nombres = []; const re = new RegExp("^" + patron.replace(/:(\w+)/g, (_, n) => (nombres.push(n), "([^/]+)")) + "$");
      const k = ruta.match(re); if (!k) continue;
      const params = Object.fromEntries(nombres.map((n, i) => [n, decodeURIComponent(k[i + 1])]));
      const cuerpo = req.method === "GET" ? Object.fromEntries(url.searchParams) : await req.json().catch(() => ({}));
      return json(await fn(u, cuerpo, params));
    }
    return json({ error: "Ruta no encontrada." }, 404);
  } catch (e) {
    if (e instanceof HttpError) return json({ error: e.message }, e.status);
    if (e && e.code === "P0001") return json({ error: e.message, regla: true }, 422); // RAISE EXCEPTION de los triggers
    if (e && e.code === "23505") {
      const m = /Key \((.+?)\)=\((.+?)\)/.exec(e.detail || "");
      return json({ error: m ? `Ya existe un registro con ${m[1].replace(/_/g, " ")} = ${m[2]}.` : "Ya existe un registro con ese código o valor único." }, 409);
    }
    if (e && e.code === "23514") {
      const c = e.constraint_name || e.constraint || "";
      return json({ error: REGLAS_CHECK[c] || `Los datos no cumplen una regla del modelo (${c || "restricción"}).`, regla: true }, 422);
    }
    if (e && /^23/.test(e.code || "")) return json({ error: "Los datos no cumplen una restricción del modelo: " + (e.detail || e.message) }, 422);
    console.error(e);
    return json({ error: "Error del servidor. Intenta nuevamente." }, 500);
  }
};

export const config = { path: "/api/*" };
