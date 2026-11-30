// Crea el sitio en Netlify (si no existe), carga las variables de .env sin mostrarlas y despliega a producción.
// Uso: node scripts/desplegar.mjs [nombre-del-sitio]
import { execFileSync } from "child_process";
import fs from "fs";

const nombre = process.argv[2] || "novatech-erp-upao";
const win = process.platform === "win32";
const netlify = (args, opts = {}) => execFileSync(win ? "npx.cmd" : "npx", ["netlify", ...args], { encoding: "utf8", shell: win, ...opts });

const vinculado = () => { try { return !!JSON.parse(fs.readFileSync(".netlify/state.json", "utf8")).siteId; } catch { return false; } };
if (!vinculado()) {
  const cuentas = JSON.parse(netlify(["api", "listAccountsForUser"]));
  const slug = cuentas[0].slug;
  console.log(`Creando el sitio "${nombre}" en el equipo ${slug}…`);
  netlify(["sites:create", "--name", nombre, "--account-slug", slug], { stdio: "inherit" });
} else console.log("El directorio ya está vinculado a un sitio de Netlify.");

const env = Object.fromEntries(fs.readFileSync(".env", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
for (const [k, v] of Object.entries(env)) {
  if (!v) continue;
  netlify(["env:set", k, v], { stdio: ["ignore", "ignore", "inherit"] }); // no se imprime el valor
  console.log(`Variable ${k} configurada.`);
}
console.log("Desplegando a producción…");
netlify(["deploy", "--prod", "--dir", "public", "--functions", "netlify/functions"], { stdio: "inherit" });
