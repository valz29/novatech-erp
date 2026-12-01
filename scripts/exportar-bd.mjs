// Genera los scripts de la base de datos con pg_dump (estructura y datos): node scripts/exportar-bd.mjs
// Requiere PostgreSQL 17+ instalado (pg_dump) y las variables de .env. La contraseña no se muestra.
import { spawnSync } from "child_process";
import fs from "fs";
import { limpiar } from "./limpiar-sql.mjs"; // quita los comentarios de relleno de pg_dump

const env = Object.fromEntries(fs.readFileSync(".env", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const pgDump = process.env.PG_DUMP || (process.platform === "win32" ? "C:/Program Files/PostgreSQL/18/bin/pg_dump.exe" : "pg_dump");
const esquemas = ["seguridad", "ventas", "inventario", "compras", "finanzas", "crm", "ia", "poblacion"];
const base = ["-h", env.DB_HOST, "-p", "5432", "-U", `${env.DB_USER}.${env.DB_PROJECT_REF}`, "-d", "postgres", "--no-owner", "--no-privileges", ...esquemas.flatMap((s) => ["-n", s])];
const correr = (args) => {
  const r = spawnSync(pgDump, [...base, ...args], { env: { ...process.env, PGPASSWORD: env.DB_PASSWORD, PGSSLMODE: "require" }, encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  if (r.status !== 0) { console.error(r.stderr); process.exit(1); }
  return r.stdout.replace(/^\\(un)?restrict .*$/gm, ""); // líneas internas de pg_dump 17+ que no son SQL estándar
};
const fecha = new Date().toISOString().slice(0, 10);

const estructura = correr(["--schema-only"]);
fs.writeFileSync("db/01_esquema_novatech.sql",
`-- =====================================================================
-- ERP Novatech · Script de la base de datos (estructura)
-- Sistemas de Información Integrados · UPAO 2026-20 · generado el ${fecha}
-- Esquemas: ${esquemas.join(", ")}
-- Tablas, claves, restricciones, índices, secuencias, funciones y triggers
-- del modelo relacional desplegado en Supabase (PostgreSQL 17).
-- Ejecutar sobre una base PostgreSQL vacía. Después: 02_poblacion_datos.sql.
-- =====================================================================

-- Rol que usa la API del prototipo (la política de seguridad de credenciales lo nombra).
-- Se crea sin contraseña ni inicio de sesión; en producción se le asignan aparte.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'erp_api') THEN CREATE ROLE erp_api NOLOGIN; END IF;
END $$;
${estructura}`);

const datos = correr(["--data-only", "--column-inserts", "--enable-row-security"]);
fs.writeFileSync("db/02_poblacion_datos.sql",
`-- =====================================================================
-- ERP Novatech · Script de población de la base de datos (datos)
-- Sistemas de Información Integrados · UPAO 2026-20 · generado el ${fecha}
-- INSERT de todos los registros de la base desplegada, en orden de dependencias.
--
-- Los triggers del modelo validan cada fila y calculan valores derivados; para
-- cargar una copia exacta se desactivan durante la carga (requiere superusuario):
SET session_replication_role = replica;
-- Para poblar respetando todas las reglas, usar en su lugar
-- 03_procedimiento_poblacion.sql (CALL poblacion.sp_poblar_novatech).
-- Las contraseñas de los usuarios de demostración están guardadas como hash bcrypt.
-- =====================================================================
${datos}
SET session_replication_role = DEFAULT;
`);
for (const f of ["db/01_esquema_novatech.sql", "db/02_poblacion_datos.sql"]) fs.writeFileSync(f, limpiar(fs.readFileSync(f, "utf8")));
const n = (t, re) => (t.match(re) || []).length;
console.log(`01_esquema_novatech.sql: ${n(estructura, /^CREATE TABLE/gm)} tablas, ${n(estructura, /^CREATE FUNCTION|^CREATE PROCEDURE/gm)} funciones/procedimientos, ${n(estructura, /^CREATE TRIGGER/gm)} triggers`);
console.log(`02_poblacion_datos.sql: ${n(datos, /^INSERT INTO/gm)} INSERT`);
