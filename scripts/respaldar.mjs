// Respaldo completo de la base desplegada (estructura + datos) con pg_dump, en formato comprimido.
// Uso: node scripts/respaldar.mjs            → respaldos/novatech_AAAA-MM-DD_HHMM.dump
//      RESPALDO_DIR=D:/Drive/Novatech node scripts/respaldar.mjs   → guarda en otra carpeta (p. ej. la de Google Drive)
// Conserva los últimos 7 respaldos de la carpeta. Requiere PostgreSQL 17+ (pg_dump) y .env. No imprime la contraseña.
// IMPORTANTE: el respaldo contiene datos personales de clientes y hashes de contraseñas. No subirlo a un repositorio público.
import { spawnSync } from "child_process";
import fs from "fs";
import path from "path";

const env = Object.fromEntries(fs.readFileSync(".env", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const bin = (n) => process.env.PG_BIN ? path.join(process.env.PG_BIN, n) : process.platform === "win32" ? `C:/Program Files/PostgreSQL/18/bin/${n}.exe` : n;
const dir = process.env.RESPALDO_DIR || "respaldos";
const CONSERVAR = Number(process.env.RESPALDO_CONSERVAR || 7);
const esquemas = ["seguridad", "ventas", "inventario", "compras", "finanzas", "crm", "ia", "poblacion"];

fs.mkdirSync(dir, { recursive: true });
const d = new Date(), p2 = (n) => String(n).padStart(2, "0");
const nombre = `novatech_${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}_${p2(d.getHours())}${p2(d.getMinutes())}.dump`;
const salida = path.join(dir, nombre);

const r = spawnSync(bin("pg_dump"), ["-h", env.DB_HOST, "-p", "5432", "-U", `${env.DB_USER}.${env.DB_PROJECT_REF}`, "-d", "postgres",
  "--format=custom", "--compress=6", "--no-owner", "--no-privileges", "--enable-row-security", ...esquemas.flatMap((s) => ["-n", s]), "-f", salida],
  { env: { ...process.env, PGPASSWORD: env.DB_PASSWORD, PGSSLMODE: "require" }, encoding: "utf8" });
if (r.status !== 0) { console.error(r.stderr); try { fs.unlinkSync(salida); } catch {} process.exit(1); }

// Comprobar que el archivo es legible y contiene las tablas
const l = spawnSync(bin("pg_restore"), ["--list", salida], { encoding: "utf8" });
const tablas = (l.stdout.match(/ TABLE DATA /g) || []).length;
if (l.status !== 0 || tablas < 72) { console.error(`Respaldo inválido: ${tablas} tablas con datos (se esperaban 72)`); process.exit(1); }

// Rotación
const viejos = fs.readdirSync(dir).filter((f) => /^novatech_.*\.dump$/.test(f)).sort().reverse().slice(CONSERVAR);
for (const f of viejos) fs.unlinkSync(path.join(dir, f));
console.log(`Respaldo: ${salida} (${(fs.statSync(salida).size / 1024).toFixed(0)} KB, ${tablas} tablas con datos). Eliminados por rotación: ${viejos.length}`);
