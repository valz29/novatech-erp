// Prueba integral de los bloques finales contra la BD real: node scripts/probar-bloques-finales.mjs
import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "", fallos = 0;
const call = async (m, ruta, body, esperado, headers = {}) => {
  const r = await api(new Request("http://x/api" + ruta, { method: m, headers: { cookie, "content-type": "application/json", ...headers }, body: body && m !== "GET" ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0];
  const d = await r.json();
  const ok = esperado ? r.status === esperado : r.status < 300; if (!ok) fallos++;
  console.log(ok ? "  ok " : "  XX ", String(r.status).padEnd(4), m.padEnd(4), ruta.slice(0, 44).padEnd(44), JSON.stringify(d).slice(0, 120));
  return d;
};
const como = (correo, clave = "Novatech2026") => call("POST", "/login", { correo, clave });
const hoy = new Date().toISOString().slice(0, 10), mas = (d) => new Date(Date.now() + d * 864e5).toISOString().slice(0, 10);

console.log("— Permisos desde la BD y datos");
let d = await como("sofia.paredes@novatech.pe");
console.log("    módulos admin:", d.user.modulos.join(","));
d = await call("GET", "/datos");
console.log("    claves nuevas:", ["devoluciones", "reembolsos", "transferencias", "conteos", "sugerencias", "campanias", "promociones", "diferencias", "importaciones", "matrizPermisos"].map((k) => `${k}:${Array.isArray(d[k]) ? d[k].length : d[k]}`).join(" "));

console.log("— Bloque 1 · Pedidos");
const promo = await call("POST", "/maestros/promociones", { nombre: "Semana del periférico", tipo_beneficio: "PORCENTUAL", valor_beneficio: 10, prioridad: 1, fecha_hora_inicio: hoy + "T00:00", fecha_hora_fin: mas(20) + "T23:59", acumulable: true });
const p1 = await call("POST", "/pedidos", { cod_cliente: "CLI-002", modalidad: "RETIRO", lineas: [{ cod: "PRD-003", cant: 1 }], promocion: promo.id });
await call("POST", `/pedidos/${p1.cod}/editar`, { cod_cliente: "CLI-002", modalidad: "RETIRO", lineas: [{ cod: "PRD-003", cant: 2 }, { cod: "PRD-002", cant: 1 }], promocion: promo.id });
d = await call("GET", "/datos");
const pe = d.pedidos.find((x) => x.cod === p1.cod); console.log(`    ${p1.cod}: subtotal ${pe.subtotal} descuento ${pe.descuento} total ${pe.total} líneas ${pe.lineas.length}`);
await call("POST", "/pedidos/PED-0004/entregar", { referencia: "Recibió Rosa Medina, DNI verificado" });
await call("POST", "/pedidos/PED-0004/entregar", { referencia: "otra vez" }, 400);
const dev = await call("POST", "/devoluciones", { pedido: "PED-0004", motivo: "Producto defectuoso", descripcion: "El teclado tiene teclas que no responden", lineas: [{ linea: 2, cant: 1 }] });
await call("POST", "/devoluciones", { pedido: "PED-0004", motivo: "Otro", lineas: [{ linea: 2, cant: 5 }] }, 422);
await call("POST", `/devoluciones/${dev.cod}/recepcion`, { almacen: "ALM-TRU", lineas: [{ linea: 1, cant: 1, condicion: "REINTEGRABLE" }] });
d = await call("GET", "/datos");
const cand = d.candidatosReembolso.find((x) => x.devolucion === dev.cod); console.log("    candidato a reembolso:", JSON.stringify(cand));
const rmb = await call("POST", "/reembolsos", { pedido: "PED-0004", origen: "DEVOLUCION", devolucion: dev.cod, importe: cand.importe });
await call("POST", `/reembolsos/${rmb.cod}/abonar`, { importe: cand.importe, metodo: "TRANSFERENCIA", ref: "DEV-TRF-1001", cuenta: "CTA-BCP-01" });

console.log("— Bloque 1 · Inventario y compras");
await call("POST", "/inventario/movimientos", { producto: "PRD-005", almacen: "ALM-TRU", tipo: "ENTRADA", cantidad: 3, motivo: "Unidades halladas en exhibición" });
await call("POST", "/inventario/movimientos", { producto: "PRD-005", almacen: "ALM-TRU", tipo: "SALIDA", cantidad: 999, motivo: "Prueba de stock insuficiente" }, 422);
const cnt = await call("POST", "/inventario/conteos", { producto: "PRD-002", almacen: "ALM-TRU", contada: 95, observacion: "Conteo cíclico de fin de mes" });
await call("POST", `/inventario/conteos/${cnt.cod}/confirmar`, {});
await call("POST", "/inventario/transferencias", { producto: "PRD-003", origen: "ALM-LIM", destino: "ALM-TRU", cantidad: 5, motivo: "Reforzar stock de Trujillo" });
const ocb = await call("POST", "/ordenes", { ruc: "20598765432", almacen: "ALM-LIM", entrega: mas(10), lineas: [{ prod: "PRD-001", cant: 5, precio: 108.5, oferta: "OFE-002" }], borrador: true });
await call("POST", `/ordenes/${ocb.cod}/editar`, { entrega: mas(12), lineas: [{ prod: "PRD-001", cant: 8, precio: 108.5, oferta: "OFE-002" }] });
await call("POST", `/ordenes/${ocb.cod}/confirmar`, {});

console.log("— Bloque 2 · CRM y seguridad");
const cam = await call("POST", "/campanias", { nombre: "Navidad periféricos", objetivo: "Impulsar teclados y mouse en diciembre", contenido: "10 % en periféricos con NAVIDAD25", canal: "CAN-MAIL", inicio: hoy, fin: mas(25), cupon: "NAVIDAD25", productos: ["PRD-003", "PRD-004"] });
const aud = await call("GET", `/ia/audiencia?campania=${cam.cod}`);
const sel = await call("POST", `/campanias/${cam.cod}/audiencia`, { clientes: aud.map((x) => x.cod) });
await call("POST", `/campanias/${cam.cod}/programar`, {});
await call("POST", `/campanias/${cam.cod}/ejecutar`, {});
await call("POST", "/tickets/TCK-0002/asignar", { usuario: "USR-007" });
await call("POST", "/tickets/TCK-0002/seguimiento", { comentario: "El cliente indica que aún tiene dudas sobre la garantía", estado: "ABIERTO" });
await call("POST", "/tickets/TCK-0002/seguimiento", { comentario: "Se explicó la garantía de 12 meses y se envió el certificado", estado: "RESUELTO" });
const perm = d.matrizPermisos.find((x) => x.cod_rol === "ROL-VEN");
await call("POST", "/permisos", { rol: "ROL-VEN", modulos: [...perm.modulos, "m2"] });
await call("POST", "/permisos", { rol: "ROL-VEN", modulos: perm.modulos });
await call("POST", "/permisos", { rol: "ROL-ADM", modulos: ["m1"] }, 400);
const aud2 = await call("GET", "/auditoria?modulo=crm&texto=campaña");
console.log("    auditoría filtrada (crm, «campaña»):", aud2.length, "registros");
const tmp = await call("POST", "/usuarios/USR-008/restablecer", {});
await como("lucia.torres@novatech.pe", tmp.temporal);
await call("POST", "/clave", { actual: tmp.temporal, nueva: "corta" }, 400);
await call("POST", "/clave", { actual: tmp.temporal, nueva: "Ventas2026" });
await call("POST", "/recuperar", { correo: "noexiste@novatech.pe" });

console.log("— Bloque 3 · Integración, conciliación y reportes");
await como("sofia.paredes@novatech.pe");
const pedidoWeb = { id_externo: "WEB-" + Date.now(), cliente: { tipo_documento: "DNI", numero_documento: "70112233", nombre: "Carmen Salas Ruiz", correo: "carmen.salas@mail.com", telefono: "955100200" },
  modalidad: "DOMICILIO", direccion: "Av. Larco 1200, Trujillo", lineas: [{ sku: "AUD-BT-500", cantidad: 1 }, { sku: "ACC-CBL-USBC", cantidad: 2 }] };
await call("POST", "/tienda/pedidos", { pedidos: [pedidoWeb] }, 401, { "x-api-key": "mala" });
const t1 = await call("POST", "/tienda/pedidos", { pedidos: [pedidoWeb] }, 200, { "x-api-key": process.env.TIENDA_API_KEY });
const t2 = await call("POST", "/importaciones/tienda", { pedidos: [pedidoWeb, { id_externo: "WEB-MALO", cliente: { numero_documento: "1", nombre: "X" }, lineas: [{ sku: "NOEXISTE", cantidad: 1 }] }] });
console.log(`    tienda: 1ª vez creados ${t1.creados.length}; 2ª vez duplicados ${t2.duplicados.length}, errores ${t2.errores.length}`);
const imp = await call("POST", "/importaciones/banco", { cuenta: "CTA-BCP-01", archivo: "extracto_dic.csv", filas: [
  { fecha: hoy, concepto: "Abono pasarela IZI lote 9001", importe: "393.90", referencia: "IZI-90001" },
  { fecha: hoy, concepto: "ITF y portes", importe: "-7.50", referencia: "" }] });
await call("POST", "/importaciones/banco", { cuenta: "CTA-BCP-01", filas: [{ fecha: "30/11/2026", concepto: "mal", importe: "x" }] }, 400);
d = await call("GET", "/datos");
const mov = d.movBanco.find((m) => m.concepto === "ITF y portes" && m.estado !== "Conciliado");
const dif = await call("POST", "/diferencias", { mov: mov.cod, tipo: "SOLO_BANCO" });
await call("POST", `/diferencias/${dif.cod}/resolver`, { forma: "REGISTRAR_OPERACION", categoria: "Gastos bancarios", motivo: "Cargo de ITF del banco no registrado en el ERP" });
for (const t of ["ingresos-egresos", "ventas-producto", "cobros", "cuentas-pagar", "inventario"]) {
  const r = await call("GET", `/reportes?tipo=${t}&desde=2026-11-01&hasta=${hoy}`);
  console.log(`    reporte ${t}: ${r.filas.length} filas, total ${r.total}`);
}

console.log("— Bloque 4 · IA base");
const panel = await call("GET", "/ia/panel");
console.log("    demanda:", panel.demanda.slice(0, 3).map((p) => `${p.cod} ${p.semanal}/sem MAE ${p.mae} vs ingenuo ${p.maeIngenuo}`).join(" | "));
console.log("    riesgos:", panel.riesgos.map((r) => `${r.cod}:${r.nivel}(${r.cobertura})`).join(" "), "| compras:", panel.compras.length, "| transfer:", panel.transfer.length, "| promos:", panel.promos.length);
console.log("    flujo neto prox. 4 sem:", panel.flujo.pronNeto.join(", "), "| inusuales:", panel.inusuales.length, "| segmentos:", panel.segmentos.map((s) => s.segmento).join(","));
for (const f of ["pronosticos", "reposicion", "transferencias", "alertas", "flujo", "segmentos"]) await call("POST", "/ia/ejecutar", { funcion: f });
for (const q of ["¿Cómo va el PED-0004?", "¿Cuánto stock hay de teclado mecánico?", "pronóstico de audífonos", "¿Cuánto vendimos?", "cuentas por pagar vencidas", "tickets abiertos", "hola"]) {
  const r = await call("POST", "/ia/asistente", { pregunta: q });
  console.log("      »", q, "→", r.respuesta.slice(0, 110));
}
await como("ana.quispe@novatech.pe");
const r = await call("POST", "/ia/asistente", { pregunta: "cuentas por pagar vencidas" });
console.log("      » (Ventas) cuentas por pagar →", r.respuesta);
await call("POST", "/ia/ejecutar", { funcion: "alertas" }, 403);
console.log(fallos ? `\n${fallos} verificación(es) fallaron` : "\nTodas las verificaciones pasaron");
process.exit(fallos ? 1 : 0);
