// Prueba los mantenimientos contra la BD real: node scripts/probar-maestros.mjs
import fs from "fs";
for (const l of fs.readFileSync(".env", "utf8").split(/\r?\n/)) { const i = l.indexOf("="); if (i > 0) process.env[l.slice(0, i)] = l.slice(i + 1); }
process.env.NETLIFY_DEV = "1";
const { default: api } = await import("../netlify/functions/api.mjs");
let cookie = "";
const call = async (m, ruta, body) => { const r = await api(new Request("http://x/api" + ruta, { method: m, headers: { cookie, "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined }));
  const sc = r.headers.get("set-cookie"); if (sc) cookie = sc.split(";")[0]; const d = await r.json(); console.log(String(r.status).padEnd(4), m, ruta.padEnd(40), JSON.stringify(d).slice(0, 150)); return d; };
await call("POST", "/login", { correo: "sofia.paredes@novatech.pe", clave: "Novatech2026" });
const d = await call("GET", "/datos");
console.log("maestros:", Object.entries(d.maestros).map(([k, v]) => k + ":" + v.length).join(" "), "| refs:", Object.keys(d.refs).join(","));
const cat = await call("POST", "/maestros/categorias", { nombre: "Almacenamiento", descripcion: "Discos y memorias" });
const p = await call("POST", "/maestros/productos", { nombre: "SSD 1 TB", sku: "alm-ssd-1tb", cod_categoria: cat.id, precio_venta: 329, unidad_medida: "UND" });
await call("POST", "/maestros/productos", { nombre: "Otro", sku: "ALM-SSD-1TB", cod_categoria: cat.id, precio_venta: 10, unidad_medida: "UND" }); // duplicado SKU
await call("POST", "/maestros/productos", { nombre: "Malo", sku: "X1", cod_categoria: cat.id, precio_venta: 0, unidad_medida: "UND" });       // precio < min
await call("POST", `/maestros/productos/${p.id}`, { nombre: "SSD NVMe 1 TB", sku: "ALM-SSD-1TB", cod_categoria: cat.id, precio_venta: 349, unidad_medida: "UND" });
await call("POST", `/maestros/productos/${p.id}/estado`, { activar: false });
await call("POST", `/maestros/productos/${p.id}/estado`, { activar: true });
await call("POST", "/maestros/almacenes", { nombre: "Punto Mall Plaza", calle: "Av. América Oeste", numero: "750", distrito: "Trujillo", ciudad: "Trujillo", es_punto_retiro: true }); // falta horario → regla BD
const cl = await call("POST", "/maestros/clientes", { nombre_razon_social: "Jorge Ríos Castro", tipo_cliente: "PERSONA_NATURAL", tipo_documento: "DNI", numero_documento: "4123", correo: "jrios@mail.com" }); // DNI inválido
const cl2 = await call("POST", "/maestros/clientes", { nombre_razon_social: "Jorge Ríos Castro", tipo_cliente: "PERSONA_NATURAL", tipo_documento: "DNI", numero_documento: "41237788", correo: "jrios@mail.com", telefono: "987111222", cod_canal_preferido: "CAN-MAIL" });
await call("POST", `/maestros/clientes/${cl2.id}/estado`, { activar: false });  // sin motivo
await call("POST", `/maestros/clientes/${cl2.id}/estado`, { activar: false, motivo: "Prueba de bloqueo" });
await call("POST", `/maestros/clientes/${cl2.id}/estado`, { activar: true });
await call("POST", `/maestros/clientes/${cl2.id}/ficha`, {});
await call("POST", "/maestros/cupones", { codigo: "navidad25", tipo_beneficio: "PORCENTUAL", valor_beneficio: 10, fecha_hora_inicio: "2026-12-01T00:00", fecha_hora_fin: "2026-12-26T23:59", limite_total: 200, limite_por_cliente: 1 });
await call("POST", "/maestros/usuarios", { nombres: "Lucía", apellidos: "Torres Vela", correo: "lucia.torres@novatech.pe", rol: "Personal de Ventas", clave: "corta" });
const us = await call("POST", "/maestros/usuarios", { nombres: "Lucía", apellidos: "Torres Vela", correo: "lucia.torres@novatech.pe", rol: "Personal de Ventas", clave: "Ventas2026" });
await call("POST", `/maestros/usuarios/USR-004/estado`, { activar: false, motivo: "x prueba" }); // propia cuenta
await call("POST", "/login", { correo: "lucia.torres@novatech.pe", clave: "Ventas2026" });
await call("POST", "/maestros/proveedores", { ruc: "20111111111" }); // sin permiso m3
process.exit(0);
