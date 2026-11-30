/* ==========================================================
   Novatech ERP - Contenedor de datos de la interfaz
   Los datos operativos (usuarios, pedidos, stock, compras, cobros,
   clientes, tickets y auditoría) llegan desde la API /api/datos,
   que los lee de PostgreSQL (Supabase). Aquí solo quedan los
   contenidos de referencia del Centro de privacidad, que aún no
   tienen tabla en el modelo de datos.
   ========================================================== */
const DB = {
  usuarios: [], roles: [], permisos: {}, productos: [], existencias: [], almacenes: [], kardex: [], despachos: [],
  solicitudes: [], ofertas: [], proveedores: [], ordenes: [], umbralAprobacion: 0,
  cobros: [], porFacturar: [], comprobantes: [], movBanco: [], clientes: [], tickets: [], pedidos: [], cupones: [], auditoria: [],
  solicitudesARCO: [
    { cod: "ARCO-0007", titular: "Luis Paredes Soto", derecho: "Cancelación", recibida: "12/11/2026", vence: "26/11/2026", estado: "En revisión" },
    { cod: "ARCO-0006", titular: "Ana Quispe", derecho: "Acceso", recibida: "04/11/2026", vence: "24/11/2026", estado: "Atendida" }
  ],
  tratamientos: [
    { cod: "TRT-01", nombre: "Gestión de pedidos y entregas", base: "Ejecución contractual", datos: "Nombre, documento, dirección, teléfono", conservacion: "Según obligación tributaria" },
    { cod: "TRT-02", nombre: "Campañas comerciales", base: "Consentimiento por canal", datos: "Nombre, correo, teléfono, preferencias", conservacion: "Hasta revocación" },
    { cod: "TRT-03", nombre: "Atención de tickets", base: "Ejecución contractual", datos: "Nombre, contacto, pedido", conservacion: "Cierre del ticket + plazo definido" }
  ]
};
