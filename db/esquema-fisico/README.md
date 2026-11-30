# Esquema físico de la base de datos · ERP Novatech

Modelo físico de la base PostgreSQL 17 desplegada en Supabase, leído de su catálogo (`pg_catalog`): **72 tablas, 494 columnas, 114 claves foráneas, 144 restricciones CHECK, 191 índices y 59 triggers** en 7 esquemas (`seguridad`, `ventas`, `inventario`, `compras`, `finanzas`, `crm`, `ia`).

Un solo diagrama con 72 tablas no se puede leer, así que el modelo se divide en **28 diagramas por subsistema** (máximo 5 tablas cada uno). Cada clave foránea va trazada de la columna que la contiene a la columna que referencia, y todas aparecen en al menos un diagrama. Todas las FK usan `ON DELETE NO ACTION` / `ON UPDATE NO ACTION`.

| Archivo | Contenido |
|---|---|
| [`diccionario.html`](diccionario.html) | Diccionario de datos completo: por tabla, columnas (tipo, nulo, defecto, clave, descripción), PK, UNIQUE, FK con acciones, CHECK, índices y triggers |
| [`index.html`](index.html) | Índice navegable de los diagramas |
| [`diagramas/`](diagramas/) | Los 28 diagramas en HTML con SVG (escalables, para imprimir) |
| [`png/`](png/) | Los mismos diagramas en PNG (para insertar en documentos) |
| [`esquema.json`](esquema.json) | Catálogo leído de la base, del que se genera todo lo anterior |

Para ver los HTML con formato, descarga la carpeta y abre `index.html` en el navegador. Para regenerarlos después de cambiar la base:

```bash
node scripts/leer-esquema.mjs           # lee el catálogo de la BD → esquema.json
node scripts/generar-esquema-fisico.mjs # diagramas, diccionario e índice
```

## Diagramas

### 01 · Seguridad · usuarios, roles y permisos

![Seguridad · usuarios, roles y permisos](png/01-seguridad-usuarios-roles.png)

### 02 · Seguridad e IA · credenciales, auditoría y resultados

![Seguridad e IA · credenciales, auditoría y resultados](png/02-seguridad-credenciales-auditoria.png)

### 03 · Inventario · catálogo, almacenes y existencias

![Inventario · catálogo, almacenes y existencias](png/03-inventario-catalogo.png)

### 04 · Ventas · pedido, cliente y entrega

![Ventas · pedido, cliente y entrega](png/04-ventas-pedido-cliente.png)

### 05 · Ventas · detalle del pedido y cupones

![Ventas · detalle del pedido y cupones](png/05-ventas-detalle-cupones.png)

### 06 · Ventas · promociones aplicadas

![Ventas · promociones aplicadas](png/06-ventas-promociones.png)

### 07 · Ventas · promociones y cupones por categoría

![Ventas · promociones y cupones por categoría](png/07-ventas-reglas-categoria.png)

### 08 · Ventas · devoluciones

![Ventas · devoluciones](png/08-ventas-devoluciones.png)

### 09 · CRM · campañas

![CRM · campañas](png/09-crm-campanias.png)

### 10 · CRM · productos de campañas y cupones

![CRM · productos de campañas y cupones](png/10-crm-campania-productos.png)

### 11 · CRM · clientes, consentimientos y envíos

![CRM · clientes, consentimientos y envíos](png/11-crm-clientes-contacto.png)

### 12 · CRM · tickets de atención

![CRM · tickets de atención](png/12-crm-tickets.png)

### 13 · CRM · seguimiento y resolución de tickets

![CRM · seguimiento y resolución de tickets](png/13-crm-tickets-seguimiento.png)

### 14 · Inventario · reservas y despachos

![Inventario · reservas y despachos](png/14-inventario-reservas-despachos.png)

### 15 · Inventario · movimientos por conteo, transferencia y despacho

![Inventario · movimientos por conteo, transferencia y despacho](png/15-inventario-movimientos-operaciones.png)

### 16 · Inventario · movimientos por recepción y devolución

![Inventario · movimientos por recepción y devolución](png/16-inventario-movimientos-recepciones.png)

### 17 · Inventario · transferencias entre almacenes

![Inventario · transferencias entre almacenes](png/17-inventario-transferencias.png)

### 18 · Compras · orden de compra y aprobación

![Compras · orden de compra y aprobación](png/18-compras-orden-aprobacion.png)

### 19 · Compras · líneas de compra y ofertas

![Compras · líneas de compra y ofertas](png/19-compras-lineas-ofertas.png)

### 20 · Compras · solicitudes de reposición

![Compras · solicitudes de reposición](png/20-compras-reposicion.png)

### 21 · Compras · recepción e incidencias

![Compras · recepción e incidencias](png/21-compras-recepcion.png)

### 22 · Finanzas · comprobantes y cobros

![Finanzas · comprobantes y cobros](png/22-finanzas-comprobantes.png)

### 23 · Finanzas · operaciones financieras

![Finanzas · operaciones financieras](png/23-finanzas-operaciones.png)

### 24 · Finanzas · facturas de proveedor y cuentas por pagar

![Finanzas · facturas de proveedor y cuentas por pagar](png/24-finanzas-cuentas-por-pagar.png)

### 25 · Finanzas · detalle de factura (conciliación de tres vías)

![Finanzas · detalle de factura (conciliación de tres vías)](png/25-finanzas-detalle-factura.png)

### 26 · Finanzas · reembolsos

![Finanzas · reembolsos](png/26-finanzas-reembolsos.png)

### 27 · Finanzas · conciliación bancaria

![Finanzas · conciliación bancaria](png/27-finanzas-conciliacion.png)

### 28 · Finanzas · diferencias de conciliación

![Finanzas · diferencias de conciliación](png/28-finanzas-diferencias.png)
