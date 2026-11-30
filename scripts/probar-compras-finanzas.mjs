// Ciclo compra → recepción → factura → conciliación → pago: node scripts/probar-compras-finanzas.mjs
import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "";
const call = async (m, ruta, body) => {
  const r = await api(new Request("http://x/api" + ruta, { method: m, headers: { cookie, "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0];
  const d = await r.json(); if (m !== "GET") console.log(String(r.status).padEnd(4), ruta.padEnd(38), JSON.stringify(d).slice(0, 170)); return d;
};
const como = (correo) => call("POST", "/login", { correo, clave: "Novatech2026" });
let d;
const hoy = new Date().toISOString().slice(0, 10), mas = (d) => new Date(Date.now() + d * 864e5).toISOString().slice(0, 10);

const soloFinanzas = process.argv[2];
let oc = { cod: soloFinanzas };
if (!soloFinanzas) {
await como("patricia.gomez@novatech.pe");
const sol = await call("POST", "/solicitudes", { producto: "PRD-004", almacen: "ALM-TRU", cantidad: 15, motivo: "Mouse sin stock en Trujillo" });
oc = await call("POST", "/ordenes", { ruc: "20512345678", almacen: "ALM-TRU", entrega: mas(5), lineas: [{ prod: "PRD-004", cant: 15, precio: 51, oferta: "OFE-004", sol: sol.cod }] });
await call("POST", `/ordenes/${oc.cod}/recepcion`, { lineas: [{ linea: 1, conforme: 5 }] });              // debe fallar: no enviada
await call("POST", `/ordenes/${oc.cod}/enviar`, { referencia: "Correo a ventas@tecnosur" });
await call("POST", `/ordenes/${oc.cod}/recepcion`, { lineas: [{ linea: 1, conforme: 12, defectuosa: 3 }] }); // debe fallar: falta incidencia
await call("POST", `/ordenes/${oc.cod}/recepcion`, { lineas: [{ linea: 1, conforme: 12, defectuosa: 3, incidencia: "3 unidades con la caja abierta y el cable dañado" }] });
await call("POST", `/ordenes/${oc.cod}/recepcion`, { lineas: [{ linea: 1, conforme: 5 }] });              // debe fallar: excede lo pendiente
d = await call("GET", "/datos");
console.log("   solicitud:", d.solicitudes.find((s) => s.cod === sol.cod).estado, "| orden:", d.ordenes.find((o) => o.cod === oc.cod).estado,
  "| kárdex PRD-004:", d.kardex.filter((k) => k.prod === "PRD-004").map((k) => `${k.tipo} ${k.cant} saldo ${k.saldo}`).join(", "));
await call("POST", `/ordenes/${oc.cod}/cerrar`, {});
}
const nro = "F001-" + String(Date.now()).slice(-7);

await como("carla.vega@novatech.pe");
await call("POST", "/facturas", { orden: oc.cod, numero: nro, emision: hoy, vencimiento: mas(30), lineas: [{ linea: 1, cant: 15, precio: 51 }] }); // debe fallar: más de lo recibido
await call("POST", "/facturas", { orden: oc.cod, numero: nro, emision: hoy, vencimiento: mas(30), lineas: [{ linea: 1, cant: 12, precio: 55 }] , numero: nro + "9" }).then(async (f) => f.cod && call("POST", `/facturas/${f.cod}/conciliar`, {}).then((r) => call("POST", `/facturas/${f.cod}/resolver`, { aceptar: false, motivo: "Precio distinto al pactado en la orden" })));
const f1 = await call("POST", "/facturas", { orden: oc.cod, numero: nro, emision: hoy, vencimiento: mas(30), lineas: [{ linea: 1, cant: 12, precio: 51 }] });
const c1 = await call("POST", `/facturas/${f1.cod}/conciliar`, {});
await call("POST", `/cxp/${c1.cxp}/pagar`, { importe: 9999, cuenta: "CTA-BCP-01", metodo: "TRANSFERENCIA", ref: "TRF-1" }); // debe fallar: supera saldo
await call("POST", `/cxp/${c1.cxp}/pagar`, { importe: 300, cuenta: "CTA-BCP-01", metodo: "TRANSFERENCIA", ref: "TRF-70011" });
d = await call("GET", "/datos");
const saldo = d.cxp.find((c) => c.cod === c1.cxp).saldo;
await call("POST", `/cxp/${c1.cxp}/pagar`, { importe: saldo, cuenta: "CTA-BCP-01", metodo: "TRANSFERENCIA", ref: "TRF-70012" });
await call("POST", "/movimientos", { sentido: "EGRESO", categoria: "Servicios", concepto: "Hosting y dominio", importe: 120, cuenta: "CTA-BCP-01", metodo: "TARJETA", ref: "VISA-889" });
d = await call("GET", "/datos");
console.log("   cxp:", d.cxp.map((c) => `${c.cod} ${c.estado} saldo ${c.saldo}`).join(" | "));
console.log("   operaciones:", d.operaciones.slice(0, 4).map((o) => `${o.cod} ${o.tipo} ${o.sentido} ${o.importe}`).join(" | "));
process.exit(0);
