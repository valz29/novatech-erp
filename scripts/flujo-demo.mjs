// Recorre el flujo entre módulos contra la BD real: node scripts/flujo-demo.mjs PED-0004
import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "";
const call = async (m, ruta, body) => {
  const r = await api(new Request("http://x/api" + ruta, { method: m, headers: { cookie, "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0];
  const data = await r.json(); console.log(String(r.status).padEnd(4), m, ruta.padEnd(34), JSON.stringify(data).slice(0, 150)); return data;
};
const como = (correo) => call("POST", "/login", { correo, clave: "Novatech2026" });
const ped = process.argv[2] || "PED-0004";

await como("ana.quispe@novatech.pe");
await call("POST", `/pedidos/${ped}/accion`, { accion: "enviar_pago" });
await call("POST", `/pedidos/${ped}/accion`, { accion: "confirmar" });               // debe fallar: sin pago
await call("POST", "/pagos", { pedido: ped, importe: 1, metodo: "TARJETA", ref: "x" }); // debe fallar: sin permiso m4
await como("carla.vega@novatech.pe");
const d = await call("GET", "/datos");
const total = d.pedidos.find((p) => p.cod === ped).total;
await call("POST", "/pagos", { pedido: ped, importe: total, metodo: "TARJETA", ref: "IZI-90001" });
await call("POST", "/pagos", { pedido: ped, importe: total, metodo: "TARJETA", ref: "IZI-90002" }); // debe fallar: supera total
await call("POST", "/comprobantes", { pedido: ped, tipo: "BOLETA", serie: "B001" });
await como("ana.quispe@novatech.pe");
await call("POST", `/pedidos/${ped}/accion`, { accion: "confirmar" });
await como("jorge.alva@novatech.pe");
await call("POST", `/pedidos/${ped}/embalar`, {});
await call("POST", "/despachos", { pedido: ped, transportista: "Olva Courier", guia: "OLV-55821" });
const k = await call("GET", "/datos");
console.log("pedido:", k.pedidos.find((p) => p.cod === ped).estado, "| kárdex salidas:", k.kardex.filter((m) => m.tipo === "SALIDA").slice(-2).map((m) => m.prod + " " + m.cant + " saldo " + m.saldo).join(", "));
process.exit(0);
