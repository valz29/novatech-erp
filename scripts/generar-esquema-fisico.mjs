// Genera el esquema físico de la BD (diagramas por subsistema + diccionario de datos) desde db/esquema-fisico/esquema.json
// Uso: node scripts/leer-esquema.mjs && node scripts/generar-esquema-fisico.mjs
// Estilo: skill diagram-design (tipo "database schema") con el perfil de color del ERP.
import fs from "fs";

const BASE = "db/esquema-fisico";
const datos = JSON.parse(fs.readFileSync(`${BASE}/esquema.json`, "utf8"));
const T = Object.fromEntries(datos.tablas.map((t) => [`${t.esquema}.${t.tabla}`, t]));

// ---------- Tokens (perfil novatech-erp) ----------
const K = {
  paper: "#f5f6f8", paper2: "#eceef3", white: "#ffffff", ink: "#111827", muted: "#4b5563", soft: "#5b6474",
  a: (o) => `rgba(17,24,39,${o})`, accent: "#4f46e5"
};
const FONTS = `<link href="https://fonts.googleapis.com/css2?family=Instrument+Serif:ital@0;1&family=Inter:wght@400;500;600&family=Geist+Mono:wght@400;500;600&display=swap" rel="stylesheet">`;
const SANS = `'Inter', system-ui, sans-serif`;
const MONO = `'Geist Mono', ui-monospace, monospace`;
const esc = (s) => String(s ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

// Presupuesto de ancho de texto (style-guide): sans 0.60em, mono 0.62em por carácter
const wSans = (s, px) => s.length * px * 0.6;
const wMono = (s, px, ls = 0) => s.length * (px * 0.62 + px * ls);
const up = (v, g = 4) => Math.ceil(v / g) * g;

const tipoCorto = (t) => t
  .replace(/character varying/g, "varchar").replace(/timestamp without time zone/g, "timestamp")
  .replace(/timestamp with time zone/g, "timestamptz").replace(/^character\(/, "char(").replace(/double precision/, "float8");

// ---------- Subsistemas ----------
// cols: columnas de tablas (de izquierda a derecha); cada entrada "esquema.tabla" o { t, y } (y = posición vertical fija).
// omit: FK que no se dibujan en este diagrama (se dibujan en otro). via: hueco de canal por FK (índice de hueco: 0 = margen izq.).
const D = [
  { slug: "seguridad-usuarios-roles", mod: "Seguridad", titulo: "Seguridad · usuarios, roles y permisos",
    cols: [["seguridad.usuarios"], ["seguridad.usuario_roles", "seguridad.rol_permisos"], ["seguridad.roles", "seguridad.permisos"]] },
  { slug: "seguridad-credenciales-auditoria", mod: "Seguridad", titulo: "Seguridad e IA · credenciales, auditoría y resultados",
    cols: [["seguridad.credenciales", "seguridad.auditoria"], ["seguridad.usuarios"], ["ia.resultados", "ia.flujo_historico"]] },
  { slug: "inventario-catalogo", mod: "Inventario", titulo: "Inventario · catálogo, almacenes y existencias",
    cols: [["inventario.existencias", "ia.ventas_historicas"], ["inventario.productos", "inventario.almacenes"], ["inventario.categorias"]] },
  { slug: "ventas-pedido-cliente", mod: "Ventas", titulo: "Ventas · pedido, cliente y entrega",
    cols: [["crm.clientes", "crm.direcciones_cliente"], ["ventas.pedidos"], ["ventas.opciones_entrega", "inventario.almacenes"]],
    omit: ["ventas.pedidos>crm.campanias"] },
  { slug: "ventas-detalle-cupones", mod: "Ventas", titulo: "Ventas · detalle del pedido y cupones",
    cols: [["ventas.pedidos"], ["ventas.detalle_pedido", "ventas.pedido_cupon"], ["inventario.productos", "ventas.cupones"]] },
  { slug: "ventas-promociones", mod: "Ventas", titulo: "Ventas · promociones aplicadas",
    cols: [["ventas.pedidos", "inventario.productos"], ["ventas.pedido_promocion", "ventas.promocion_producto"], ["ventas.promociones"]] },
  { slug: "ventas-reglas-categoria", mod: "Ventas", titulo: "Ventas · promociones y cupones por categoría",
    cols: [["ventas.promociones", "ventas.cupones"], ["ventas.promocion_categoria", "ventas.cupon_categoria"], ["inventario.categorias"]] },
  { slug: "ventas-devoluciones", mod: "Ventas", titulo: "Ventas · devoluciones",
    cols: [["ventas.detalle_devolucion"], ["ventas.solicitudes_devolucion", "ventas.detalle_pedido"], ["ventas.pedidos"]],
    omit: ["ventas.detalle_pedido>inventario.productos"] },
  { slug: "crm-campanias", mod: "CRM", titulo: "CRM · campañas",
    cols: [["ventas.pedidos"], ["crm.campanias"], ["crm.canales_comunicacion", "ventas.cupones", "ventas.promociones"]],
    omit: ["ventas.pedidos>crm.clientes"] },
  { slug: "crm-campania-productos", mod: "CRM", titulo: "CRM · productos de campañas y cupones",
    cols: [["crm.campanias", "ventas.cupones"], ["crm.campania_producto", "ventas.cupon_producto"], ["inventario.productos"]] },
  { slug: "crm-clientes-contacto", mod: "CRM", titulo: "CRM · clientes, consentimientos y envíos",
    cols: [["crm.canales_comunicacion", "crm.clientes", "crm.campanias"], ["crm.preferencias_contacto", "crm.envios_campania"]],
    omit: ["crm.campanias>crm.canales_comunicacion"] },
  { slug: "crm-tickets", mod: "CRM", titulo: "CRM · tickets de atención",
    cols: [["crm.canales_comunicacion", "crm.clientes"], ["crm.tickets"], ["crm.asignaciones_ticket", "ventas.pedidos"]],
    omit: ["crm.clientes>crm.canales_comunicacion", "ventas.pedidos>crm.clientes"] },
  { slug: "crm-tickets-seguimiento", mod: "CRM", titulo: "CRM · seguimiento y resolución de tickets",
    cols: [["crm.tickets"], ["crm.seguimientos_ticket", "crm.resoluciones_ticket", "crm.asignaciones_ticket"], ["seguridad.usuarios"]],
    omit: ["crm.asignaciones_ticket>crm.tickets"], via: { "crm.asignaciones_ticket>seguridad.usuarios": 3 } },
  { slug: "inventario-reservas-despachos", mod: "Inventario", titulo: "Inventario · reservas y despachos",
    cols: [["inventario.reservas"], ["ventas.detalle_pedido", "inventario.existencias", "inventario.despachos"], ["ventas.pedidos"]],
    omit: ["ventas.detalle_pedido>inventario.productos"] },
  { slug: "inventario-movimientos-operaciones", mod: "Inventario", titulo: "Inventario · movimientos por conteo, transferencia y despacho",
    cols: [["inventario.movimientos_inventario"], ["inventario.existencias", "inventario.conteos_fisicos", "inventario.transferencias", "inventario.despachos"]],
    omit: ["inventario.transferencias>inventario.existencias"], via: { "inventario.conteos_fisicos>inventario.existencias": 2 } },
  { slug: "inventario-movimientos-recepciones", mod: "Inventario", titulo: "Inventario · movimientos por recepción y devolución",
    cols: [["inventario.movimientos_inventario"], ["inventario.recepciones_devolucion", "compras.detalle_recepcion_compra"], ["inventario.almacenes", "ventas.detalle_devolucion"]] },
  { slug: "inventario-transferencias", mod: "Inventario", titulo: "Inventario · transferencias entre almacenes",
    cols: [["inventario.transferencias"], [{ t: "inventario.existencias", y: 200 }], ["inventario.sugerencias_transferencia"]] },
  { slug: "compras-orden-aprobacion", mod: "Compras", titulo: "Compras · orden de compra y aprobación",
    cols: [["compras.decisiones_aprobacion", "seguridad.usuarios"], ["compras.ordenes_compra"], ["compras.proveedores", "compras.umbrales_aprobacion"]],
    omit: ["compras.ordenes_compra>inventario.almacenes"] },
  { slug: "compras-lineas-ofertas", mod: "Compras", titulo: "Compras · líneas de compra y ofertas",
    cols: [["compras.ordenes_compra", "compras.proveedores"], ["compras.lineas_compra", "compras.ofertas_proveedor"], ["inventario.productos"]],
    via: { "compras.lineas_compra>compras.ofertas_proveedor": 2 } },
  { slug: "compras-reposicion", mod: "Compras", titulo: "Compras · solicitudes de reposición",
    cols: [["compras.asignaciones_reposicion"], ["compras.solicitudes_reposicion", "compras.lineas_compra"], ["inventario.existencias"]] },
  { slug: "compras-recepcion", mod: "Compras", titulo: "Compras · recepción e incidencias",
    cols: [["compras.incidencias_recepcion"], ["compras.detalle_recepcion_compra"], ["compras.recepciones_compra", "compras.lineas_compra", "compras.ordenes_compra"]],
    omit: ["compras.lineas_compra>compras.ordenes_compra"], via: { "compras.recepciones_compra>compras.ordenes_compra": 3 } },
  { slug: "finanzas-comprobantes", mod: "Finanzas", titulo: "Finanzas · comprobantes y cobros",
    cols: [["inventario.productos"], ["finanzas.detalle_comprobante"], ["finanzas.comprobantes", "finanzas.transacciones_pago"], ["ventas.pedidos"]],
    via: { "finanzas.comprobantes>finanzas.comprobantes": 2 } },
  { slug: "finanzas-operaciones", mod: "Finanzas", titulo: "Finanzas · operaciones financieras",
    cols: [["finanzas.transacciones_pago", "finanzas.otros_movimientos_financieros", "finanzas.pagos_proveedor"], ["finanzas.operaciones_financieras"], ["finanzas.cuentas_bancarias"]],
    via: { "finanzas.pagos_proveedor>finanzas.operaciones_financieras": 2 } },
  { slug: "finanzas-cuentas-por-pagar", mod: "Finanzas", titulo: "Finanzas · facturas de proveedor y cuentas por pagar",
    cols: [["finanzas.pagos_proveedor", "finanzas.cuentas_por_pagar"], ["finanzas.facturas_proveedor"], ["compras.ordenes_compra", "compras.proveedores"]],
    omit: ["compras.ordenes_compra>compras.proveedores"] },
  { slug: "finanzas-detalle-factura", mod: "Finanzas", titulo: "Finanzas · detalle de factura (conciliación de tres vías)",
    cols: [["finanzas.detalle_factura"], ["finanzas.facturas_proveedor", "compras.lineas_compra"], ["compras.ordenes_compra", "inventario.almacenes"]],
    omit: ["finanzas.facturas_proveedor>compras.ordenes_compra"], via: { "compras.ordenes_compra>inventario.almacenes": 3 } },
  { slug: "finanzas-reembolsos", mod: "Finanzas", titulo: "Finanzas · reembolsos",
    cols: [["finanzas.abonos_reembolso"], ["finanzas.reembolsos", "finanzas.operaciones_financieras"], ["ventas.pedidos", "ventas.solicitudes_devolucion"]],
    omit: ["ventas.solicitudes_devolucion>ventas.pedidos"] },
  { slug: "finanzas-conciliacion", mod: "Finanzas", titulo: "Finanzas · conciliación bancaria",
    cols: [["finanzas.conciliaciones"], ["finanzas.movimientos_bancarios", "finanzas.operaciones_financieras"], ["finanzas.importaciones_bancarias", "finanzas.cuentas_bancarias"]],
    via: { "finanzas.importaciones_bancarias>finanzas.cuentas_bancarias": 3 } },
  { slug: "finanzas-diferencias", mod: "Finanzas", titulo: "Finanzas · diferencias de conciliación",
    cols: [["finanzas.diferencias_conciliacion"], ["finanzas.movimientos_bancarios", "finanzas.operaciones_financieras"]] }
];

// ---------- Geometría ----------
const HEAD = 28, ROW = 24, MAXROWS = 8, VGAP = 32, TOP = 40, LANE = 64, CH = 16, LBL_W = 56, LBL_H = 12;
const LABEL = "NO ACTION";

function errorDe(d, msg) { throw new Error(`[${d.slug}] ${msg}`); }

function construir(d, idx) {
  const presentes = d.cols.flat().map((e) => (typeof e === "string" ? e : e.t));
  for (const p of presentes) if (!T[p]) errorDe(d, `tabla inexistente ${p}`);
  const omit = new Set(d.omit || []);
  // Aristas: FK entre tablas presentes
  const edges = [];
  for (const s of presentes) for (const fk of T[s].fks) {
    const r = `${fk.refEsquema}.${fk.refTabla}`;
    if (!presentes.includes(r) || omit.has(`${s}>${r}`) || omit.has(fk.nombre)) continue;
    edges.push({ fk, src: s, dst: r, key: `${s}>${r}` });
  }
  // Columna de anclaje: la primera columna de la FK no usada ya por otra arista en esa tabla
  edges.sort((a, b) => a.fk.columnas.length - b.fk.columnas.length);
  const usadas = {};
  for (const e of edges) {
    const u = (usadas[e.src] ||= new Set());
    let i = e.fk.columnas.findIndex((c) => !u.has(c));
    if (i < 0) i = 0;
    e.sCol = e.fk.columnas[i]; e.dCol = e.fk.refColumnas[i]; u.add(e.sCol);
  }
  // Columnas visibles por tabla
  const req = {};
  for (const e of edges) { (req[e.src] ||= new Set()).add(e.sCol); (req[e.dst] ||= new Set()).add(e.dCol); }
  const tablas = {};
  for (const p of presentes) {
    const t = T[p];
    const fkCols = new Set(t.fks.flatMap((f) => f.columnas));
    const uqCols = new Set(t.unicas.flatMap((u) => u.columnas));
    const pk = new Set(t.pk);
    let mostrar;
    if (t.columnas.length <= MAXROWS) mostrar = t.columnas.map((c) => c.nombre);
    else {
      const orden = [...t.pk, ...(req[p] || []), ...t.columnas.filter((c) => fkCols.has(c.nombre)).map((c) => c.nombre),
        ...t.columnas.filter((c) => uqCols.has(c.nombre)).map((c) => c.nombre), ...t.columnas.map((c) => c.nombre)];
      const set = [];
      for (const c of orden) if (!set.includes(c) && set.length < MAXROWS - 1) set.push(c);
      for (const c of req[p] || []) if (!set.includes(c)) errorDe(d, `columna requerida oculta ${p}.${c}`);
      mostrar = t.columnas.map((c) => c.nombre).filter((c) => set.includes(c));
    }
    const filas = mostrar.map((n) => {
      const c = t.columnas.find((x) => x.nombre === n);
      const chips = [];
      if (pk.has(n)) chips.push("PK");
      if (fkCols.has(n)) chips.push("FK");
      if (uqCols.has(n) && !pk.has(n)) chips.push("UQ");
      if (c.noNulo && !pk.has(n)) chips.push("NN");
      return { nombre: n, tipo: tipoCorto(c.tipo), chips };
    });
    const ocultas = t.columnas.length - filas.length;
    const nombreW = Math.max(...filas.map((f) => wSans(f.nombre, 12)));
    const chipsN = Math.max(...filas.map((f) => f.chips.length));
    const tipoW = Math.max(...filas.map((f) => wMono(f.tipo, 9)), ocultas ? wMono(`+ ${ocultas} columnas más`, 9) - 60 : 0);
    const cuerpoW = 12 + nombreW + 12 + chipsN * 24 + 8 + tipoW + 12;
    const headW = 12 + wSans(p, 12) + 12 + 44 + 12;
    const w = up(Math.max(240, cuerpoW, headW), 8);
    const nFilas = filas.length + (ocultas ? 1 : 0);
    tablas[p] = { p, filas, ocultas, w, h: HEAD + ROW * nFilas, nombreW, chipsN };
  }
  // Posiciones: columnas
  const colDe = {};
  d.cols.forEach((col, ci) => {
    let y = TOP;
    for (const e of col) {
      const p = typeof e === "string" ? e : e.t;
      if (typeof e !== "string" && e.y != null) y = TOP + e.y;
      tablas[p].ci = ci; tablas[p].y = y; colDe[p] = ci;
      y += tablas[p].h + VGAP;
    }
  });
  const nCols = d.cols.length;
  const colW = d.cols.map((col) => Math.max(...col.map((e) => tablas[typeof e === "string" ? e : e.t].w)));
  // Asignación de huecos (gap g está entre la columna g-1 y g)
  for (const e of edges) {
    const cs = colDe[e.src], ct = colDe[e.dst];
    let g = d.via?.[e.key] ?? d.via?.[e.fk.nombre];
    if (g == null) g = ct > cs ? ct : ct < cs ? ct + 1 : cs + 1;
    e.gap = g;
    e.sSide = g > cs ? "R" : "L";
    e.dSide = g > ct ? "R" : "L";
  }
  const nCh = Array.from({ length: nCols + 1 }, (_, g) => edges.filter((e) => e.gap === g).length);
  const gapW = nCh.map((n, g) => {
    if (g === 0 || g === nCols) return n ? LANE + 8 + CH * n + 24 : 40;
    return n ? LANE + 16 + CH * (n - 1) + 16 + LANE : 96;
  });
  const colX = []; let x = gapW[0];
  for (let c = 0; c < nCols; c++) { colX.push(x); x += colW[c] + gapW[c + 1]; }
  const ancho = x;
  for (const p of presentes) tablas[p].x = colX[tablas[p].ci];
  // Coordenadas de filas
  const filaY = (p, col) => {
    const t = tablas[p]; const i = t.filas.findIndex((f) => f.nombre === col);
    if (i < 0) errorDe(d, `fila ${p}.${col} no visible`);
    return t.y + HEAD + ROW * i + ROW / 2;
  };
  for (const e of edges) {
    const s = tablas[e.src], t = tablas[e.dst];
    e.x0 = e.sSide === "R" ? s.x + s.w : s.x; e.y0 = filaY(e.src, e.sCol);
    e.x1 = e.dSide === "R" ? t.x + t.w : t.x; e.y1 = filaY(e.dst, e.dCol);
  }
  // Puntos de anclaje compartidos (misma fila y mismo lado): ±6 px
  const puntos = {};
  for (const e of edges) {
    (puntos[`${e.src}|${e.sSide}|${e.y0}`] ||= []).push({ e, fin: 0 });
    (puntos[`${e.dst}|${e.dSide}|${e.y1}`] ||= []).push({ e, fin: 1 });
  }
  for (const lista of Object.values(puntos)) {
    if (lista.length > 2) errorDe(d, `más de 2 conexiones en una fila: ${lista.map((l) => l.e.key).join(", ")}`);
    if (lista.length === 2) {
      lista.sort((a, b) => (a.fin ? a.e.y0 : a.e.y1) - (b.fin ? b.e.y0 : b.e.y1));
      lista.forEach((l, i) => { const dy = i ? 6 : -6; if (l.fin) l.e.y1 += dy; else l.e.y0 += dy; });
    }
  }
  // Canales: permutación por hueco que minimiza cruces y solapes
  const gapIzq = (g) => (g === 0 ? 0 : colX[g - 1] + colW[g - 1]);
  const segs = (e) => {
    if (e.y0 === e.y1) return { h: [[Math.min(e.x0, e.x1), Math.max(e.x0, e.x1), e.y0]], v: [] };
    return { h: [[Math.min(e.x0, e.cx), Math.max(e.x0, e.cx), e.y0], [Math.min(e.cx, e.x1), Math.max(e.cx, e.x1), e.y1]],
      v: [[e.cx, Math.min(e.y0, e.y1), Math.max(e.y0, e.y1)]] };
  };
  const costo = () => {
    let c = 0;
    for (const a of edges) for (const b of edges) {
      if (a === b) continue;
      const A = segs(a), B = segs(b);
      for (const [xa, xb, y] of A.h) {
        for (const [vx, ya, yb] of B.v) if (vx > xa + 1 && vx < xb - 1 && y > ya + 1 && y < yb - 1) c += 1;
        for (const [xc, xd, y2] of B.h) if (Math.abs(y - y2) < 2 && Math.min(xb, xd) - Math.max(xa, xc) > 0) c += 1000;
      }
    }
    return c;
  };
  const permutar = (arr) => arr.length <= 1 ? [arr] : arr.flatMap((v, i) => permutar([...arr.slice(0, i), ...arr.slice(i + 1)]).map((r) => [v, ...r]));
  for (let g = 0; g <= nCols; g++) {
    const del = edges.filter((e) => e.gap === g);
    if (!del.length) continue;
    const x0 = g === 0 ? gapW[0] - (LANE + 8) - CH * del.length : gapIzq(g) + LANE + 16;
    let mejor = null, mejorC = Infinity;
    for (const per of permutar(del)) {
      per.forEach((e, i) => (e.cx = x0 + CH * i));
      const c = costo();
      if (c < mejorC) { mejorC = c; mejor = per.slice(); }
    }
    mejor.forEach((e, i) => (e.cx = x0 + CH * i));
  }
  // Validaciones de recorrido
  const rects = presentes.map((p) => tablas[p]);
  for (const e of edges) {
    const S = segs(e);
    for (const t of rects) {
      for (const [xa, xb, y] of S.h) if (y > t.y && y < t.y + t.h && Math.min(xb, t.x + t.w) - Math.max(xa, t.x) > 0.5) errorDe(d, `${e.key} atraviesa ${t.p}`);
      for (const [vx, ya, yb] of S.v) if (vx > t.x && vx < t.x + t.w && Math.min(yb, t.y + t.h) - Math.max(ya, t.y) > 0.5) errorDe(d, `${e.key} atraviesa ${t.p} (vertical)`);
    }
    for (const [pt, p] of [[e.y0, e.src], [e.y1, e.dst]]) {
      const t = tablas[p];
      if (pt - t.y < 8 + HEAD - 8 || t.y + t.h - pt < 8) errorDe(d, `${e.key}: punto cerca de una esquina`);
    }
  }
  if (costo() >= 1000) errorDe(d, "solape de conectores");
  // Separación de anclajes por lado de tabla (≥ 12 px)
  const lados = {};
  for (const e of edges) { (lados[`${e.src}|${e.sSide}`] ||= []).push(e.y0); (lados[`${e.dst}|${e.dSide}`] ||= []).push(e.y1); }
  for (const [k, ys] of Object.entries(lados)) {
    ys.sort((a, b) => a - b);
    for (let i = 1; i < ys.length; i++) if (ys[i] - ys[i - 1] < 12) errorDe(d, `anclajes a menos de 12 px en ${k}`);
  }
  // Etiquetas: junto a la tabla de origen, sobre o bajo el tramo de salida
  const labels = [];
  const choca = (r, e) => {
    const m = 2;
    for (const t of rects) if (r.x < t.x + t.w && r.x + r.w > t.x && r.y < t.y + t.h && r.y + r.h > t.y) return true;
    for (const l of labels) if (r.x - m < l.x + l.w && r.x + r.w + m > l.x && r.y - m < l.y + l.h && r.y + r.h + m > l.y) return true;
    for (const o of edges) {
      const S = segs(o);
      for (const [xa, xb, y] of S.h) {
        const lim = o === e && y === e.y0 ? 5 : 4;
        if (y > r.y - lim && y < r.y + r.h + lim && xb > r.x && xa < r.x + r.w) return true;
      }
      for (const [vx, ya, yb] of S.v) if (vx > r.x - 4 && vx < r.x + r.w + 4 && yb > r.y - 4 && ya < r.y + r.h + 4) return true;
    }
    return false;
  };
  for (const e of [...edges].sort((a, b) => a.y0 - b.y0)) {
    const s = tablas[e.src];
    const lx = e.sSide === "R" ? s.x + s.w + 8 : s.x - 8 - LBL_W;
    const opciones = [e.y0 - 6 - LBL_H, e.y0 + 6];
    const y = opciones.find((oy) => !choca({ x: lx, y: oy, w: LBL_W, h: LBL_H }, e));
    if (y == null) errorDe(d, `sin lugar para la etiqueta de ${e.key}`);
    labels.push({ x: lx, y, w: LBL_W, h: LBL_H, e });
  }
  const alto = Math.max(...rects.map((t) => t.y + t.h)) + 40;
  return { d, idx, edges, tablas, rects, labels, ancho: Math.max(ancho, 760), alto, segs };
}

// ---------- SVG ----------
function trazo(e, edges, segs) {
  const cruces = (xa, xb, y) => {
    const xs = [];
    for (const o of edges) if (o !== e) for (const [vx, ya, yb] of segs(o).v) {
      if (vx > Math.min(xa, xb) + 6 && vx < Math.max(xa, xb) - 6 && y > ya + 8 && y < yb - 8) xs.push(vx);
    }
    return xs.sort((a, b) => (xb > xa ? a - b : b - a));
  };
  const tramoH = (xa, xb, y) => {
    const s = Math.sign(xb - xa); let out = "";
    for (const c of cruces(xa, xb, y)) out += ` H ${c - s * 5} a 5,5 0 0,${s > 0 ? 1 : 0} ${s * 10},0`;
    return out + ` H ${xb}`;
  };
  if (e.y0 === e.y1) return `M ${e.x0},${e.y0}${tramoH(e.x0, e.x1, e.y0)}`;
  const r = Math.min(8, Math.abs(e.y1 - e.y0) / 2);
  const sx = Math.sign(e.cx - e.x0), sy = Math.sign(e.y1 - e.y0), ex = Math.sign(e.x1 - e.cx);
  return `M ${e.x0},${e.y0}${tramoH(e.x0, e.cx - sx * r, e.y0)} Q ${e.cx},${e.y0} ${e.cx},${e.y0 + sy * r} V ${e.y1 - sy * r} Q ${e.cx},${e.y1} ${e.cx + ex * r},${e.y1}${tramoH(e.cx + ex * r, e.x1, e.y1)}`;
}

function svgTabla(t) {
  const { x, y, w } = t; const o = [];
  o.push(`<!-- Tabla: ${t.p} -->`);
  o.push(`<rect x="${x}" y="${y}" width="${w}" height="${t.h}" rx="6" fill="${K.white}" stroke="${K.ink}" stroke-width="1"/>`);
  o.push(`<rect x="${x}" y="${y}" width="${w}" height="${HEAD}" rx="6" fill="${K.a(0.04)}" stroke="none"/>`);
  o.push(`<rect x="${x}" y="${y + 20}" width="${w}" height="8" fill="${K.a(0.04)}"/>`);
  o.push(`<line x1="${x}" y1="${y + HEAD}" x2="${x + w}" y2="${y + HEAD}" stroke="${K.a(0.22)}" stroke-width="1"/>`);
  o.push(`<text x="${x + 12}" y="${y + 18}" fill="${K.ink}" font-size="12" font-weight="600" font-family="${SANS}">${esc(t.p)}</text>`);
  o.push(`<rect x="${x + w - 52}" y="${y + 8}" width="40" height="12" rx="2" fill="none" stroke="${K.a(0.4)}" stroke-width="0.8"/>`);
  o.push(`<text x="${x + w - 32}" y="${y + 17}" fill="${K.ink}" opacity="0.8" font-size="8" font-family="${MONO}" text-anchor="middle" letter-spacing="0.08em">TABLA</text>`);
  const chipX = x + 12 + up(t.nombreW) + 12;
  t.filas.forEach((f, i) => {
    const ry = y + HEAD + ROW * i;
    if (i % 2 === 0) o.push(`<rect x="${x}" y="${ry}" width="${w}" height="${ROW}" fill="${K.a(0.02)}"/>`);
    o.push(`<text x="${x + 12}" y="${ry + 16}" fill="${K.ink}" font-size="12" font-family="${SANS}">${esc(f.nombre)}</text>`);
    f.chips.forEach((c, j) => {
      o.push(`<rect x="${chipX + 24 * j}" y="${ry + 8}" width="20" height="12" rx="2" fill="none" stroke="${K.a(0.35)}" stroke-width="0.8"/>`);
      o.push(`<text x="${chipX + 24 * j + 10}" y="${ry + 17}" fill="${K.ink}" opacity="0.75" font-size="8" font-family="${MONO}" text-anchor="middle">${c}</text>`);
    });
    o.push(`<text x="${x + w - 12}" y="${ry + 16}" fill="${K.muted}" font-size="9" font-family="${MONO}" text-anchor="end">${esc(f.tipo)}</text>`);
  });
  if (t.ocultas) {
    const i = t.filas.length, ry = y + HEAD + ROW * i;
    if (i % 2 === 0) o.push(`<rect x="${x}" y="${ry}" width="${w}" height="${ROW}" fill="${K.a(0.02)}"/>`);
    o.push(`<text x="${x + 12}" y="${ry + 16}" fill="${K.muted}" font-size="9" font-family="${MONO}">+ ${t.ocultas} columnas más</text>`);
  }
  return o.join("\n      ");
}

function svgLeyenda(ancho, y) {
  const o = [];
  o.push(`<line x1="40" y1="${y}" x2="${ancho - 40}" y2="${y}" stroke="${K.a(0.1)}" stroke-width="0.8"/>`);
  o.push(`<text x="40" y="${y + 16}" fill="${K.muted}" font-size="8" font-family="${MONO}" letter-spacing="0.18em">LEYENDA</text>`);
  const ly = y + 32; let x = 40;
  const txt = (s, xx) => `<text x="${xx}" y="${ly + 8}" fill="${K.muted}" font-size="8.5" font-family="${SANS}">${esc(s)}</text>`;
  o.push(`<rect x="${x}" y="${ly}" width="20" height="12" rx="2" fill="${K.white}" stroke="${K.ink}" stroke-width="1"/>`); o.push(txt("Tabla", x + 28)); x += 28 + up(wSans("Tabla", 8.5)) + 28;
  for (const [c, s] of [["PK", "clave primaria"], ["FK", "clave foránea"], ["UQ", "única"], ["NN", "no nulo"]]) {
    o.push(`<rect x="${x}" y="${ly}" width="20" height="12" rx="2" fill="none" stroke="${K.a(0.35)}" stroke-width="0.8"/>`);
    o.push(`<text x="${x + 10}" y="${ly + 9}" fill="${K.ink}" opacity="0.75" font-size="8" font-family="${MONO}" text-anchor="middle">${c}</text>`);
    o.push(txt(s, x + 28)); x += 28 + up(wSans(s, 8.5)) + 20;
  }
  x += 8;
  o.push(`<line x1="${x}" y1="${ly + 6}" x2="${x + 20}" y2="${ly + 6}" stroke="${K.muted}" stroke-width="1"/>`);
  const s1 = "FK de columna a columna; NO ACTION = ON DELETE / ON UPDATE NO ACTION";
  o.push(txt(s1, x + 28));
  return o.join("\n      ");
}

function pagina({ titulo, eyebrow, nav, cuerpo, ancho }) {
  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${esc(titulo)} · Esquema físico · ERP Novatech</title>
  ${FONTS}
  <style>
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
    :root { --color-paper: ${K.paper}; --color-ink: ${K.ink}; --color-muted: ${K.muted}; --color-accent: ${K.accent};
      --font-sans: 'Inter', system-ui, sans-serif; --font-serif: 'Instrument Serif', 'Noto Serif', serif; --font-mono: 'Geist Mono', ui-monospace, monospace; }
    body { font-family: var(--font-sans); background: var(--color-paper); color: var(--color-ink); min-height: 100vh; padding: 3rem 2rem; }
    .frame { width: ${ancho}px; max-width: 100%; margin: 0 auto; }
    .diagram-container { width: 100%; overflow-x: auto; }
    .nav { font-size: 0.8rem; margin-bottom: 1.25rem; color: var(--color-muted); }
    .nav a { color: var(--color-accent); text-decoration: none; }
    .nav a:hover { text-decoration: underline; }
    .eyebrow { font-family: var(--font-mono); font-size: 0.66rem; font-weight: 500; letter-spacing: 0.18em; text-transform: uppercase; color: var(--color-muted); margin-bottom: 0.5rem; }
    h1 { font-family: var(--font-serif); font-size: clamp(1.5rem, 2.4vw + 0.75rem, 2rem); font-weight: 400; letter-spacing: -0.02em; line-height: 1.15; margin-bottom: 0.5rem; }
    .caption { font-size: 0.85rem; color: var(--color-muted); margin-bottom: 1.5rem; max-width: 72ch; }
    svg { width: ${ancho}px; min-width: ${ancho}px; display: block; }
    @media print { body { padding: 0; } .nav { display: none; } .diagram-container { overflow-x: visible; } svg { width: 100%; min-width: 0; } }
  </style>
</head>
<body>
  <div class="frame">
    <nav class="nav">${nav}</nav>
    <p class="eyebrow">${esc(eyebrow)}</p>
    <h1>${esc(titulo)}</h1>
${cuerpo}
  </div>
</body>
</html>
`;
}

function renderDiagrama(g, total) {
  const { d, idx, edges, rects, labels, ancho, segs } = g;
  const alto = g.alto + 64;
  const id = `esq-${String(idx + 1).padStart(2, "0")}`;
  const nombres = rects.map((t) => t.p);
  const desc = `Esquema físico del subsistema «${d.titulo}»: ${nombres.length} tablas (${nombres.join(", ")}) con sus columnas, tipos SQL, restricciones y ${edges.length} claves foráneas dibujadas de columna a columna, todas con acción NO ACTION.`;
  const o = [];
  o.push(`<svg viewBox="0 0 ${ancho} ${alto}" xmlns="http://www.w3.org/2000/svg" role="img" aria-labelledby="${id}-title ${id}-desc">`);
  o.push(`<title id="${id}-title">${esc(d.titulo)}</title>`);
  o.push(`<desc id="${id}-desc">${esc(desc)}</desc>`);
  o.push(`<defs><marker id="${id}-arrow" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="${K.muted}"/></marker></defs>`);
  o.push(`<rect width="100%" height="100%" fill="${K.paper}"/>`);
  o.push(`<!-- Claves foráneas (antes que las tablas) -->`);
  for (const e of edges) {
    o.push(`<!-- ${e.src}.${e.sCol} -> ${e.dst}.${e.dCol} · ${e.fk.nombre} · ON DELETE ${e.fk.alBorrar} -->`);
    o.push(`<path d="${trazo(e, edges, segs)}" fill="none" stroke="${K.muted}" stroke-width="1" marker-end="url(#${id}-arrow)"/>`);
  }
  o.push(`<!-- Etiquetas de FK (con máscara) -->`);
  for (const l of labels) {
    o.push(`<rect x="${l.x}" y="${l.y}" width="${l.w}" height="${l.h}" rx="2" fill="${K.paper}"/>`);
    o.push(`<text x="${l.x + l.w / 2}" y="${l.y + 9}" fill="${K.muted}" font-size="8" font-family="${MONO}" text-anchor="middle" letter-spacing="0.06em">${l.e.fk.alBorrar === "NO ACTION" ? LABEL : esc(l.e.fk.alBorrar)}</text>`);
  }
  for (const t of rects) o.push(svgTabla(t));
  o.push(svgLeyenda(ancho, g.alto));
  o.push(`</svg>`);
  const fuera = rects.flatMap((t) => T[t.p].fks.filter((f) => !nombres.includes(`${f.refEsquema}.${f.refTabla}`)).map((f) => `${t.p} → ${f.refEsquema}.${f.refTabla}`));
  const cuerpo = `    <p class="caption">Subsistema de ${nombres.length} de ${datos.tablas.length} tablas. Se muestran la clave primaria, las columnas de las claves foráneas y hasta ${MAXROWS} filas por tabla; el resto de columnas, índices, CHECK y triggers está en el <a href="../diccionario.html">diccionario de datos</a>.${fuera.length ? ` Otras FK de estas tablas (en otros diagramas): ${esc(fuera.join(", "))}.` : ""}</p>
    <div class="diagram-container">
      ${o.join("\n      ")}
    </div>`;
  const prev = idx > 0 ? `<a href="${archivo(idx - 1)}">← anterior</a> · ` : "";
  const next = idx < total - 1 ? ` · <a href="${archivo(idx + 1)}">siguiente →</a>` : "";
  return pagina({ titulo: d.titulo, eyebrow: `Esquema físico · ERP Novatech · ${String(idx + 1).padStart(2, "0")} / ${total}`, ancho,
    nav: `${prev}<a href="../index.html">Índice</a> · <a href="../diccionario.html">Diccionario de datos</a>${next}`, cuerpo });
}
const archivo = (i) => `${String(i + 1).padStart(2, "0")}-${D[i].slug}.html`;

// ---------- Generación ----------
fs.mkdirSync(`${BASE}/diagramas`, { recursive: true });
const dibujadas = new Set();
const apariciones = {};
const resumen = [];
let fallos = 0;
D.forEach((d, i) => {
  try {
    const g = construir(d, i);
    fs.writeFileSync(`${BASE}/diagramas/${archivo(i)}`, renderDiagrama(g, D.length));
    for (const e of g.edges) dibujadas.add(`${e.src}|${e.fk.nombre}`);
    for (const t of g.rects) (apariciones[t.p] ||= []).push(i);
    resumen.push({ i, d, tablas: g.rects.map((t) => t.p), fks: g.edges.length });
  } catch (err) { fallos++; console.error(err.message); }
});
const todas = datos.tablas.flatMap((t) => t.fks.map((f) => `${t.esquema}.${t.tabla}|${f.nombre}`));
const faltan = todas.filter((k) => !dibujadas.has(k));
const sinDiagrama = Object.keys(T).filter((p) => !apariciones[p]);
console.log(`${D.length - fallos}/${D.length} diagramas · FK dibujadas ${todas.length - faltan.length}/${todas.length} · tablas en diagramas ${Object.keys(apariciones).length}/${datos.tablas.length}`);
if (faltan.length) console.log("FK sin dibujar:", faltan.join(", "));
if (sinDiagrama.length) console.log("Tablas sin diagrama:", sinDiagrama.join(", "));

// ---------- Diccionario de datos ----------
const ESQ = ["seguridad", "ventas", "inventario", "compras", "finanzas", "crm", "ia"];
const DESC_ESQ = { seguridad: "Usuarios, credenciales, roles, permisos y auditoría", ventas: "Pedidos, promociones, cupones y devoluciones",
  inventario: "Productos, almacenes, existencias, reservas, despachos, conteos y transferencias", compras: "Proveedores, ofertas, órdenes, aprobaciones y recepciones",
  finanzas: "Cobros, comprobantes, facturas, cuentas por pagar, reembolsos y conciliación bancaria", crm: "Clientes, consentimientos, campañas y tickets",
  ia: "Resultados de modelos e históricos de demanda y flujo" };
const ancla = (p) => p.replace(".", "-");
const tot = { col: 0, fk: 0, idx: 0, trg: 0, chk: 0 };
for (const t of datos.tablas) { tot.col += t.columnas.length; tot.fk += t.fks.length; tot.idx += t.indices.length; tot.trg += t.triggers.length; tot.chk += t.checks.length; }

function seccionTabla(t) {
  const p = `${t.esquema}.${t.tabla}`;
  const pk = new Set(t.pk);
  const fkDe = (c) => t.fks.filter((f) => f.columnas.includes(c)).map((f) => { const i = f.columnas.indexOf(c); return `<a href="#${ancla(`${f.refEsquema}.${f.refTabla}`)}">${esc(`${f.refEsquema}.${f.refTabla}`)}</a>.${esc(f.refColumnas[i])}`; });
  const uq = new Set(t.unicas.flatMap((u) => u.columnas));
  const filas = t.columnas.map((c, i) => {
    const claves = [pk.has(c.nombre) ? `<span class="k pk">PK</span>` : "", uq.has(c.nombre) ? `<span class="k">UQ</span>` : "",
      ...fkDe(c.nombre).map((r) => `<span class="k fk">FK</span> ${r}`)].filter(Boolean).join(" ");
    const def = c.identidad ? `identity (${c.identidad === "a" ? "always" : "by default"})` : c.generada ? `generada: ${c.defecto}` : c.defecto;
    return `<tr><td class="n">${i + 1}</td><td class="col">${esc(c.nombre)}</td><td class="mono">${esc(c.tipo)}</td><td class="c">${c.noNulo ? "Sí" : ""}</td><td class="mono small">${esc(def || "")}</td><td>${claves}</td><td class="small">${esc(c.comentario || "")}</td></tr>`;
  }).join("\n");
  const restr = [];
  if (t.pk.length) restr.push(`<li><span class="k pk">PK</span> (${esc(t.pk.join(", "))})</li>`);
  for (const u of t.unicas) restr.push(`<li><span class="k">UQ</span> <code>${esc(u.nombre)}</code> (${esc(u.columnas.join(", "))})</li>`);
  for (const f of t.fks) restr.push(`<li><span class="k fk">FK</span> <code>${esc(f.nombre)}</code> (${esc(f.columnas.join(", "))}) → <a href="#${ancla(`${f.refEsquema}.${f.refTabla}`)}">${esc(`${f.refEsquema}.${f.refTabla}`)}</a> (${esc(f.refColumnas.join(", "))}) · ON DELETE ${f.alBorrar} · ON UPDATE ${f.alActualizar}</li>`);
  for (const c of t.checks) restr.push(`<li><span class="k">CHECK</span> <code>${esc(c.nombre)}</code> <code class="def">${esc(c.definicion)}</code></li>`);
  const idx = t.indices.map((x) => `<li><code>${esc(x.nombre)}</code>${x.primario ? " · primario" : x.unico ? " · único" : ""}<br><code class="def">${esc(x.definicion)}</code></li>`).join("");
  const trg = t.triggers.map((x) => `<li><code>${esc(x.nombre)}</code> → <code>${esc(x.funcion)}()</code><br><code class="def">${esc(x.definicion)}</code></li>`).join("");
  const refs = datos.tablas.flatMap((o) => o.fks.filter((f) => `${f.refEsquema}.${f.refTabla}` === p).map(() => `${o.esquema}.${o.tabla}`));
  const refUnicas = [...new Set(refs)];
  const diag = (apariciones[p] || []).map((i) => `<a href="diagramas/${archivo(i)}">${String(i + 1).padStart(2, "0")} ${esc(D[i].titulo)}</a>`).join(" · ");
  return `<section class="tabla" id="${ancla(p)}" data-buscar="${esc(p + " " + t.columnas.map((c) => c.nombre).join(" "))}">
  <h3>${esc(p)} <span class="meta">${t.columnas.length} columnas · ${t.fks.length} FK · ${t.indices.length} índices · ${t.triggers.length} triggers</span></h3>
  ${t.comentario ? `<p class="coment">${esc(t.comentario)}</p>` : ""}
  ${diag ? `<p class="diag">Diagramas: ${diag}</p>` : ""}
  <div class="scroll"><table class="cols"><thead><tr><th>#</th><th>Columna</th><th>Tipo</th><th>No nulo</th><th>Defecto</th><th>Clave</th><th>Descripción</th></tr></thead><tbody>
${filas}
  </tbody></table></div>
  <div class="grid">
    <div><h4>Restricciones</h4><ul>${restr.join("")}</ul></div>
    <div><h4>Índices</h4><ul>${idx || "<li>—</li>"}</ul></div>
  </div>
  ${trg ? `<h4>Triggers</h4><ul>${trg}</ul>` : ""}
  ${refUnicas.length ? `<p class="small refs">Referenciada por: ${refUnicas.map((r) => `<a href="#${ancla(r)}">${esc(r)}</a>`).join(", ")}</p>` : ""}
</section>`;
}

const toc = ESQ.map((s) => `<li><a href="#esq-${s}"><b>${s}</b></a><ul>${datos.tablas.filter((t) => t.esquema === s).map((t) => `<li><a href="#${ancla(`${t.esquema}.${t.tabla}`)}">${esc(t.tabla)}</a></li>`).join("")}</ul></li>`).join("");
const secciones = ESQ.map((s) => `<h2 id="esq-${s}">Esquema <code>${s}</code> <span class="meta">${datos.tablas.filter((t) => t.esquema === s).length} tablas · ${esc(DESC_ESQ[s])}</span></h2>
${datos.tablas.filter((t) => t.esquema === s).map(seccionTabla).join("\n")}`).join("\n");

const CSS_DOC = `
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
    :root { --paper: ${K.paper}; --paper2: ${K.paper2}; --ink: ${K.ink}; --muted: ${K.muted}; --soft: ${K.soft}; --rule: rgba(17,24,39,0.12); --accent: ${K.accent}; }
    body { font-family: 'Inter', system-ui, sans-serif; background: var(--paper); color: var(--ink); font-size: 14px; line-height: 1.5; }
    a { color: var(--accent); text-decoration: none; } a:hover { text-decoration: underline; }
    code, .mono { font-family: 'Geist Mono', ui-monospace, monospace; font-size: 12px; }
    .eyebrow { font-family: 'Geist Mono', monospace; font-size: 0.66rem; font-weight: 500; letter-spacing: 0.18em; text-transform: uppercase; color: var(--muted); margin-bottom: 0.5rem; }
    h1 { font-family: 'Instrument Serif', serif; font-weight: 400; font-size: 2.1rem; letter-spacing: -0.02em; line-height: 1.15; margin-bottom: 0.5rem; }
    .meta { font-size: 12px; font-weight: 400; color: var(--muted); margin-left: 8px; }
    .small { font-size: 12px; color: var(--muted); }
    .stats { display: flex; flex-wrap: wrap; gap: 8px; margin: 1rem 0 1.5rem; }
    .stats span { background: #fff; border: 1px solid var(--rule); border-radius: 8px; padding: 6px 12px; font-size: 13px; }
    .stats b { font-weight: 600; }
`;

const diccionario = `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Diccionario de datos · Esquema físico · ERP Novatech</title>
  ${FONTS}
  <style>${CSS_DOC}
    .layout { display: grid; grid-template-columns: 260px minmax(0, 1fr); min-height: 100vh; }
    aside { position: sticky; top: 0; height: 100vh; overflow: auto; border-right: 1px solid var(--rule); background: #fff; padding: 20px 16px; font-size: 13px; }
    aside input { width: 100%; padding: 7px 10px; border: 1px solid #d1d5db; border-radius: 8px; font: inherit; margin: 10px 0 14px; }
    aside ul { list-style: none; } aside > ul > li { margin-bottom: 10px; } aside ul ul { margin: 2px 0 0 10px; } aside ul ul a { color: var(--ink); }
    main { padding: 40px 48px 80px; max-width: 1280px; }
    h2 { font-size: 20px; font-weight: 600; margin: 48px 0 12px; padding-top: 8px; border-top: 2px solid var(--ink); }
    .tabla { background: #fff; border: 1px solid var(--rule); border-radius: 10px; padding: 18px 20px; margin: 14px 0; }
    .tabla h3 { font-size: 16px; font-weight: 600; margin-bottom: 4px; }
    .coment { color: var(--muted); margin-bottom: 6px; }
    .diag { font-size: 12px; margin-bottom: 10px; color: var(--muted); }
    .scroll { overflow-x: auto; }
    table.cols { width: 100%; border-collapse: collapse; margin: 8px 0 14px; font-size: 13px; }
    table.cols th { text-align: left; font-weight: 600; font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--muted); border-bottom: 1px solid #d1d5db; padding: 6px 8px; white-space: nowrap; }
    table.cols td { border-bottom: 1px solid var(--rule); padding: 5px 8px; vertical-align: top; }
    table.cols tr:nth-child(even) td { background: rgba(17,24,39,0.02); }
    td.n { color: var(--muted); width: 28px; } td.mono:nth-child(3) { white-space: nowrap; } td.col { font-weight: 600; white-space: nowrap; } td.c { text-align: center; }
    .k { display: inline-block; font-family: 'Geist Mono', monospace; font-size: 10px; border: 1px solid rgba(17,24,39,0.35); border-radius: 3px; padding: 0 4px; line-height: 15px; }
    .k.pk { border-color: var(--accent); color: var(--accent); }
    .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 20px; }
    h4 { font-size: 12px; text-transform: uppercase; letter-spacing: 0.08em; color: var(--muted); margin: 6px 0; }
    .tabla ul { list-style: none; font-size: 13px; } .tabla li { margin: 4px 0; overflow-wrap: anywhere; }
    code.def { color: var(--soft); font-size: 11.5px; }
    .refs { margin-top: 8px; }
    @media (max-width: 900px) { .layout { grid-template-columns: 1fr; } aside { position: static; height: auto; } main { padding: 24px 16px; } .grid { grid-template-columns: 1fr; } }
    @media print { aside { display: none; } .layout { display: block; } .tabla { break-inside: avoid; } main { padding: 0; } }
  </style>
</head>
<body>
<div class="layout">
  <aside>
    <a href="index.html">← Índice del esquema físico</a>
    <input type="search" id="buscar" placeholder="Buscar tabla o columna…" aria-label="Buscar tabla o columna">
    <ul>${toc}</ul>
  </aside>
  <main>
    <p class="eyebrow">Esquema físico · ERP Novatech</p>
    <h1>Diccionario de datos</h1>
    <p class="small">${esc(datos.motor)} · leído del catálogo de la base desplegada el ${datos.generado.slice(0, 10)} · script: <a href="../01_esquema_novatech.sql">01_esquema_novatech.sql</a></p>
    <div class="stats"><span><b>${datos.tablas.length}</b> tablas</span><span><b>${tot.col}</b> columnas</span><span><b>${tot.fk}</b> claves foráneas</span><span><b>${tot.chk}</b> CHECK</span><span><b>${tot.idx}</b> índices</span><span><b>${tot.trg}</b> triggers</span><span><b>${ESQ.length}</b> esquemas</span></div>
${secciones}
  </main>
</div>
<script>
  const q = document.getElementById("buscar");
  q.addEventListener("input", () => {
    const v = q.value.trim().toLowerCase();
    document.querySelectorAll("section.tabla").forEach((s) => { s.style.display = !v || s.dataset.buscar.toLowerCase().includes(v) ? "" : "none"; });
  });
</script>
</body>
</html>
`;
fs.writeFileSync(`${BASE}/diccionario.html`, diccionario);

// ---------- Índice ----------
const MODS = [...new Set(D.map((d) => d.mod))];
const indice = `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Esquema físico · ERP Novatech</title>
  ${FONTS}
  <style>${CSS_DOC}
    main { max-width: 1040px; margin: 0 auto; padding: 48px 32px 80px; }
    p.lead { color: var(--muted); max-width: 72ch; }
    h2 { font-size: 13px; text-transform: uppercase; letter-spacing: 0.12em; color: var(--muted); font-weight: 600; margin: 32px 0 10px; }
    .cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 10px; }
    .card { display: block; background: #fff; border: 1px solid var(--rule); border-radius: 10px; padding: 14px 16px; color: var(--ink); }
    .card:hover { border-color: var(--accent); text-decoration: none; }
    .card b { display: block; font-weight: 600; margin-bottom: 4px; } .card .num { font-family: 'Geist Mono', monospace; color: var(--accent); font-size: 12px; }
    .card small { color: var(--muted); font-size: 12px; display: block; }
    .doc { display: flex; gap: 10px; flex-wrap: wrap; margin-top: 8px; }
    .doc a { background: var(--accent); color: #fff; border-radius: 8px; padding: 8px 14px; font-weight: 500; }
    .doc a.sec { background: #fff; color: var(--ink); border: 1px solid var(--rule); }
  </style>
</head>
<body>
<main>
  <p class="eyebrow">ERP Novatech · Sistemas de Información Integrados · UPAO 2026-20</p>
  <h1>Esquema físico de la base de datos</h1>
  <p class="lead">Modelo físico de la base PostgreSQL desplegada en Supabase, leído de su catálogo: tablas, columnas con sus tipos SQL, claves primarias, foráneas y únicas, restricciones CHECK, índices y triggers. La base es demasiado grande para un solo diagrama legible, así que se divide en ${D.length} diagramas por subsistema (máximo 5 tablas cada uno, con las claves foráneas trazadas de columna a columna) y un diccionario de datos completo.</p>
  <div class="stats"><span><b>${datos.tablas.length}</b> tablas</span><span><b>${tot.col}</b> columnas</span><span><b>${tot.fk}</b> claves foráneas (${todas.length - faltan.length} dibujadas)</span><span><b>${tot.chk}</b> CHECK</span><span><b>${tot.idx}</b> índices</span><span><b>${tot.trg}</b> triggers</span></div>
  <div class="doc"><a href="diccionario.html">Diccionario de datos completo</a><a class="sec" href="../01_esquema_novatech.sql">Script de la base de datos</a><a class="sec" href="esquema.json">esquema.json</a></div>
  ${MODS.map((m) => `<h2>${esc(m)}</h2><div class="cards">${resumen.filter((r) => r.d.mod === m).map((r) => `<a class="card" href="diagramas/${archivo(r.i)}"><span class="num">${String(r.i + 1).padStart(2, "0")}</span><b>${esc(r.d.titulo)}</b><small>${esc(r.tablas.join(" · "))}</small><small>${r.fks} FK</small></a>`).join("")}</div>`).join("\n  ")}
</main>
</body>
</html>
`;
fs.writeFileSync(`${BASE}/index.html`, indice);
if (fallos) process.exit(1);
