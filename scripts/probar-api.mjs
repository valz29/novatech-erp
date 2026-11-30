// Prueba rápida de la API sin navegador: node scripts/probar-api.mjs
import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "";
export async function llamar(metodo, ruta, body) {
  const r = await api(new Request("http://x/api" + ruta, { method: metodo, headers: { cookie, "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0];
  return { status: r.status, data: await r.json() };
}
const [, , correo = "sofia.paredes@novatech.pe"] = process.argv;
console.log("login", (await llamar("POST", "/login", { correo, clave: "Novatech2026" })).status);
const d = await llamar("GET", "/datos");
console.log("datos", d.status, Object.fromEntries(Object.entries(d.data).map(([k, v]) => [k, Array.isArray(v) ? v.length : typeof v])));
if (process.argv[3] === "full") console.log(JSON.stringify(d.data, null, 1).slice(0, 4000));
process.exit(0);
