# Novatech ERP · Prototipo desplegado

Prototipo funcional del **ERP Inteligente para la Gestión Integral de un E-commerce** (Novatech) — Sistemas de Información Integrados, UPAO 2026-20.

**Sitio:** https://novatech-erp-upao.netlify.app

- **Interfaz:** HTML5, CSS3 y JavaScript sin frameworks (`public/`), con tipografía Inter alojada en el sitio y diseño responsivo.
- **API:** una Netlify Function (`netlify/functions/api.mjs`) que expone `/api/*`, organizada en módulos (`lib/maestros.mjs`, `lib/operaciones.mjs`, `lib/ia.mjs`).
- **Base de datos:** PostgreSQL en Supabase (proyecto `erp-novatech`), con el modelo relacional y los **triggers del grupo**. La API no duplica las reglas de negocio: inserta y actualiza, y la base de datos acepta o rechaza según el modelo (pago antes de confirmar, stock solo por movimientos, umbral de aprobación, límite de cupón, no devolver más de lo vendido, no facturar más de lo recibido, auditoría de solo inserción, etc.). Los mensajes de esas reglas llegan a la pantalla.

```
Navegador ──HTTPS──▶ Netlify (estático + función /api) ──TLS──▶ Supabase Pooler (sesión) ──▶ PostgreSQL
                                                                  esquemas: seguridad, ventas, inventario, compras, finanzas, crm, ia
Tienda virtual ──HTTPS + x-api-key──▶ /api/tienda/pedidos
```

## Cuentas de prueba

Contraseña para todas: `Novatech2026` (hash bcrypt en `seguridad.credenciales`). Los botones de rol en la pantalla de inicio entran directo.

| Rol | Correo | Módulos (configurables en Administración › Roles y permisos) |
|---|---|---|
| Administrador | sofia.paredes@novatech.pe | Todos |
| Personal de Ventas | ana.quispe@novatech.pe | Pedidos, Clientes, IA |
| Almacenero | jorge.alva@novatech.pe | Inventario, Compras, IA |
| Personal de compras | patricia.gomez@novatech.pe | Compras, Inventario, IA |
| Personal financiero | carla.vega@novatech.pe | Finanzas, Pedidos, IA |
| Atención al cliente | renato.cruz@novatech.pe | Clientes, Privacidad, IA |
| Gerente | luis.mendoza@novatech.pe | M1–M5, Privacidad, IA |

Tres intentos fallidos bloquean la cuenta 15 minutos (RNF-042). Cada pantalla muestra junto al título los RF/RNF que cubre.

## Qué incluye

| Módulo | Funciones |
|---|---|
| **M1 Pedidos y Ventas** | Registro y edición en borrador, cupones y promociones, envío a pago, confirmación con reserva, cancelación, entrega, devoluciones, importación de la tienda virtual (idempotente), catálogos de promociones, cupones y opciones de entrega |
| **M2 Inventario** | Existencias y kárdex, movimientos manuales y ajustes, conteo físico con confirmación, transferencias entre almacenes, preparación, embalaje y despacho, recepción de devoluciones, catálogos de productos, categorías y almacenes |
| **M3 Compras** | Solicitudes de reposición (manuales o de IA), órdenes en borrador editables, aprobación por umbral, envío, recepción con incidencias, cierre y cancelación, catálogos de proveedores, ofertas y umbral |
| **M4 Finanzas** | Cobros, comprobantes, facturas de proveedor con conciliación de tres vías, cuentas por pagar y pagos, reembolsos, conciliación bancaria con importación de extracto CSV y resolución de diferencias, ingresos y egresos, reportes exportables a CSV y PDF |
| **M5 Clientes y CRM** | Clientes (datos enmascarados; ficha completa auditada), consentimientos por canal, tickets con responsable, seguimiento, resolución, cierre y reapertura, filtros, campañas con audiencia recomendada y envío registrado |
| **Administración y seguridad** | Usuarios, roles y permisos por módulo guardados en la BD, cambio y restablecimiento de contraseña, bitácora de auditoría con filtros y exportación |
| **IA (modelos base)** | Pronóstico de demanda (Holt) con su error frente a un modelo ingenuo, riesgos de falta o exceso de stock, compras, transferencias y proveedores recomendados, productos para promoción, pronóstico de ingresos y egresos, operaciones inusuales sin bloqueo, segmentación RFM, audiencia de campañas y asistente del ERP. Cada resultado registrado guarda modelo, versión, entrada y revisión humana (`ia.resultados`) |

## Guion de demostración

1. **Ventas** → *Registrar pedido* con promoción o cupón → *Enviar a pago* → intenta *Confirmar*: la BD lo rechaza sin pago.
2. **Finanzas** → *Cobros* → *Comprobantes* (boleta con IGV).
3. **Ventas** → *Confirmar y reservar stock*. **Almacén** → preparar, embalar, despachar (salida en el kárdex) y registrar la entrega.
4. **Ventas** → *Solicitar devolución*; **Almacén** la recibe (reintegrable vuelve al stock); **Finanzas** genera y ejecuta el reembolso.
5. **IA** → *Panel*: riesgo de falta → *Crear solicitudes*; **Compras** genera la orden, la aprueba, la envía y la recibe.
6. **Finanzas** → factura del proveedor → *Conciliar* → cuenta por pagar → pago parcial y total.
7. **Finanzas** → *Conciliación* → importa un extracto CSV → concilia y resuelve diferencias → *Reportes* en CSV o PDF.
8. **CRM** → campaña → audiencia recomendada (solo con consentimiento) → programar y ejecutar.
9. **IA** → *Asistente*: «¿cómo va el PED-0004?», «stock de teclado mecánico». Un rol sin Finanzas no obtiene datos financieros.
10. **Administrador** → *Roles y permisos* y *Privacidad* (auditoría filtrada).

## Integración con la tienda virtual

```
POST /api/tienda/pedidos
x-api-key: <TIENDA_API_KEY>
Content-Type: application/json

{ "pedidos": [ { "id_externo": "WEB-10294", "modalidad": "DOMICILIO", "direccion": "Av. Larco 845, Trujillo",
    "cliente": { "tipo_documento": "DNI", "numero_documento": "70112233", "nombre": "Carmen Salas", "correo": "carmen@mail.com" },
    "lineas": [ { "sku": "AUD-BT-500", "cantidad": 1 } ] } ] }
```

Reenviar el mismo `id_externo` devuelve el pedido existente en vez de duplicarlo (RNF-015). En *Pedidos › Tienda virtual* se puede simular el envío.

## Desarrollo y pruebas

```bash
npm install
cp .env.example .env                    # completar las variables
npm run dev                             # netlify dev → http://localhost:8888
node scripts/probar-api.mjs             # prueba rápida
node scripts/probar-maestros.mjs        # catálogos
node scripts/probar-compras-finanzas.mjs
node scripts/probar-bloques-finales.mjs # pedidos, inventario, CRM, seguridad, integración, reportes e IA
node scripts/desplegar.mjs              # carga variables en Netlify y publica
```

Las pruebas escriben datos reales en la BD (quedan como datos de demostración).

## Variables de entorno

| Variable | Valor |
|---|---|
| `DB_HOST` | `aws-0-us-east-1.pooler.supabase.com` (puerto 5432, modo sesión) |
| `DB_USER` | `erp_api` (rol de mínimo privilegio: SELECT/INSERT/UPDATE; DELETE solo en tablas de relación que se reemplazan) |
| `DB_PROJECT_REF` | `gmrtprrzczccvhqiazpp` |
| `DB_PASSWORD` | contraseña del rol `erp_api` |
| `JWT_SECRET` | cadena aleatoria larga para firmar la cookie de sesión |
| `TIENDA_API_KEY` | clave que usa la tienda virtual para enviar pedidos |

## Base de datos

Ver [`db/README.md`](db/README.md). Scripts principales, en orden:

1. [`db/01_esquema_novatech.sql`](db/01_esquema_novatech.sql) — estructura (tablas, restricciones, funciones y triggers).
2. [`db/02_poblacion_datos.sql`](db/02_poblacion_datos.sql) — población (INSERT de todos los datos).
3. [`db/03_procedimiento_poblacion.sql`](db/03_procedimiento_poblacion.sql) — procedimiento `poblacion.sp_poblar_novatech(clientes, pedidos)`.

Documentación de la base (SchemaSpy: tablas, columnas, relaciones y diagramas): [`db/schemaspy/`](db/schemaspy/LEEME.md).

## Notas sobre el modelo

- El trigger de `detalle_factura` cuenta también las líneas de facturas rechazadas; para que el proveedor pueda emitir la factura corregida, al rechazar se eliminan las líneas de detalle (la cabecera conserva total, diferencias y motivo).
- Algunas columnas `timestamp` guardan fechas sin hora (medianoche UTC); la API las muestra como fecha para no correrlas un día en la hora de Lima.

## Limitaciones del prototipo

- **Simulado:** el envío real de correos o WhatsApp (campañas y recuperación de contraseña: un administrador entrega una contraseña temporal), la emisión a SUNAT y la pasarela de pago.
- **IA:** los modelos son base y explicables; usan 16 semanas de un histórico de demostración (`ia.ventas_historicas`, `ia.flujo_historico`) más los pedidos reales. La precisión mínima de las alertas (RNF-066) solo puede medirse con alertas revisadas.
- **Infraestructura:** el plan gratuito de Supabase pausa el proyecto tras 7 días sin uso y no tiene PITR; no cumple la disponibilidad de 99,5 % ni el RPO/RTO del plan de continuidad.
- El stock mínimo por producto está fijado en la API (el modelo no tiene esa columna).
