// Genera documentación de la BD con SchemaSpy → db/schemaspy  (requiere Java, Graphviz y los .jar en tools/)
// Uso: node scripts/schemaspy.mjs   (lee .env; no imprime credenciales)
import fs from "fs";
import { spawnSync } from "child_process";
const env = Object.fromEntries(fs.readFileSync(".env", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const r = spawnSync("java", ["-jar", "tools/schemaspy.jar", "-t", "pgsql", "-dp", "tools/postgresql.jar",
  "-host", env.DB_HOST, "-port", "5432", "-db", "postgres", "-u", `${env.DB_USER}.${env.DB_PROJECT_REF}`, "-p", env.DB_PASSWORD,
  "-connprops", "tools/conn.properties", "-schemas", "seguridad,ventas,inventario,compras,finanzas,crm,ia",
  "-o", "db/schemaspy", "-vizjs", "-noviews"], { encoding: "utf8", env: { ...process.env, PATH: `${process.env.PATH};C:\Users\avrg2\scoop\shims` } });
const t = (r.stdout + r.stderr).split("\n").filter((l) => !/password|-p /i.test(l));
console.log(t.slice(-25).join("\n"));
process.exit(r.status ?? 1);
