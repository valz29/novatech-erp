// Definición de los mantenimientos (datos maestros) del ERP.
// Una sola fuente: la API la usa para validar y escribir, y la interfaz la recibe para dibujar tablas y formularios.
// Tipos de campo: text, textarea, email, tel, number, money, date, datetime, bool, select, ref, password.

const ACTIVO = { campo: "estado", activo: "ACTIVO", inactivo: "INACTIVO", etqActivo: "Activo", etqInactivo: "Inactivo" };
const ACTIVA = { campo: "estado", activo: "ACTIVA", inactivo: "INACTIVA", etqActivo: "Activa", etqInactivo: "Inactiva" };
const DIRECCION = [
  { k: "calle", l: "Calle / avenida", t: "text", req: true, max: 100 },
  { k: "numero", l: "Número", t: "text", req: true, max: 20 },
  { k: "distrito", l: "Distrito", t: "text", req: true, max: 100, list: true },
  { k: "ciudad", l: "Ciudad", t: "text", req: true, max: 100, list: true }
];
const BENEFICIO_CUPON = [["PORCENTUAL", "Porcentaje"], ["IMPORTE_FIJO", "Importe fijo"], ["ENVIO_GRATIS", "Envío gratis"]];

export const MAESTROS = {
  /* ---------------- M1 Pedidos y Ventas ---------------- */
  promociones: {
    modulo: "m1", tabla: "ventas.promociones", pk: "cod_promocion", prefijo: "PRO", titulo: "Promociones", singular: "promoción",
    rf: "RF-003, RF-004, RF-007", etiqueta: "nombre", estado: ACTIVA, orden: "fecha_hora_inicio desc",
    campos: [
      { k: "nombre", l: "Nombre", t: "text", req: true, max: 100, list: true },
      { k: "tipo_beneficio", l: "Tipo de beneficio", t: "select", req: true, list: true, opts: [["PORCENTUAL", "Porcentaje"], ["IMPORTE_FIJO", "Importe fijo"], ["POR_CANTIDAD", "Por cantidad"], ["COMPRE_X_LLEVE_Y", "Compre X lleve Y"], ["ENVIO_GRATIS", "Envío gratis"]] },
      { k: "valor_beneficio", l: "Valor del beneficio", t: "number", req: true, min: 0, list: true, help: "Porcentaje o importe en soles, según el tipo." },
      { k: "prioridad", l: "Prioridad", t: "number", req: true, min: 1, def: 1 },
      { k: "fecha_hora_inicio", l: "Inicio", t: "datetime", req: true, list: true },
      { k: "fecha_hora_fin", l: "Fin", t: "datetime", req: true, list: true, despuesDe: "fecha_hora_inicio" },
      { k: "monto_minimo", l: "Monto mínimo del pedido", t: "money", min: 0 },
      { k: "cantidad_minima", l: "Cantidad mínima", t: "number", min: 1 },
      { k: "acumulable", l: "Acumulable con otros descuentos", t: "bool" },
      { k: "descripcion", l: "Descripción", t: "textarea", ancho: 2 }
    ]
  },
  cupones: {
    modulo: "m1", tabla: "ventas.cupones", pk: "codigo", pkManual: true, titulo: "Cupones", singular: "cupón",
    rf: "RF-005, RF-006, RF-007", etiqueta: "codigo", estado: { ...ACTIVO, extra: { AGOTADO: "Agotado" } }, orden: "fecha_hora_inicio desc",
    campos: [
      { k: "codigo", l: "Código", t: "text", req: true, max: 30, list: true, mayus: true, patron: "^[A-Z0-9_-]{4,30}$", msg: "Usa de 4 a 30 letras mayúsculas, números, - o _.", soloCrear: true },
      { k: "tipo_beneficio", l: "Tipo de beneficio", t: "select", req: true, list: true, opts: BENEFICIO_CUPON },
      { k: "valor_beneficio", l: "Valor", t: "number", req: true, min: 0, list: true },
      { k: "fecha_hora_inicio", l: "Inicio", t: "datetime", req: true },
      { k: "fecha_hora_fin", l: "Fin", t: "datetime", req: true, list: true, despuesDe: "fecha_hora_inicio" },
      { k: "limite_total", l: "Límite total de usos", t: "number", req: true, min: 1, def: 100 },
      { k: "limite_por_cliente", l: "Límite por cliente", t: "number", req: true, min: 1, def: 1 },
      { k: "usos_contabilizados", l: "Usos", t: "number", soloLectura: true, list: true },
      { k: "monto_minimo", l: "Monto mínimo del pedido", t: "money", min: 0 },
      { k: "acumulable", l: "Acumulable con otros descuentos", t: "bool" }
    ]
  },
  opciones_entrega: {
    modulo: "m1", tabla: "ventas.opciones_entrega", pk: "cod_opcion", prefijo: "OPE", titulo: "Opciones de entrega", singular: "opción de entrega",
    rf: "RF-017", etiqueta: "nombre", estado: ACTIVO, orden: "nombre",
    campos: [
      { k: "nombre", l: "Nombre", t: "text", req: true, max: 100, list: true },
      { k: "modalidad", l: "Modalidad", t: "select", req: true, list: true, opts: [["DOMICILIO", "Domicilio"], ["RETIRO", "Retiro en tienda"]] },
      { k: "zona_cobertura", l: "Zona de cobertura", t: "text", req: true, max: 150, list: true },
      { k: "importe", l: "Tarifa", t: "money", req: true, min: 0, list: true },
      { k: "monto_min_gratuidad", l: "Gratis desde (monto)", t: "money", min: 0 },
      { k: "cod_almacen", l: "Almacén / punto de retiro", t: "ref", ref: "almacenes", help: "Obligatorio para retiro en tienda." }
    ]
  },

  /* ---------------- M2 Inventario y Almacén ---------------- */
  productos: {
    modulo: "m2", tabla: "inventario.productos", pk: "cod_producto", prefijo: "PRD", ancho: 3, titulo: "Productos", singular: "producto",
    rf: "RF-024, RF-025, RF-026", etiqueta: "nombre", estado: ACTIVO, orden: "cod_producto",
    campos: [
      { k: "nombre", l: "Nombre", t: "text", req: true, max: 100, list: true },
      { k: "sku", l: "SKU", t: "text", req: true, max: 50, list: true, mayus: true },
      { k: "cod_categoria", l: "Categoría", t: "ref", ref: "categorias", req: true, list: true },
      { k: "precio_venta", l: "Precio de venta", t: "money", req: true, min: 0.01, list: true },
      { k: "unidad_medida", l: "Unidad de medida", t: "select", req: true, opts: [["UND", "Unidad"], ["CAJA", "Caja"], ["PAQ", "Paquete"], ["KG", "Kilogramo"]], def: "UND" },
      { k: "descripcion", l: "Descripción", t: "textarea", ancho: 2 }
    ]
  },
  categorias: {
    modulo: "m2", tabla: "inventario.categorias", pk: "cod_categoria", prefijo: "CAT", titulo: "Categorías", singular: "categoría",
    rf: "RF-029, RF-030, RF-031", etiqueta: "nombre", estado: ACTIVO, orden: "nombre",
    campos: [
      { k: "nombre", l: "Nombre", t: "text", req: true, max: 100, list: true },
      { k: "descripcion", l: "Descripción", t: "textarea", list: true, ancho: 2 }
    ]
  },
  almacenes: {
    modulo: "m2", tabla: "inventario.almacenes", pk: "cod_almacen", prefijo: "ALM", titulo: "Almacenes", singular: "almacén",
    rf: "RF-020, RF-021, RF-022, RF-023", etiqueta: "nombre", estado: ACTIVO, orden: "nombre",
    campos: [
      { k: "nombre", l: "Nombre", t: "text", req: true, max: 100, list: true, ancho: 2 },
      ...DIRECCION,
      { k: "referencia", l: "Referencia", t: "text", max: 150, ancho: 2 },
      { k: "es_punto_retiro", l: "Es punto de retiro para clientes", t: "bool", list: true },
      { k: "horario_retiro", l: "Horario de retiro", t: "text", max: 100, help: "Obligatorio si es punto de retiro." },
      { k: "instrucciones_retiro", l: "Instrucciones de retiro", t: "textarea", ancho: 2 }
    ]
  },

  /* ---------------- M3 Abastecimiento y Proveedores ---------------- */
  proveedores: {
    modulo: "m3", tabla: "compras.proveedores", pk: "ruc", pkManual: true, titulo: "Proveedores", singular: "proveedor",
    rf: "RF-043, RF-044, RF-045, RF-047", etiqueta: "razon_social", estado: ACTIVO, orden: "razon_social",
    campos: [
      { k: "ruc", l: "RUC", t: "text", req: true, list: true, patron: "^(10|20)\\d{9}$", msg: "El RUC tiene 11 dígitos y empieza con 10 o 20.", soloCrear: true },
      { k: "razon_social", l: "Razón social", t: "text", req: true, max: 150, list: true },
      { k: "nombre_contacto", l: "Contacto", t: "text", req: true, max: 100, list: true },
      { k: "correo", l: "Correo", t: "email", req: true, max: 150 },
      { k: "telefono", l: "Teléfono", t: "tel", req: true, max: 20, list: true },
      ...DIRECCION,
      { k: "cond_pago", l: "Condiciones de pago", t: "text", req: true, max: 255, def: "Crédito 30 días" },
      { k: "cond_entrega", l: "Condiciones de entrega", t: "text", req: true, max: 255, def: "Entrega en almacén" }
    ]
  },
  ofertas: {
    modulo: "m3", tabla: "compras.ofertas_proveedor", pk: "cod_oferta", prefijo: "OFE", ancho: 3, titulo: "Ofertas de proveedores", singular: "oferta",
    rf: "RF-046, RF-047", etiqueta: "cod_oferta", estado: ACTIVO, orden: "fecha_inicio desc",
    campos: [
      { k: "ruc", l: "Proveedor", t: "ref", ref: "proveedores", req: true, list: true },
      { k: "cod_producto", l: "Producto", t: "ref", ref: "productos", req: true, list: true },
      { k: "precio_unitario", l: "Precio unitario", t: "money", req: true, min: 0.01, list: true },
      { k: "plazo_entrega_dias", l: "Plazo (días)", t: "number", req: true, min: 0, list: true },
      { k: "cantidad_minima", l: "Cantidad mínima", t: "number", req: true, min: 0, def: 1 },
      { k: "cond_pago", l: "Condición de pago", t: "text", req: true, max: 255, def: "Crédito 30 días" },
      { k: "fecha_inicio", l: "Vigente desde", t: "date", req: true },
      { k: "fecha_fin", l: "Vigente hasta", t: "date", req: true, list: true, despuesDe: "fecha_inicio" }
    ]
  },
  umbrales: {
    modulo: "m3", tabla: "compras.umbrales_aprobacion", pk: "cod_umbral", prefijo: "UMB", titulo: "Umbral de aprobación", singular: "umbral",
    rf: "RF-050", etiqueta: "cod_umbral", orden: "fecha_vigencia desc", sinEdicion: true,
    nota: "Cada cambio crea un umbral nuevo con su fecha de vigencia; el historial se conserva. Rige el más reciente.",
    campos: [
      { k: "importe", l: "Importe a partir del cual se aprueba", t: "money", req: true, min: 0.01, list: true },
      { k: "fecha_vigencia", l: "Vigente desde", t: "date", req: true, list: true }
    ]
  },

  /* ---------------- M4 Finanzas y Pagos ---------------- */
  cuentas: {
    modulo: "m4", tabla: "finanzas.cuentas_bancarias", pk: "cod_cuenta_bancaria", prefijo: "CTA", titulo: "Cuentas bancarias", singular: "cuenta bancaria",
    rf: "RF-079, RF-080, RF-081, RF-082", etiqueta: "nombre_identificador", estado: ACTIVA, orden: "banco",
    campos: [
      { k: "nombre_identificador", l: "Nombre", t: "text", req: true, max: 100, list: true, ancho: 2 },
      { k: "banco", l: "Banco", t: "select", req: true, list: true, opts: [["BCP", "BCP"], ["BBVA", "BBVA"], ["Interbank", "Interbank"], ["Scotiabank", "Scotiabank"], ["BanBif", "BanBif"], ["Banco de la Nación", "Banco de la Nación"]] },
      { k: "tipo", l: "Tipo", t: "select", req: true, list: true, opts: [["CORRIENTE", "Corriente"], ["AHORROS", "Ahorros"], ["RECAUDADORA", "Recaudadora"]] },
      { k: "numero", l: "Número de cuenta", t: "text", req: true, max: 34, list: true, patron: "^[0-9-]{8,34}$", msg: "Usa solo dígitos y guiones (8 a 34)." }
    ]
  },

  /* ---------------- M5 Clientes y CRM ---------------- */
  clientes: {
    modulo: "m5", tabla: "crm.clientes", pk: "cod_cliente", prefijo: "CLI", ancho: 3, titulo: "Clientes", singular: "cliente",
    rf: "RF-093, RF-094, RF-095, RF-096", etiqueta: "nombre_razon_social", orden: "nombre_razon_social", sensible: true,
    estado: { campo: "estado", activo: "ACTIVO", inactivo: "BLOQUEADO", etqActivo: "Activo", etqInactivo: "Bloqueado", verboInactivar: "Bloquear", verboActivar: "Reactivar", motivo: "motivo_bloqueo", fecha: "fecha_bloqueo" },
    campos: [
      { k: "nombre_razon_social", l: "Nombre o razón social", t: "text", req: true, max: 150, list: true, ancho: 2 },
      { k: "tipo_cliente", l: "Tipo de cliente", t: "select", req: true, list: true, opts: [["PERSONA_NATURAL", "Persona natural"], ["EMPRESA", "Empresa"]] },
      { k: "tipo_documento", l: "Tipo de documento", t: "select", req: true, opts: [["DNI", "DNI"], ["RUC", "RUC"], ["CE", "Carné de extranjería"], ["PASAPORTE", "Pasaporte"]] },
      { k: "numero_documento", l: "Número de documento", t: "text", req: true, max: 15, list: true, mascara: "doc",
        patronPor: { campo: "tipo_documento", DNI: ["^\\d{8}$", "El DNI tiene 8 dígitos."], RUC: ["^(10|20)\\d{9}$", "El RUC tiene 11 dígitos y empieza con 10 o 20."], CE: ["^\\w{9,12}$", "El CE tiene de 9 a 12 caracteres."] } },
      { k: "correo", l: "Correo", t: "email", max: 150, list: true, mascara: "correo" },
      { k: "telefono", l: "Teléfono", t: "tel", max: 20, mascara: "tel" },
      { k: "cod_canal_preferido", l: "Canal preferido", t: "ref", ref: "canales" }
    ]
  },

  /* ---------------- Administración ---------------- */
  usuarios: {
    modulo: "admin", tabla: "seguridad.usuarios", pk: "cod_usuario", prefijo: "USR", ancho: 3, titulo: "Usuarios internos", singular: "usuario",
    rf: "RF-114, RF-115, RF-116, RF-122", etiqueta: "correo", estado: { ...ACTIVO, verboInactivar: "Desactivar", verboActivar: "Activar", pideMotivo: true }, orden: "cod_usuario",
    campos: [
      { k: "nombres", l: "Nombres", t: "text", req: true, max: 100, list: true },
      { k: "apellidos", l: "Apellidos", t: "text", req: true, max: 100, list: true },
      { k: "correo", l: "Correo corporativo", t: "email", req: true, max: 150, list: true, patron: "@novatech\\.pe$", msg: "Usa un correo corporativo @novatech.pe." },
      { k: "rol", l: "Rol", t: "ref", ref: "roles", req: true, list: true, virtual: true },
      { k: "clave", l: "Contraseña inicial", t: "password", req: true, soloCrear: true, virtual: true,
        patron: "^(?=.*[A-Za-z])(?=.*\\d).{8,64}$", msg: "Entre 8 y 64 caracteres, con letras y números (RNF-037)." }
    ]
  }
};

// Listas de etiquetas para los campos que referencian otras tablas (aunque el rol no administre esa tabla)
export const REFERENCIAS = {
  categorias: "select cod_categoria id, nombre etq from inventario.categorias where estado = 'ACTIVO' order by nombre",
  almacenes: "select cod_almacen id, nombre etq from inventario.almacenes where estado = 'ACTIVO' order by nombre",
  proveedores: "select ruc id, razon_social etq from compras.proveedores where estado = 'ACTIVO' order by razon_social",
  productos: "select cod_producto id, nombre || ' · ' || sku etq from inventario.productos where estado = 'ACTIVO' order by nombre",
  canales: "select cod_canal id, nombre etq from crm.canales_comunicacion where estado = 'ACTIVO' order by nombre",
  roles: "select nombre id, nombre etq from seguridad.roles where estado = 'ACTIVO' order by nombre"
};
