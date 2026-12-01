// Quita de un script SQL los comentarios de relleno (los que genera pg_dump y las líneas decorativas)
// y junta las líneas en blanco repetidas. Los comentarios escritos a mano se conservan.
// Uso: node scripts/limpiar-sql.mjs db/01_esquema_novatech.sql db/02_poblacion_datos.sql ...
// Solo borra líneas completas de comentario que estén fuera de cadenas de texto y de cuerpos $$ ... $$ ;
// nunca toca el código ni los datos.
import fs from "fs";
import { pathToFileURL } from "url";

const RELLENO = [
  /^--$/,                              // línea de comentario vacía
  /^-- =+$/,                           // separador decorativo
  /^-- Name: /,                        // cabecera de objeto de pg_dump
  /^-- Data for Name: /,
  /^-- TOC entry /,
  /^-- Dumped (from|by) /,
  /^-- PostgreSQL database dump( complete)?$/,
];

export function limpiar(texto) {
  const salida = [];
  let enCadena = false;   // dentro de '...'
  let dolar = null;       // etiqueta abierta de $$ ... $$
  let ultimaVacia = false;
  for (const linea of texto.split(/\r?\n/)) {
    const libre = !enCadena && dolar === null;
    if (libre && RELLENO.some((r) => r.test(linea))) continue;
    if (libre && linea.trim() === "") {
      if (ultimaVacia) continue;
      ultimaVacia = true;
    } else {
      ultimaVacia = false;
    }
    salida.push(linea);
    // actualizar el estado con el contenido de la línea
    for (let i = 0; i < linea.length; i++) {
      const c = linea[i];
      if (dolar !== null) {
        if (c === "$" && linea.startsWith(dolar, i)) { i += dolar.length - 1; dolar = null; }
      } else if (enCadena) {
        if (c === "'") enCadena = false;   // las comillas dobles '' se cierran y se abren de nuevo
      } else if (c === "-" && linea[i + 1] === "-") {
        break;
      } else if (c === "'") {
        enCadena = true;
      } else if (c === "$") {
        const m = /^\$([A-Za-z_][A-Za-z0-9_]*)?\$/.exec(linea.slice(i));
        if (m) { dolar = m[0]; i += m[0].length - 1; }
      }
    }
  }
  if (enCadena || dolar !== null) throw new Error("El script quedó con una cadena o un cuerpo $$ sin cerrar: no se escribe nada");
  return salida.join("\n").replace(/^\n+/, "");
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  for (const f of process.argv.slice(2)) {
    const antes = fs.readFileSync(f, "utf8");
    const despues = limpiar(antes);
    fs.writeFileSync(f, despues);
    const n = (t) => t.split("\n").length;
    console.log(`${f}: ${n(antes)} → ${n(despues)} líneas`);
  }
}
