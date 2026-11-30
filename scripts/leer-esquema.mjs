// Lee el esquema físico de la BD desplegada (catálogo de PostgreSQL) y lo guarda en db/esquema-fisico/esquema.json
// Uso: node scripts/leer-esquema.mjs   (requiere .env; no imprime credenciales)
import fs from "fs";
import postgres from "postgres";

const env = Object.fromEntries(fs.readFileSync(".env", "utf8").split(/\r?\n/).filter((l) => l.includes("=")).map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const sql = postgres({ host: env.DB_HOST, port: 5432, database: "postgres", username: `${env.DB_USER}.${env.DB_PROJECT_REF}`, password: env.DB_PASSWORD, ssl: "require", prepare: false, max: 2 });
const ESQUEMAS = ["seguridad", "ventas", "inventario", "compras", "finanzas", "crm", "ia"];

const tablas = await sql`
  select n.nspname esquema, c.relname tabla, obj_description(c.oid, 'pg_class') comentario, c.oid
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where c.relkind = 'r' and n.nspname in ${sql(ESQUEMAS)} order by 1, 2`;
const columnas = await sql`
  select n.nspname esquema, c.relname tabla, a.attnum orden, a.attname columna, format_type(a.atttypid, a.atttypmod) tipo,
         a.attnotnull no_nulo, pg_get_expr(d.adbin, d.adrelid) defecto, a.attidentity identidad, a.attgenerated generada,
         col_description(c.oid, a.attnum) comentario
  from pg_attribute a join pg_class c on c.oid = a.attrelid join pg_namespace n on n.oid = c.relnamespace
  left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
  where c.relkind = 'r' and n.nspname in ${sql(ESQUEMAS)} and a.attnum > 0 and not a.attisdropped order by 1, 2, 3`;
const restricciones = await sql`
  select n.nspname esquema, c.relname tabla, k.conname nombre, k.contype tipo, pg_get_constraintdef(k.oid) definicion,
         (select array_agg(a.attname order by x.ord) from unnest(k.conkey) with ordinality x(num, ord) join pg_attribute a on a.attrelid = k.conrelid and a.attnum = x.num) columnas,
         fn.nspname ref_esquema, fc.relname ref_tabla,
         (select array_agg(a.attname order by x.ord) from unnest(k.confkey) with ordinality x(num, ord) join pg_attribute a on a.attrelid = k.confrelid and a.attnum = x.num) ref_columnas,
         k.confdeltype al_borrar, k.confupdtype al_actualizar
  from pg_constraint k join pg_class c on c.oid = k.conrelid join pg_namespace n on n.oid = c.relnamespace
  left join pg_class fc on fc.oid = k.confrelid left join pg_namespace fn on fn.oid = fc.relnamespace
  where n.nspname in ${sql(ESQUEMAS)} order by 1, 2, 3`;
const indices = await sql`
  select n.nspname esquema, t.relname tabla, i.relname nombre, ix.indisunique unico, ix.indisprimary primario, pg_get_indexdef(i.oid) definicion
  from pg_index ix join pg_class i on i.oid = ix.indexrelid join pg_class t on t.oid = ix.indrelid join pg_namespace n on n.oid = t.relnamespace
  where n.nspname in ${sql(ESQUEMAS)} order by 1, 2, 3`;
const triggers = await sql`
  select n.nspname esquema, c.relname tabla, t.tgname nombre, p.proname funcion, pg_get_triggerdef(t.oid) definicion
  from pg_trigger t join pg_class c on c.oid = t.tgrelid join pg_namespace n on n.oid = c.relnamespace join pg_proc p on p.oid = t.tgfoid
  where not t.tgisinternal and n.nspname in ${sql(ESQUEMAS)} order by 1, 2, 3`;

const ACCION = { a: "NO ACTION", r: "RESTRICT", c: "CASCADE", n: "SET NULL", d: "SET DEFAULT" };
const salida = tablas.map((t) => {
  const k = (x) => x.esquema === t.esquema && x.tabla === t.tabla;
  return {
    esquema: t.esquema, tabla: t.tabla, comentario: t.comentario,
    columnas: columnas.filter(k).map((c) => ({ nombre: c.columna, tipo: c.tipo, noNulo: c.no_nulo, defecto: c.defecto, identidad: c.identidad || null, generada: c.generada || null, comentario: c.comentario })),
    pk: (restricciones.find((r) => k(r) && r.tipo === "p") || {}).columnas || [],
    unicas: restricciones.filter((r) => k(r) && r.tipo === "u").map((r) => ({ nombre: r.nombre, columnas: r.columnas })),
    checks: restricciones.filter((r) => k(r) && r.tipo === "c").map((r) => ({ nombre: r.nombre, definicion: r.definicion })),
    fks: restricciones.filter((r) => k(r) && r.tipo === "f").map((r) => ({ nombre: r.nombre, columnas: r.columnas, refEsquema: r.ref_esquema, refTabla: r.ref_tabla, refColumnas: r.ref_columnas, alBorrar: ACCION[r.al_borrar], alActualizar: ACCION[r.al_actualizar] })),
    indices: indices.filter(k).map((i) => ({ nombre: i.nombre, unico: i.unico, primario: i.primario, definicion: i.definicion })),
    triggers: triggers.filter(k).map((g) => ({ nombre: g.nombre, funcion: g.funcion, definicion: g.definicion }))
  };
});
fs.mkdirSync("db/esquema-fisico", { recursive: true });
fs.writeFileSync("db/esquema-fisico/esquema.json", JSON.stringify({ generado: new Date().toISOString(), motor: "PostgreSQL 17 (Supabase)", tablas: salida }, null, 1));
const fks = salida.reduce((s, t) => s + t.fks.length, 0);
console.log(`${salida.length} tablas, ${salida.reduce((s, t) => s + t.columnas.length, 0)} columnas, ${fks} FK, ${salida.reduce((s, t) => s + t.indices.length, 0)} índices, ${salida.reduce((s, t) => s + t.triggers.length, 0)} triggers`);
console.log("acciones al borrar:", JSON.stringify(salida.flatMap((t) => t.fks.map((f) => f.alBorrar)).reduce((m, a) => ((m[a] = (m[a] || 0) + 1), m), {})));
await sql.end();
