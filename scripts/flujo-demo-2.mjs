import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "";
const call = async (m, ruta, body) => {
  const r = await api(new Request("http://x/api" + ruta, { method: m, headers: { cookie, "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0];
  const data = await r.json(); console.log(String(r.status).padEnd(4), m, ruta.padEnd(34), JSON.stringify(data).slice(0, 170)); return data;
};
const como = (correo) => call("POST", "/login", { correo, clave: "Novatech2026" });
await como("patricia.gomez@novatech.pe");
const oc = await call("POST", "/ordenes", { ruc: "20512345678", almacen: "ALM-TRU", entrega: "2026-12-10", lineas: [{ prod: "PRD-001", cant: 30, precio: 110, oferta: "OFE-001" }] });
await call("POST", `/ordenes/${oc.cod}/decision`, { resultado: "RECHAZADA" });            // debe fallar: rechazo sin motivo
await call("POST", `/ordenes/${oc.cod}/decision`, { resultado: "APROBADA", motivo: "Stock crítico para campaña" });
await call("POST", `/ordenes/${oc.cod}/decision`, { resultado: "APROBADA" });            // debe fallar: ya no está pendiente
await como("carla.vega@novatech.pe");
const d = await call("GET", "/datos");
console.log(d.movBanco.map((m) => `${m.cod} ${m.estado} ${m.sugerido}`).join(" | "));
const dif = d.movBanco.find((m) => m.cod === "MBK-0004");
if (dif && dif.estado !== "Conciliado") await call("POST", "/conciliaciones", { mov: "MBK-0004", motivo: "Comisión bancaria de noviembre" });
await como("renato.cruz@novatech.pe");
const t = await call("POST", "/tickets", { cod_cliente: "CLI-004", pedido: "PED-0004", prioridad: "MEDIA", asunto: "Consulta por entrega", descripcion: "La clienta pregunta cuándo llega su pedido." });
await call("POST", `/tickets/${t.cod}/seguimiento`, { comentario: "Su pedido salió con Olva, guía OLV-55821.", estado: "RESUELTO" });
await call("POST", "/clientes/CLI-001/consentimiento", { canal: "whatsapp", acepta: false });  // debe fallar: canal preferido
await call("POST", "/clientes/CLI-001/consentimiento", { canal: "sms", acepta: true });
await call("POST", "/clientes/CLI-001/datos", { motivo: "Verificar dirección de entrega" });
await como("sofia.paredes@novatech.pe");
const a = await call("GET", "/datos");
console.log("auditoría:", a.auditoria.slice(0, 5).map((x) => x.accion).join(" · "));
process.exit(0);
