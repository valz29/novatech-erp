/* ==========================================================
   Novatech ERP - Lógica de la interfaz (JavaScript sin frameworks)
   - Enrutador por hash (#/m1/pedidos)
   - Vistas por módulo M1..M5, administración y privacidad
   - Datos reales desde la API (/api/*) sobre PostgreSQL (Supabase)
   - Validaciones con foco en el primer error (RNF-021)
   - Confirmaciones que nombran la acción y el registro (RNF-022)
   - Escape de texto para evitar XSS (RNF-046)
   ========================================================== */
(function () {
  "use strict";

  /* ---------------- Estado de la sesión ---------------- */
  const state = {
    user: null,
    lineasPedido: [],
    cupon: null,
    lineasOC: [],
    ocRuc: "",
    sel: {},            // registros seleccionados por vista: pedido, cliente, ticket, orden, despacho, kardex, comprobante
    ultimaActividad: Date.now()
  };
  const INACTIVIDAD_MS = 30 * 60 * 1000; // RNF-040

  /* ---------------- Utilidades ---------------- */
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
  const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const money = (n) => (Number(n) < 0 ? "−S/ " : "S/ ") + Math.abs(Number(n)).toLocaleString("es-PE", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const prod = (cod) => DB.productos.find((p) => p.cod === cod) || { cod, nombre: cod, precio: 0, stock: 0 };
  // Fechas en hora local (Lima), no en UTC
  const isoLocal = (t) => new Date(t - new Date(t).getTimezoneOffset() * 6e4).toISOString().slice(0, 10);
  const hoyISO = () => isoLocal(Date.now());
  const masDias = (d) => isoLocal(Date.now() + d * 864e5);

  // Estado = icono + texto + color (no se comunica solo con color, RNF-019)
  const BADGES = {
    "Activo": ["b-ok", "●"], "Inactivo": ["b-neutral", "○"], "Bloqueado": ["b-err", "⛔"],
    "Borrador": ["b-neutral", "✎"], "Pendiente de pago": ["b-warn", "⏳"], "Confirmado": ["b-info", "✔"], "Cancelado": ["b-err", "✖"], "Entregado": ["b-ok", "✔"],
    "Pendiente": ["b-warn", "⏳"], "Pagado": ["b-ok", "✔"], "Aprobado": ["b-ok", "✔"], "Anulado": ["b-err", "✖"], "Pendiente de stock": ["b-warn", "!"],
    "En preparación": ["b-warn", "⏳"], "Embalado": ["b-info", "▣"], "Despachado": ["b-ok", "➜"],
    "Pendiente de aprobación": ["b-warn", "⏳"], "Aprobada": ["b-ok", "✔"], "Rechazada": ["b-err", "✖"], "Enviada": ["b-info", "➜"], "Recibida": ["b-ok", "✔"],
    "Lista para envío": ["b-info", "✔"], "Parcialmente recibida": ["b-warn", "◐"], "Cerrada": ["b-neutral", "■"], "Cancelada": ["b-err", "✖"],
    "Parcialmente atendida": ["b-warn", "◐"], "Atendida": ["b-ok", "✔"], "En compra": ["b-info", "⏳"], "Descartada": ["b-neutral", "✖"],
    "Sugerido": ["b-info", "◎"], "Conciliado": ["b-ok", "✔"], "Sin conciliar": ["b-warn", "!"],
    "Abierto": ["b-warn", "●"], "En atención": ["b-info", "⏳"], "En espera": ["b-neutral", "⏸"], "Resuelto": ["b-ok", "✔"], "Cerrado": ["b-ok", "✔"],
    "En revisión": ["b-warn", "⏳"], "Bajo mínimo": ["b-warn", "▼"], "Sin stock": ["b-err", "✖"], "Disponible": ["b-ok", "●"],
    "Registrada": ["b-info", "•"], "Observada": ["b-warn", "!"], "Validada": ["b-ok", "✔"], "Pagada": ["b-ok", "✔"], "Parcialmente pagada": ["b-warn", "◐"],
    "Parcialmente en compra": ["b-info", "◐"], "Lista para envío": ["b-info", "✔"],
    "Solicitada": ["b-warn", "•"], "Procesada": ["b-ok", "•"], "Reembolsado": ["b-ok", "•"], "Parcialmente reembolsado": ["b-warn", "•"], "Registrado": ["b-info", "•"],
    "Programada": ["b-info", "•"], "En ejecución": ["b-warn", "•"], "Finalizada": ["b-ok", "•"], "Enviado": ["b-ok", "•"], "Fallido": ["b-err", "•"], "Modificada": ["b-info", "•"], "Confirmada": ["b-ok", "•"],
    "Riesgo de falta": ["b-err", "•"], "Exceso de stock": ["b-warn", "•"], "Normal": ["b-ok", "•"], "Sin historial": ["b-neutral", "•"], "Informativa": ["b-neutral", "•"], "Aceptada": ["b-ok", "•"],
    "Valioso": ["b-ok", "•"], "Frecuente": ["b-info", "•"], "Nuevo": ["b-info", "•"], "En riesgo": ["b-warn", "•"], "Sin compras": ["b-neutral", "•"],
    "Alta": ["b-err", "▲"], "Crítica": ["b-err", "▲"], "Media": ["b-warn", "■"], "Baja": ["b-neutral", "▼"]
  };
  const badge = (txt) => {
    const [cls, ico] = BADGES[txt] || ["b-neutral", "•"];
    return `<span class="badge ${cls}">${esc(txt)}</span>`;
  };

  function toast(msg, type = "") {
    const t = document.createElement("div");
    t.className = "toast " + type;
    t.innerHTML = ic(type === "ok" ? "check" : type === "err" ? "alert" : "info");
    t.append(document.createTextNode(msg));
    $("#toasts").appendChild(t);
    setTimeout(() => t.remove(), type === "err" ? 7000 : 4500);
  }

  /* ---------------- API ---------------- */
  async function api(ruta, body, metodo) {
    const r = await fetch("/api" + ruta, {
      method: metodo || (body ? "POST" : "GET"), credentials: "same-origin",
      headers: body ? { "content-type": "application/json" } : {}, body: body ? JSON.stringify(body) : undefined
    });
    let data = {}; try { data = await r.json(); } catch { /* sin cuerpo */ }
    if (r.status === 401 && state.user) { state.user = null; location.hash = "#/login"; }
    if (!r.ok) { const e = new Error(data.error || "No se pudo completar la operación."); e.regla = data.regla; e.status = r.status; throw e; }
    return data;
  }
  async function cargar() {
    const d = await api("/datos");
    Object.assign(DB, d);
    state.user = d.user;
  }
  // Ejecuta una acción en el servidor, recarga los datos y vuelve a pintar. Muestra los mensajes de las reglas del modelo.
  async function ejecutar(boton, fn, okMsg, destino) {
    if (boton) { boton.disabled = true; boton.classList.add("loading"); }
    try {
      const r = await fn();
      await cargar();
      if (okMsg) toast(typeof okMsg === "function" ? okMsg(r) : okMsg, "ok");
      if (destino && location.hash !== destino) location.hash = destino; else router();
      return r;
    } catch (e) {
      toast((e.regla ? "Regla del sistema: " : "") + e.message, "err");
      if (boton) { boton.disabled = false; boton.classList.remove("loading"); }
      return null;
    }
  }

  // Confirmación accesible con motivo opcional obligatorio (RNF-022)
  function confirmar({ titulo, texto, boton = "Confirmar", pedirMotivo = false }) {
    return new Promise((resolve) => {
      const d = $("#confirm");
      $("#confirm-title").textContent = titulo;
      $("#confirm-text").textContent = texto;
      $("#confirm-ok").textContent = boton;
      const wrap = $("#confirm-reason-wrap"), reason = $("#confirm-reason"), err = $("#confirm-reason-error");
      wrap.hidden = !pedirMotivo; reason.value = ""; err.hidden = true; reason.removeAttribute("aria-invalid");
      const onOk = (e) => {
        if (pedirMotivo && !reason.value.trim()) {
          e.preventDefault(); err.hidden = false; reason.setAttribute("aria-invalid", "true"); reason.focus(); return;
        }
      };
      $("#confirm-ok").onclick = onOk;
      d.onclose = () => resolve(d.returnValue === "ok" ? { ok: true, motivo: reason.value.trim() } : { ok: false });
      d.showModal();
      (pedirMotivo ? reason : $("#confirm-cancel")).focus();
    });
  }

  // Validación genérica: marca campos, muestra mensaje y enfoca el primero (RNF-021)
  function validar(form, reglas) {
    let primero = null;
    $$(".field-error.dyn", form).forEach((e) => e.remove());
    $$("[aria-invalid]", form).forEach((e) => e.removeAttribute("aria-invalid"));
    reglas.forEach(([name, test, msg]) => {
      const el = form.elements[name];
      if (!el) return;
      if (!test(el.value.trim(), el)) {
        el.setAttribute("aria-invalid", "true");
        const p = document.createElement("p");
        p.className = "field-error dyn"; p.id = "err-" + name; p.textContent = msg;
        el.setAttribute("aria-describedby", p.id);
        el.insertAdjacentElement("afterend", p);
        if (!primero) primero = el;
      }
    });
    if (primero) { primero.focus(); toast("Revisa los campos marcados.", "err"); return false; }
    return true;
  }

  /* ---------------- Íconos SVG (trazos estilo Lucide, sin dependencias) ---------------- */
  const ICONS = {
    home: '<path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V21h14V9.5"/><path d="M10 21v-6h4v6"/>',
    cart: '<circle cx="9" cy="20" r="1.4"/><circle cx="18" cy="20" r="1.4"/><path d="M2 3h3l2.6 12.2a2 2 0 0 0 2 1.6h8.2a2 2 0 0 0 2-1.5L22 7H6"/>',
    box: '<path d="M21 8 12 3 3 8v8l9 5 9-5V8Z"/><path d="m3 8 9 5 9-5"/><path d="M12 13v8"/>',
    truck: '<path d="M2 6h11v10H2z"/><path d="M13 9h4l4 4v3h-8"/><circle cx="6.5" cy="18" r="1.8"/><circle cx="17.5" cy="18" r="1.8"/>',
    card: '<rect x="2" y="5" width="20" height="14" rx="2.5"/><path d="M2 10h20"/><path d="M6 15h4"/>',
    users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7"/><path d="M18 14.5a6.5 6.5 0 0 1 3.5 5.5"/>',
    gear: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/>',
    lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
    logout: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="m16 17 5-5-5-5"/><path d="M21 12H9"/>',
    menu: '<path d="M4 6h16M4 12h16M4 18h16"/>',
    alert: '<path d="M12 3 2 21h20L12 3Z"/><path d="M12 10v4M12 17.5v.01"/>',
    clipboard: '<rect x="5" y="4" width="14" height="17" rx="2"/><path d="M9 4V3h6v1"/><path d="M9 11h6M9 15h4"/>',
    ticket: '<path d="M3 8a2 2 0 0 0 0 4v4a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-4a2 2 0 0 0 0-4V6a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2Z"/><path d="M13 5v2M13 11v2M13 17v2"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 16v-4M12 8h.01"/>',
    check: '<circle cx="12" cy="12" r="9"/><path d="m8 12 2.8 2.8L16 9.5"/>',
    x: '<circle cx="12" cy="12" r="9"/><path d="m15 9-6 6M9 9l6 6"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
    edit: '<path d="M4 20h4L19 9a2.8 2.8 0 0 0-4-4L4 16v4Z"/><path d="m13.5 6.5 4 4"/>',
    power: '<path d="M12 3v8"/><path d="M6.4 6.4a8 8 0 1 0 11.2 0"/>',
    ban: '<circle cx="12" cy="12" r="9"/><path d="m5.7 5.7 12.6 12.6"/>',
    eye: '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/>',
    close: '<path d="M18 6 6 18M6 6l12 12"/>',
    spark: '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8Z"/><path d="M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8Z"/>',
    key: '<circle cx="8" cy="15" r="4"/><path d="m10.8 12.2 8.7-8.7M17 6l2.5 2.5M15 8l2 2"/>',
    inbox: '<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.8 4H7.2a2 2 0 0 0-1.7 1.1Z"/>'
  };
  const ic = (n) => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true">${ICONS[n] || ""}</svg>`;
  const iniciales = (n) => String(n || "?").split(/\s+/).filter(Boolean).slice(0, 2).map((p) => p[0]).join("").toUpperCase();

  /* ---------------- Navegación ---------------- */
  const MODULOS = [
    { id: "m1", ico: "cart", nombre: "Pedidos y Ventas", corto: "Pedidos", ruta: "#/m1/pedidos", desc: "Pedidos, cupones y confirmación de reservas." },
    { id: "m2", ico: "box", nombre: "Inventario y Almacén", corto: "Inventario", ruta: "#/m2/existencias", desc: "Existencias, kárdex, preparación y despacho." },
    { id: "m3", ico: "truck", nombre: "Abastecimiento y Proveedores", corto: "Compras", ruta: "#/m3/solicitudes", desc: "Solicitudes de reposición, órdenes de compra y aprobaciones." },
    { id: "m4", ico: "card", nombre: "Finanzas y Pagos", corto: "Finanzas", ruta: "#/m4/cobros", desc: "Cobros, comprobantes y conciliación bancaria." },
    { id: "m5", ico: "users", nombre: "Clientes y CRM", corto: "Clientes", ruta: "#/m5/clientes", desc: "Clientes, consentimientos y tickets de atención." },
    { id: "admin", ico: "gear", nombre: "Administración", corto: "Admin", ruta: "#/admin/usuarios", desc: "Usuarios internos y sus roles." },
    { id: "priv", ico: "lock", nombre: "Privacidad y auditoría", corto: "Privacidad", ruta: "#/priv/centro", desc: "Bitácora de auditoría con filtros, tratamientos y solicitudes ARCO." },
    { id: "ia", ico: "spark", nombre: "Inteligencia artificial", corto: "IA", ruta: "#/ia/panel", desc: "Pronósticos, riesgos, recomendaciones, alertas y asistente del ERP." }
  ];
  const permitido = (id) => !!state.user && (state.user.modulos || []).includes(id);

  function layout({ modulo, crumbs, titulo, sub, acciones = "", tabs = "", cuerpo }) {
    const link = (m) => `<a href="${m.ruta}" ${m.id === modulo ? 'aria-current="page"' : ""}><span class="ico">${ic(m.ico)}</span>${esc(m.nombre)}</a>`;
    const operacion = MODULOS.filter((m) => permitido(m.id) && m.id.startsWith("m")).map(link).join("");
    const gestion = MODULOS.filter((m) => permitido(m.id) && !m.id.startsWith("m")).map(link).join("");
    const bottom = [{ id: "inicio", ico: "home", corto: "Inicio", ruta: "#/inicio" }].concat(MODULOS.filter((m) => permitido(m.id) && m.id.startsWith("m")).slice(0, 4))
      .map((m) => `<a href="${m.ruta}" ${m.id === modulo ? 'aria-current="page"' : ""}>${ic(m.ico)}${esc(m.corto)}</a>`).join("");
    return `
    <div class="layout">
      <aside class="sidebar" id="sidebar" aria-label="Módulos del ERP"><div class="sidebar-inner">
        <div class="brand"><span class="brand-mark" aria-hidden="true">N</span><span>Novatech<small>ERP inteligente</small></span></div>
        <nav class="nav">
          <a href="#/inicio" ${modulo === "inicio" ? 'aria-current="page"' : ""}><span class="ico">${ic("home")}</span>Inicio</a>
          ${operacion ? `<div class="nav-label">Operación</div>${operacion}` : ""}
          ${gestion ? `<div class="nav-label">Gestión</div>${gestion}` : ""}
        </nav>
        <div class="sidebar-foot"><span class="avatar" aria-hidden="true">${esc(iniciales(state.user.nombre))}</span><div><strong>${esc(state.user.nombre)}</strong><span>${esc(state.user.rol)}</span></div></div>
      </div></aside>
      <div class="backdrop" id="backdrop"></div>
      <div class="main">
        <header class="topbar">
          <button class="menu-btn" id="menu-btn" aria-label="Abrir menú" aria-controls="sidebar" aria-expanded="false">${ic("menu")}</button>
          <nav class="crumbs" aria-label="Ruta de navegación">${crumbs}</nav>
          <div class="user-box"><span class="env-pill" title="Los datos se leen y guardan en la base de datos">Conectado a Supabase</span>
            <span class="avatar" aria-hidden="true">${esc(iniciales(state.user.nombre))}</span>
            <span><strong class="uname">${esc(state.user.nombre)}</strong><span class="user-role"> · ${esc(state.user.rol)}</span></span>
            <button class="btn btn-outline" id="btn-clave" style="min-height:34px;padding:.35rem .7rem" title="Cambiar contraseña">${ic("key")}<span class="sr-only">Cambiar contraseña</span></button>
            <button class="btn btn-outline" id="logout" style="min-height:34px;padding:.35rem .7rem" title="Cerrar sesión">${ic("logout")}<span class="sr-only">Cerrar sesión</span></button></div>
        </header>
        <div id="session-bar"></div>
        <main class="content" id="main" tabindex="-1">
          <div class="page-head"><div><h1>${titulo}</h1><p class="sub">${sub}</p></div><div class="head-actions">${acciones}</div></div>
          ${tabs}
          ${cuerpo}
        </main>
      </div>
      <nav class="bottom-nav" aria-label="Accesos rápidos">${bottom}</nav>
    </div>`;
  }
  const tabsHtml = (items, activo) => `<nav class="tabs" aria-label="Secciones del módulo">${items.map(([href, txt]) =>
    `<a href="${href}" ${href === activo ? 'aria-current="page"' : ""}>${esc(txt)}</a>`).join("")}</nav>`;
  const crumbs = (...parts) => parts.map((p, i) => i < parts.length - 1 ? (p[1] ? `<a href="${p[1]}">${esc(p[0])}</a>` : esc(p[0])) : `<span class="cur">${esc(p[0])}</span>`).join(`<span class="sep">/</span>`);
  const vacio = (txt, cols) => `<tr><td colspan="${cols}" class="empty">${ic("inbox")}${esc(txt)}</td></tr>`;
  const opciones = (items, sel) => items.map(([v, t]) => `<option value="${esc(v)}" ${v === sel ? "selected" : ""}>${esc(t)}</option>`).join("");

  const TABS = {
    m1: [["#/m1/pedidos", "Pedidos"], ["#/m1/nuevo", "Registrar pedido"], ["#/m1/devoluciones", "Devoluciones"], ["#/m1/tienda", "Tienda virtual"]],
    m2: [["#/m2/existencias", "Existencias"], ["#/m2/kardex", "Kárdex"], ["#/m2/despacho", "Preparación y despacho"], ["#/m2/ajustes", "Conteos y transferencias"], ["#/m2/devoluciones", "Devoluciones recibidas"]],
    m3: [["#/m3/solicitudes", "Solicitudes de reposición"], ["#/m3/orden", "Orden de compra"], ["#/m3/aprobacion", "Aprobación"], ["#/m3/ordenes", "Órdenes"], ["#/m3/recepcion", "Recepción"]],
    m4: [["#/m4/cobros", "Cobros de pedidos"], ["#/m4/comprobante", "Comprobantes"], ["#/m4/conciliacion", "Conciliación bancaria"], ["#/m4/facturas", "Facturas de proveedor"], ["#/m4/cxp", "Cuentas por pagar"], ["#/m4/reembolsos", "Reembolsos"], ["#/m4/movimientos", "Ingresos y egresos"], ["#/m4/reportes", "Reportes"]],
    m5: [["#/m5/clientes", "Clientes"], ["#/m5/perfil", "Perfil del cliente"], ["#/m5/tickets", "Tickets"], ["#/m5/ticket", "Registrar ticket"], ["#/m5/atencion", "Atención"], ["#/m5/campanias", "Campañas"]],
    admin: [["#/admin/usuarios", "Usuarios"], ["#/admin/permisos", "Roles y permisos"]]
  };

  /* ================= VISTAS ================= */
  const V = {};

  /* ---------- Acceso ---------- */
  const DEMO_USERS = [["Administrador", "sofia.paredes@novatech.pe"], ["Ventas", "ana.quispe@novatech.pe"], ["Almacén", "jorge.alva@novatech.pe"],
    ["Compras", "patricia.gomez@novatech.pe"], ["Finanzas", "carla.vega@novatech.pe"], ["CRM", "renato.cruz@novatech.pe"], ["Gerencia", "luis.mendoza@novatech.pe"]];
  const brand = `<span class="brand-mark" aria-hidden="true">N</span><span>Novatech<small>ERP inteligente</small></span>`;
  V.login = () => `
  <div class="auth">
    <aside class="auth-hero" aria-hidden="true">
      <div class="brand" style="color:#fff;padding:0">${brand}</div>
      <div>
        <h2>Toda la operación de tu e-commerce, en un solo lugar.</h2>
        <p>Pedidos, inventario, compras, finanzas y clientes conectados en una sola base de datos, con recomendaciones de IA que siempre revisa una persona.</p>
        <div class="hero-mods"><span>Pedidos y Ventas</span><span>Inventario</span><span>Abastecimiento</span><span>Finanzas</span><span>CRM</span></div>
      </div>
      <p style="font-size:.78rem;margin:0">UPAO · Sistemas de Información Integrados · 2026-20</p>
    </aside>
    <div class="auth-main"><main class="auth-card" id="main">
      <div class="brand">${brand}</div>
      <h1>Bienvenido de nuevo</h1>
      <p class="muted" style="margin-top:0">Ingresa con tu cuenta de usuario interno.</p>
      <form id="f-login" novalidate>
        <div class="field"><label for="correo">Correo</label>
          <input id="correo" name="correo" type="email" autocomplete="username" placeholder="nombre@novatech.pe"></div>
        <div class="field"><label for="clave">Contraseña</label>
          <div class="pw-wrap"><input id="clave" name="clave" type="password" autocomplete="current-password" maxlength="64">
          <button type="button" class="link-btn" id="ver-clave" aria-pressed="false">Mostrar</button></div>
          <span class="hint">Entre 8 y 64 caracteres.</span></div>
        <button class="btn btn-primary btn-block" type="submit" id="btn-login">Ingresar</button>
        <p id="login-msg" role="alert"></p>
        <p style="margin:.9rem 0 0"><a href="#/recuperar">Olvidé mi contraseña</a></p>
      </form>
      <div class="demo-users"><p>Cuentas de prueba por rol (contraseña <strong>Novatech2026</strong>):</p>
        <div class="chips">${DEMO_USERS.map(([r, c]) => `<button type="button" class="chip" data-demo="${c}">${r}</button>`).join("")}</div></div>
      <p class="muted" style="font-size:.78rem;margin-top:1.2rem">Tus datos se tratan según la Ley N.º 29733. <a href="#/aviso">Aviso de privacidad</a></p>
    </main></div>
  </div>`;

  V.recuperar = () => `
  <div class="auth-solo"><main class="auth-card" id="main">
    <div class="brand">${brand}</div>
    <h1>Recuperar contraseña</h1>
    <p class="muted">Escribe tu correo y te enviaremos un enlace para crear una contraseña nueva.</p>
    <form id="f-rec" novalidate>
      <div class="field"><label for="rcorreo">Correo</label><input id="rcorreo" name="rcorreo" type="email" placeholder="nombre@novatech.pe"></div>
      <button class="btn btn-primary btn-block">Enviar</button>
    </form>
    <p style="margin-top:1rem"><a href="#/login">Volver al inicio de sesión</a></p>
  </main></div>`;

  V.aviso = () => `
  <div class="auth-solo"><main class="auth-card" id="main" style="max-width:560px">
    <h1>Aviso de privacidad</h1>
    <p>Novatech trata los datos de usuarios internos (nombre, correo, rol e historial de accesos) para gestionar cuentas, permisos y auditoría del ERP. La base del tratamiento es la relación laboral y la seguridad de la información.</p>
    <p>Puedes ejercer tus derechos de acceso, rectificación, cancelación y oposición ante el responsable de Privacidad. Los registros de auditoría se conservan al menos 12 meses (RNF-052).</p>
    <a class="btn btn-outline" href="#/login">Volver</a>
  </main></div>`;

  /* ---------- Inicio ---------- */
  V.inicio = () => {
    const mods = MODULOS.filter((m) => permitido(m.id)).map((m) =>
      `<a class="module-card" href="${m.ruta}"><strong><span class="mico">${ic(m.ico)}</span>${esc(m.nombre)}</strong><span class="muted">${esc(m.desc)}</span></a>`).join("");
    const bajos = DB.productos.filter((p) => p.stock < p.minimo).length;
    const kpi = (v, l, i) => `<div class="kpi"><span class="kico">${ic(i)}</span><div><div class="v">${v}</div><div class="l">${l}</div></div></div>`;
    const h = new Date().getHours(), saludo = h < 12 ? "Buenos días" : h < 19 ? "Buenas tardes" : "Buenas noches";
    const ventas = DB.pedidos.filter((p) => p.pago === "Pagado").reduce((s, p) => s + p.total, 0);
    return layout({ modulo: "inicio", crumbs: "Inicio", titulo: `${saludo}, ${esc(state.user.nombre.split(" ")[0])}`, sub: "Resumen de la operación. Solo se muestran los módulos que permite tu rol.", cuerpo: `
      <section class="grid g4" aria-label="Indicadores" style="margin-bottom:1.1rem">
        ${kpi(DB.pedidos.filter((p) => !["Cancelado", "Entregado"].includes(p.estado)).length, "Pedidos en curso", "cart")}
        ${kpi(money(ventas), "Ventas cobradas", "card")}
        ${kpi(bajos, "Productos bajo mínimo", "alert")}
        ${kpi((DB.tickets || []).filter((t) => !["Cerrado", "Resuelto"].includes(t.estado)).length, "Tickets abiertos", "ticket")}
      </section>
      <section class="card"><div class="card-head"><h2>Módulos disponibles para tu rol</h2><span class="badge b-info">${esc(state.user.rol)}</span></div><div class="grid g3">${mods}</div></section>
      <section class="card"><div class="card-head"><h2>Últimos pedidos</h2><a href="#/m1/pedidos">Ver todos</a></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Código</th><th>Cliente</th><th>Fecha</th><th>Estado</th><th>Pago</th><th class="num">Total</th></tr></thead><tbody>
        ${DB.pedidos.slice(0, 5).map((p) => `<tr><td data-label="Código">${permitido("m1") ? `<a href="#/m1/pedido/${esc(p.cod)}">${esc(p.cod)}</a>` : esc(p.cod)}</td><td data-label="Cliente">${esc(p.cliente)}</td><td data-label="Fecha">${esc(p.fecha)}</td>
          <td data-label="Estado">${badge(p.estado)}</td><td data-label="Pago">${badge(p.pago)}</td><td data-label="Total" class="num">${money(p.total)}</td></tr>`).join("") || vacio("Aún no hay pedidos.", 6)}
        </tbody></table></div></section>` });
  };

  /* ---------- Administración ---------- */
  /* ---------- M1 Pedidos y Ventas ---------- */
  const descuentoCupon = (c, sub) => !c ? 0 : c.tipo === "PORCENTUAL" ? +(sub * c.valor / 100).toFixed(2) : c.tipo === "IMPORTE_FIJO" ? Math.min(c.valor, sub) : 0;
  // RF-008: descuento de una promoción sobre las líneas elegibles (por producto o categoría)
  function descuentoPromo(pr, lineas) {
    if (!pr) return 0;
    const cat = (cod) => prod(cod).codCategoria;
    const eleg = lineas.filter((l) => (!pr.productos.length && !pr.categorias.length) || pr.productos.includes(l.cod) || pr.categorias.includes(cat(l.cod)));
    const sub = eleg.reduce((s, l) => s + l.cant * l.precio, 0), cant = eleg.reduce((s, l) => s + l.cant, 0);
    if (pr.minimo && lineas.reduce((s, l) => s + l.cant * l.precio, 0) < pr.minimo) return 0;
    if (pr.cantMin && cant < pr.cantMin) return 0;
    if (pr.tipo === "PORCENTUAL" || pr.tipo === "POR_CANTIDAD") return +(sub * pr.valor / 100).toFixed(2);
    if (pr.tipo === "IMPORTE_FIJO") return Math.min(pr.valor, sub);
    if (pr.tipo === "COMPRE_X_LLEVE_Y" && eleg.length) return +(Math.min(pr.valor, cant) * Math.min(...eleg.map((l) => l.precio))).toFixed(2);
    return 0;
  }
  const totalPedido = (p) => {
    if (p.total !== undefined) return { sub: p.subtotal, desc: p.descuento, total: p.total };
    const sub = +p.lineas.reduce((s, l) => s + l.cant * l.precio, 0).toFixed(2);
    const dc = descuentoCupon(p.cupon, sub), dp = descuentoPromo(p.promo, p.lineas);
    return { sub, desc: dc + dp, dc, dp, total: +(sub - dc - dp).toFixed(2) };
  };
  const ESTADOS_PED = ["Borrador", "Pendiente de pago", "Confirmado", "En preparación", "Embalado", "Despachado", "Entregado", "Cancelado"];

  V.m1pedidos = () => layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas"]), titulo: `Pedidos<span class="rf-chip">RF-001, RF-015</span>`, sub: "Pedidos de la tienda virtual y los registrados en el ERP.",
    acciones: `<a class="btn btn-outline" href="#/m1/tienda">Importar de la tienda</a><a class="btn btn-primary" href="#/m1/nuevo" id="ped-nuevo">${ic("plus")} Nuevo pedido</a>`, tabs: tabsDe("m1", "#/m1/pedidos"), cuerpo: `
    <section class="card flush">
      <form id="f-filtro-ped" class="toolbar" role="search">
        <div class="search">${ic("search")}<input id="fp-q" name="q" placeholder="Buscar por cliente o código" aria-label="Buscar"></div>
        <select id="fp-e" name="e" aria-label="Estado"><option value="">Todos los estados</option>${ESTADOS_PED.map((e) => `<option>${e}</option>`).join("")}</select>
        <select id="fp-c" name="c" aria-label="Canal"><option value="">Todos los canales</option><option value="TIENDA_WEB">Tienda web</option><option value="INTERNO">ERP</option></select>
        <span class="count" id="ped-count"></span>
      </form>
      <div class="table-wrap"><table class="responsive"><thead><tr><th>Código</th><th>Cliente</th><th>Canal</th><th>Fecha</th><th>Estado</th><th>Pago</th><th class="num">Total</th><th><span class="sr-only">Acción</span></th></tr></thead>
      <tbody id="ped-body"></tbody></table></div></section>` });

  function pintarPedidos() {
    const q = $("#fp-q").value, e = $("#fp-e").value, c = $("#fp-c").value;
    const rows = DB.pedidos.filter((p) => (!q || (p.cod + p.cliente).toLowerCase().includes(q.toLowerCase())) && (!e || p.estado === e) && (!c || p.canal === c));
    $("#ped-body").innerHTML = rows.map((p) => `<tr>
      <td data-label="Código"><a href="#/m1/pedido/${esc(p.cod)}">${esc(p.cod)}</a></td><td data-label="Cliente">${esc(p.cliente)}</td><td data-label="Canal">${p.canal === "TIENDA_WEB" ? `<span class="badge b-info plain">Tienda web</span>` : "ERP"}</td><td data-label="Fecha">${esc(p.fecha)}</td>
      <td data-label="Estado">${badge(p.estado)}</td><td data-label="Pago">${badge(p.pago)}</td><td data-label="Total" class="num">${money(p.total)}</td>
      <td data-label=""><a href="#/m1/pedido/${esc(p.cod)}">Ver detalle<span class="sr-only"> de ${esc(p.cod)}</span></a></td></tr>`).join("") ||
      vacio("No hay pedidos con esos filtros.", 8);
    $("#ped-count").textContent = rows.length + " pedido(s)";
  }

  V.m1nuevo = () => {
    const activos = DB.clientes.filter((c) => c.estado !== "Bloqueado"), ed = state.editando ? DB.pedidos.find((p) => p.cod === state.editando) : null;
    const promos = DB.promociones || [];
    return layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas", "#/m1/pedidos"], ["Pedidos", "#/m1/pedidos"], [ed ? "Editar " + ed.cod : "Nuevo"]),
      titulo: `${ed ? "Editar pedido " + esc(ed.cod) : "Registrar pedido"}<span class="rf-chip">${ed ? "RF-002" : "RF-001"}, RF-008</span>`,
      sub: ed ? "Solo se modifica un pedido en borrador. Al guardar, la base de datos vuelve a validar cupón y promoción." : "Elige productos, aplica un cupón o una promoción y guarda el pedido en borrador.",
      acciones: `<a class="btn btn-outline" href="${ed ? "#/m1/pedido/" + esc(ed.cod) : "#/m1/pedidos"}" id="ped-cancelar-edicion">Cancelar</a><button class="btn btn-primary" id="guardar-ped">${ed ? "Guardar cambios" : "Guardar borrador"}</button>`,
      tabs: tabsDe("m1", ed ? "" : "#/m1/nuevo"), cuerpo: `
      <form id="f-ped" novalidate>
      <section class="card"><div class="card-head"><h2>Datos del pedido</h2></div>
        <div class="form-row">
          <div class="field"><label for="p-cli">Cliente</label><select id="p-cli" name="cliente"><option value="">Selecciona…</option>${opciones(DB.clientes.map((c) => [c.cod, c.nombre + (c.estado === "Bloqueado" ? " (bloqueado)" : "")]), state.sel.nuevoCliente || (ed ? ed.cod_cliente : (activos[0] || {}).cod))}</select></div>
          <div class="field"><label for="p-mod">Modalidad de entrega</label><select id="p-mod" name="modalidad">${opciones([["DOMICILIO", "Domicilio"], ["RETIRO", "Retiro en tienda"]], ed ? ed.modalidadCod : "DOMICILIO")}</select></div>
          <div class="field"><label for="p-dir">Dirección de entrega</label><select id="p-dir" name="num_direccion"></select></div>
          <div class="field" id="dir-nueva-wrap" hidden><label for="p-dirn">Nueva dirección</label><input id="p-dirn" name="direccion" placeholder="Calle, número y distrito"></div>
        </div></section>
      </form>
      <div class="grid g2">
        <section class="card"><div class="card-head"><h2>Catálogo de productos</h2><span class="muted">Stock disponible · Almacén Central Trujillo</span></div>
          <div class="search" style="margin-bottom:.9rem">${ic("search")}<input id="cat-q" placeholder="Buscar por nombre, código o SKU" aria-label="Buscar producto"></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>SKU</th><th class="num">Disponible</th><th class="num">Precio</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody id="cat-body"></tbody></table></div>
        </section>
        <div>
          <section class="card"><div class="card-head"><h2>Líneas del pedido</h2></div><div id="lineas"></div></section>
          <section class="card"><div class="card-head"><h2>Descuentos</h2></div>
            <div class="field"><label for="p-promo">Promoción vigente</label><select id="p-promo"><option value="">— Sin promoción —</option>${opciones(promos.map((p) => [p.cod, `${p.nombre} · ${p.tipo === "PORCENTUAL" || p.tipo === "POR_CANTIDAD" ? p.valor + " %" : p.tipo === "IMPORTE_FIJO" ? money(p.valor) : p.tipo === "COMPRE_X_LLEVE_Y" ? p.valor + " u. gratis" : "Envío gratis"}${p.acumulable ? "" : " · no acumulable"}`]), state.promo ? state.promo.cod : "")}</select>
              ${promos.length ? "" : `<span class="hint">No hay promociones vigentes. Créalas en Catálogos › Promociones.</span>`}</div>
            <form id="f-cupon" class="form-row"><div class="field"><label for="cup">Cupón</label><input id="cup" value="${esc(state.cupon ? state.cupon.codigo : "")}" placeholder="${esc((DB.cupones[0] || {}).codigo || "CODIGO")}"></div>
            <div class="field"><button class="btn btn-outline">Aplicar</button></div></form><div id="cupon-msg"></div></section>
        </div>
      </div>` });
  };

  function pintarDirecciones() {
    const c = DB.clientes.find((x) => x.cod === $("#p-cli").value), dom = $("#p-mod").value === "DOMICILIO";
    const ed = state.editando ? DB.pedidos.find((p) => p.cod === state.editando) : null;
    $("#p-dir").innerHTML = (c ? c.dirs : []).map((d) => `<option value="${d.num}" ${ed && ed.numDireccion === d.num ? "selected" : ""}>${esc(d.texto)}</option>`).join("") + `<option value="nueva">＋ Registrar otra dirección</option>`;
    $("#p-dir").disabled = !dom;
    $("#dir-nueva-wrap").hidden = !dom || $("#p-dir").value !== "nueva";
  }
  function pintarCatalogo(q = "") {
    $("#cat-body").innerHTML = DB.productos.filter((p) => (p.nombre + p.cod + p.sku).toLowerCase().includes(q.toLowerCase())).map((p) => `<tr>
      <td data-label="Producto"><strong>${esc(p.nombre)}</strong></td><td data-label="SKU"><span class="code">${esc(p.sku)}</span></td><td data-label="Disponible" class="num">${p.stock}</td><td data-label="Precio" class="num">${money(p.precio)}</td>
      <td data-label="">${p.stock > 0 ? `<button class="btn btn-outline btn-sm" data-add="${esc(p.cod)}">Agregar<span class="sr-only"> ${esc(p.nombre)}</span></button>` : badge("Sin stock")}</td></tr>`).join("");
  }
  function pintarLineas() {
    const lineas = state.lineasPedido.map((l) => ({ ...l, precio: prod(l.cod).precio }));
    const t = totalPedido({ lineas, cupon: state.cupon, promo: state.promo });
    $("#lineas").innerHTML = lineas.length ? `<div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th class="num">Cant.</th><th class="num">Precio</th><th class="num">Importe</th><th><span class="sr-only">Quitar</span></th></tr></thead><tbody>
      ${lineas.map((l, i) => `<tr><td data-label="Producto">${esc(prod(l.cod).nombre)}</td>
        <td data-label="Cant." class="num"><input aria-label="Cantidad de ${esc(prod(l.cod).nombre)}" type="number" min="1" max="${prod(l.cod).stock + (l.reservado || 0)}" value="${l.cant}" data-qty="${i}" style="width:80px;min-height:34px"></td>
        <td data-label="Precio" class="num">${money(l.precio)}</td><td data-label="Importe" class="num">${money(l.cant * l.precio)}</td>
        <td data-label=""><button class="btn btn-ghost btn-sm" data-del="${i}" aria-label="Quitar ${esc(prod(l.cod).nombre)}">Quitar</button></td></tr>`).join("")}
      </tbody></table></div>
      <div class="totals">Subtotal: <strong>${money(t.sub)}</strong><br>${state.promo ? `Promoción ${esc(state.promo.nombre)}: <strong>– ${money(t.dp)}</strong><br>` : ""}${state.cupon ? `Cupón ${esc(state.cupon.codigo)}: <strong>– ${money(t.dc)}</strong><br>` : ""}<span class="big">Total: ${money(t.total)}</span></div>`
      : `<p class="empty">${ic("inbox")}Aún no hay productos. Usa «Agregar» en el catálogo.</p>`;
  }

  V.m1detalle = (cod) => {
    const p = DB.pedidos.find((x) => x.cod === cod);
    if (!p) return layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas", "#/m1/pedidos"], [cod]), titulo: "Pedido no encontrado", sub: "", cuerpo: `<a href="#/m1/pedidos">Volver a la lista</a>` });
    const t = totalPedido(p), acc = [];
    if (!["Cancelado", "Despachado", "Entregado"].includes(p.estado)) acc.push(`<button class="btn btn-danger" id="cancelar-ped">Cancelar pedido</button>`);
    if (p.estado === "Borrador") acc.push(`<button class="btn btn-outline" id="editar-ped">${ic("edit")} Editar</button><button class="btn btn-primary" id="pago-ped">Enviar a pago</button>`);
    if (p.estado === "Pendiente de pago") acc.push(`<button class="btn btn-primary" id="confirmar-ped">Confirmar y reservar stock</button>`);
    if (p.estado === "Despachado") acc.push(`<button class="btn btn-primary" id="entregar-ped">Registrar entrega</button>`);
    const devs = (DB.devoluciones || []).filter((d) => d.pedido === p.cod);
    const devueltas = (linea) => devs.reduce((s, d) => s + d.lineas.filter((l) => l.lineaPedido === linea).reduce((x, l) => x + l.solicitada, 0), 0);
    if (p.estado === "Entregado" && p.lineas.some((l) => l.cant - devueltas(l.linea) > 0)) acc.push(`<button class="btn btn-outline" id="devolver-ped">Solicitar devolución</button>`);
    const tickets = (DB.tickets || []).filter((x) => x.pedido === p.cod);
    const pasos = ["Borrador", "Pendiente de pago", "Confirmado", "Embalado", "Despachado", "Entregado"], idx = pasos.indexOf(p.estado === "En preparación" ? "Confirmado" : p.estado);
    return layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas", "#/m1/pedidos"], ["Pedidos", "#/m1/pedidos"], [p.cod]), titulo: `Pedido ${esc(p.cod)}<span class="rf-chip">RF-009, RF-011–014</span>`,
      sub: "Ciclo del pedido: borrador → pago → confirmación (reserva) → preparación y embalaje → despacho → entrega.", acciones: acc.join(""), tabs: tabsDe("m1", ""), cuerpo: `
      ${p.estado !== "Cancelado" ? `<div class="pasos" aria-label="Avance del pedido">${pasos.map((x, i) => `<div class="paso ${i < idx ? "hecho" : i === idx ? "actual" : ""}"><span>${i < idx ? "✓" : i + 1}</span>${x}</div>`).join("")}</div>` : ""}
      ${p.estado === "Pendiente de pago" && p.pago !== "Pagado" ? `<p class="alert alert-warn top">${ic("clock")}Finanzas aún no registra el pago. El sistema no permite confirmar un pedido sin pago aprobado.</p>` : ""}
      ${p.motivoCancelacion ? `<p class="alert alert-err top">${ic("x")}Cancelado: ${esc(p.motivoCancelacion)}</p>` : ""}
      <section class="card"><div class="card-head"><h2>Pedido</h2>${badge(p.estado)}</div>
        <dl class="details"><div><dt>Cliente</dt><dd>${esc(p.cliente)}</dd></div><div><dt>Fecha</dt><dd>${esc(p.fecha)}</dd></div><div><dt>Canal</dt><dd>${p.canal === "TIENDA_WEB" ? `Tienda web · ${esc(p.idExterno || "")}` : "Registrado en ERP"}</dd></div>
        <div><dt>Modalidad</dt><dd>${esc(p.modalidad)}</dd></div><div><dt>Dirección</dt><dd>${esc(p.direccion)}</dd></div><div><dt>Estado de pago</dt><dd>${badge(p.pago)}</dd></div>
        ${p.entrega ? `<div><dt>Entregado</dt><dd>${esc(p.entrega)} · ${esc(p.refEntrega || "")}</dd></div>` : ""}${p.campania ? `<div><dt>Campaña</dt><dd>${esc(p.campania)}</dd></div>` : ""}</dl></section>
      <section class="card"><div class="card-head"><h2>Líneas</h2></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th class="num">Cant.</th><th class="num">Devuelto</th><th class="num">Precio</th><th class="num">Importe</th></tr></thead><tbody>
        ${p.lineas.map((l) => `<tr><td data-label="Producto">${esc(prod(l.cod).nombre)}</td><td data-label="Cant." class="num">${l.cant}</td><td data-label="Devuelto" class="num">${devueltas(l.linea) || "—"}</td><td data-label="Precio" class="num">${money(l.precio)}</td><td data-label="Importe" class="num">${money(l.cant * l.precio)}</td></tr>`).join("")}
        </tbody></table></div>
        <div class="totals">Subtotal: <strong>${money(t.sub)}</strong><br>${p.promo ? `Promoción ${esc(p.promo.nombre)}: <strong>– ${money(p.promo.monto)}</strong><br>` : ""}${p.cupon ? `Cupón ${esc(p.cupon.codigo)}: <strong>– ${money(p.cupon.monto)}</strong><br>` : ""}<span class="big">Total: ${money(t.total)}</span></div>
      </section>
      ${devs.length ? `<section class="card"><div class="card-head"><h2>Devoluciones</h2></div>${devs.map((d) => `<p>${esc(d.cod)} · ${esc(d.motivo)} · ${badge(d.estado)}${d.reembolso ? ` · reembolso ${esc(d.reembolso)}` : ""}</p>`).join("")}</section>` : ""}
      ${tickets.length ? `<section class="card"><div class="card-head"><h2>Tickets relacionados</h2></div>${tickets.map((x) => `<p>${esc(x.cod)} · ${esc(x.asunto)} ${badge(x.estado)}</p>`).join("")}</section>` : ""}` });
  };

  // RF-016 · Devoluciones
  V.m1devoluciones = () => {
    const d = (DB.devoluciones || []).find((x) => x.cod === state.sel.devolucion);
    return layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas", "#/m1/pedidos"], ["Devoluciones"]), titulo: `Devoluciones<span class="rf-chip">RF-014, RF-016</span>`,
      sub: "Solicitudes de devolución de pedidos entregados. Almacén registra lo recibido y Finanzas el reembolso.", tabs: tabsDe("m1", "#/m1/devoluciones"), cuerpo: `
      <section class="card flush"><div class="toolbar"><select id="dv-f" aria-label="Estado"><option value="">Todos los estados</option>${["Solicitada", "Parcialmente recibida", "Procesada"].map((x) => `<option ${state.sel.devFiltro === x ? "selected" : ""}>${x}</option>`).join("")}</select><span class="count">${(DB.devoluciones || []).length} devolución(es)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Devolución</th><th>Fecha</th><th>Pedido</th><th>Cliente</th><th>Motivo</th><th class="num">Unidades</th><th>Estado</th><th>Reembolso</th></tr></thead><tbody>
        ${(DB.devoluciones || []).filter((x) => !state.sel.devFiltro || x.estado === state.sel.devFiltro).map((x) => `<tr><td data-label="Devolución"><button class="link-btn" data-sel-dev="${esc(x.cod)}">${esc(x.cod)}</button></td><td data-label="Fecha">${esc(x.fecha)}</td><td data-label="Pedido"><a href="#/m1/pedido/${esc(x.pedido)}">${esc(x.pedido)}</a></td>
          <td data-label="Cliente">${esc(x.cliente)}</td><td data-label="Motivo">${esc(x.motivo)}</td><td data-label="Unidades" class="num">${x.lineas.reduce((s, l) => s + l.recibida, 0)} / ${x.lineas.reduce((s, l) => s + l.solicitada, 0)}</td><td data-label="Estado">${badge(x.estado)}</td><td data-label="Reembolso">${esc(x.reembolso || "—")}</td></tr>`).join("") || vacio("No hay devoluciones.", 8)}
        </tbody></table></div></section>
      ${d ? `<section class="card"><div class="card-head"><h2>${esc(d.cod)} · ${esc(d.cliente)}</h2>${badge(d.estado)}</div><p class="muted">${esc(d.descripcion || "Sin descripción")}</p>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th class="num">Solicitado</th><th class="num">Recibido</th><th class="num">Precio</th></tr></thead><tbody>
        ${d.lineas.map((l) => `<tr><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Solicitado" class="num">${l.solicitada}</td><td data-label="Recibido" class="num">${l.recibida}</td><td data-label="Precio" class="num">${money(l.precio)}</td></tr>`).join("")}</tbody></table></div></section>` : ""}` });
  };

  // RF-010 · Importación de pedidos de la tienda virtual (simulada en el prototipo)
  const EJEMPLO_TIENDA = () => JSON.stringify({ pedidos: [{ id_externo: "WEB-" + String(Date.now()).slice(-6), modalidad: "DOMICILIO", direccion: "Av. Larco 845, Trujillo",
    cliente: { tipo_documento: "DNI", numero_documento: "7" + String(Date.now()).slice(-7), nombre: "Cliente de la tienda web", correo: "cliente" + String(Date.now()).slice(-4) + "@mail.com", telefono: "955000111" },
    lineas: [{ sku: "AUD-BT-500", cantidad: 1 }, { sku: "ACC-CBL-USBC", cantidad: 2 }] }] }, null, 2);
  V.m1tienda = () => layout({ modulo: "m1", crumbs: crumbs(["Pedidos y Ventas", "#/m1/pedidos"], ["Tienda virtual"]), titulo: `Importar pedidos de la tienda<span class="rf-chip">RF-010, RNF-013, RNF-014, RNF-015</span>`,
    sub: "La tienda envía los pedidos en JSON. Un mismo id_externo nunca crea dos pedidos.", tabs: tabsDe("m1", "#/m1/tienda"), cuerpo: `
    <div class="grid g2e stack">
      <section class="card"><div class="card-head"><h2>Pedidos recibidos (JSON)</h2><button class="btn btn-ghost btn-sm" id="tn-ejemplo">Generar ejemplo</button></div>
        <div class="field"><label for="tn-json">Contenido</label><textarea id="tn-json" rows="16" style="font-family:ui-monospace,Consolas,monospace;font-size:.8rem">${esc(state.sel.tiendaJson || EJEMPLO_TIENDA())}</textarea></div>
        <div style="text-align:right"><button class="btn btn-primary" id="tn-importar">Importar pedidos</button></div></section>
      <section class="card"><div class="card-head"><h2>Integración con la tienda</h2></div>
        <p class="muted" style="margin-top:0">En producción la tienda llama directamente a la API con su clave de integración:</p>
        <pre class="code-block">POST /api/tienda/pedidos
x-api-key: ••••••••
Content-Type: application/json

{ "pedidos": [ { "id_externo": "WEB-10294", ... } ] }</pre>
        <ul class="muted" style="font-size:.85rem;padding-left:1.1rem"><li>Clientes nuevos se crean por tipo y número de documento.</li><li>Los productos se identifican por SKU.</li><li>El pedido entra como «Pendiente de pago» con canal Tienda web.</li><li>Reenviar el mismo id_externo devuelve el pedido existente (RNF-015).</li></ul>
        <div id="tn-res"></div></section>
    </div>` });

  /* ---------- M2 Inventario y Almacén ---------- */
  const estadoStock = (p) => p.stock <= 0 ? "Sin stock" : p.stock < p.minimo ? "Bajo mínimo" : "Disponible";
  V.m2existencias = () => layout({ modulo: "m2", crumbs: crumbs(["Inventario y Almacén"]), titulo: `Existencias<span class="rf-chip">RF-027, RF-028, RF-032, RF-038</span>`, sub: "Stock físico, reservado y disponible por producto y almacén.",
    acciones: `<button class="btn btn-outline" id="ex-mov">Movimiento manual</button><button class="btn btn-outline" id="ex-conteo">Conteo físico</button><button class="btn btn-primary" id="ex-transf">Transferir</button>`,
    tabs: tabsDe("m2", "#/m2/existencias"), cuerpo: `
    <section class="grid g3" style="margin-bottom:1.25rem">
      <div class="kpi"><span class="kico">${ic("box")}</span><div><div class="v">${DB.existencias.reduce((s, p) => s + p.fisico, 0)}</div><div class="l">Unidades en stock físico</div></div></div>
      <div class="kpi"><span class="kico">${ic("clipboard")}</span><div><div class="v">${DB.existencias.reduce((s, p) => s + p.reservado, 0)}</div><div class="l">Unidades reservadas</div></div></div>
      <div class="kpi"><span class="kico">${ic("alert")}</span><div><div class="v">${DB.existencias.filter((p) => p.stock < p.minimo).length}</div><div class="l">Registros bajo mínimo</div></div></div></section>
    <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>Código</th><th>Producto</th><th>Almacén</th><th class="num">Físico</th><th class="num">Reservado</th><th class="num">Disponible</th><th class="num">Mínimo</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
      ${DB.existencias.map((p) => `<tr><td data-label="Código"><span class="code">${esc(p.cod)}</span></td><td data-label="Producto"><strong>${esc(p.nombre)}</strong></td><td data-label="Almacén">${esc(p.almacen)}</td><td data-label="Físico" class="num">${p.fisico}</td><td data-label="Reservado" class="num">${p.reservado}</td><td data-label="Disponible" class="num"><strong>${p.stock}</strong></td><td data-label="Mínimo" class="num">${p.minimo}</td><td data-label="Estado">${badge(estadoStock(p))}</td><td data-label=""><a href="#/m2/kardex" data-kardex="${esc(p.cod)}|${esc(p.cod_almacen)}">Kárdex</a></td></tr>`).join("")}
      </tbody></table></div></section>
    <p class="alert alert-info">${ic("info")}El stock solo cambia mediante movimientos registrados. La base de datos rechaza cualquier cambio directo y valida que no quede stock negativo.</p>` });

  V.m2kardex = () => {
    const ex = DB.existencias;
    const [pc, ac] = (state.sel.kardex || (ex[0] ? ex[0].cod + "|" + ex[0].cod_almacen : "|")).split("|");
    const movs = (DB.kardex || []).filter((k) => k.prod === pc && k.cod_almacen === ac);
    const e = ex.find((x) => x.cod === pc && x.cod_almacen === ac) || {};
    return layout({ modulo: "m2", crumbs: crumbs(["Inventario y Almacén", "#/m2/existencias"], ["Kárdex"]), titulo: `Kárdex del producto<span class="rf-chip">RF-039</span>`, sub: "Historial de movimientos; los registros no se modifican ni se borran.",
      tabs: tabsDe("m2", "#/m2/kardex"), cuerpo: `
      <section class="card"><div class="field"><label for="k-sel">Producto y almacén</label><select id="k-sel">${opciones(ex.map((x) => [x.cod + "|" + x.cod_almacen, `${x.nombre} · ${x.almacen}`]), pc + "|" + ac)}</select></div>
        <dl class="details"><div><dt>Producto</dt><dd>${esc(e.nombre)} (${esc(pc)})</dd></div><div><dt>Almacén</dt><dd>${esc(e.almacen)}</dd></div><div><dt>Saldo físico actual</dt><dd><strong>${e.fisico ?? 0} u.</strong></dd></div></dl></section>
      <section class="card flush"><div class="card-head"><h2>Movimientos</h2><span class="muted">${movs.length} registro(s)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Fecha</th><th>Movimiento</th><th>Tipo</th><th>Origen</th><th>Referencia</th><th class="num">Cantidad</th><th class="num">Saldo</th></tr></thead><tbody>
        ${movs.map((k) => `<tr><td data-label="Fecha">${esc(k.fecha)}</td><td data-label="Movimiento"><span class="code">${esc(k.cod)}</span></td><td data-label="Tipo">${k.cant > 0 ? `<span class="badge b-ok">${esc(k.tipo)}</span>` : `<span class="badge b-warn">${esc(k.tipo)}</span>`}</td><td data-label="Origen">${esc(k.origen)}</td><td data-label="Referencia">${esc(k.ref)}</td><td data-label="Cantidad" class="num">${k.cant > 0 ? "+" : ""}${k.cant}</td><td data-label="Saldo" class="num"><strong>${k.saldo}</strong></td></tr>`).join("") || vacio("Sin movimientos para este producto en este almacén.", 7)}
        </tbody></table></div></section>` });
  };

  V.m2despacho = () => {
    const lista = DB.despachos;
    const d = lista.find((x) => x.pedido === state.sel.despacho) || lista.find((x) => !["DESPACHADO"].includes(x.estadoCod)) || lista[0];
    const est = d ? d.estadoCod : "";
    return layout({ modulo: "m2", crumbs: crumbs(["Inventario y Almacén", "#/m2/existencias"], ["Preparación y despacho"]), titulo: `Preparación y despacho<span class="rf-chip">RF-033, RF-034, RF-035, RF-040</span>`,
      sub: "Toma un pedido confirmado, prepáralo, confirma su embalaje y registra el despacho y la entrega.", tabs: tabsDe("m2", "#/m2/despacho"), cuerpo: `
      <div class="grid g2e stack">
        <section class="card flush"><div class="card-head"><h2>Pedidos por atender</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Pedido</th><th>Cliente</th><th>Estado</th><th class="num">Líneas</th></tr></thead><tbody>
          ${lista.map((x) => `<tr ${d && x.pedido === d.pedido ? 'style="background:var(--primary-50)"' : ""}><td data-label="Pedido"><button class="link-btn" data-desp="${esc(x.pedido)}">${esc(x.pedido)}</button></td><td data-label="Cliente">${esc(x.cliente)}</td><td data-label="Estado">${badge(x.estado)}</td><td data-label="Líneas" class="num">${x.lineas}</td></tr>`).join("") || vacio("No hay pedidos confirmados. Un pedido llega aquí cuando está pagado y confirmado.", 4)}
          </tbody></table></div></section>
        <div>${d ? `
          <section class="card"><div class="card-head"><h2>Pedido ${esc(d.pedido)}</h2><div class="head-actions">
            ${est === "CONFIRMADO" ? `<button class="btn btn-outline" id="preparar">Iniciar preparación</button>` : ""}
            ${["CONFIRMADO", "EN_PREPARACION"].includes(est) ? `<button class="btn btn-outline" id="embalar">Confirmar embalaje</button>` : ""}
            ${est === "DESPACHADO" ? `<button class="btn btn-primary" id="entregar">Registrar entrega</button>` : ""}</div></div>
            <dl class="details"><div><dt>Cliente</dt><dd>${esc(d.cliente)}</dd></div><div><dt>Modalidad</dt><dd>${esc(d.modalidad)}</dd></div><div><dt>Estado</dt><dd>${badge(d.estado)}</dd></div></dl>
            <div class="table-wrap" style="margin-top:1rem"><table class="responsive"><thead><tr><th>Producto</th><th>Ubicación</th><th class="num">Cant.</th></tr></thead><tbody>
            ${d.detalle.map((l) => `<tr><td data-label="Producto">${esc(prod(l.cod).nombre)}</td><td data-label="Ubicación">Almacén Central Trujillo</td><td data-label="Cant." class="num">${l.cant}</td></tr>`).join("")}</tbody></table></div></section>
          ${["CONFIRMADO", "EN_PREPARACION", "EMBALADO"].includes(est) ? `<section class="card"><div class="card-head"><h2>Datos de despacho</h2></div>
            <form id="f-desp" novalidate><div class="form-row">
              <div class="field"><label for="d-tr">Transportista</label><input id="d-tr" name="transportista" placeholder="Nombre del transportista"></div>
              <div class="field"><label for="d-guia">Guía o referencia</label><input id="d-guia" name="guia" placeholder="Código de seguimiento"></div></div>
              <p class="muted" style="font-size:.82rem">Al despachar, la base de datos registra la salida en el kárdex y consume la reserva.</p>
              <div style="text-align:right"><button class="btn btn-primary">Despachar</button></div></form></section>` : ""}` : ""}
        </div></div>` });
  };

  // RF-028, RF-032, RF-042 · Ajustes, conteos, transferencias y sugerencias de IA
  V.m2ajustes = () => {
    const sug = (DB.sugerencias || []).filter((s) => s.estadoCod === "PENDIENTE");
    return layout({ modulo: "m2", crumbs: crumbs(["Inventario y Almacén", "#/m2/existencias"], ["Conteos y transferencias"]), titulo: `Conteos y transferencias<span class="rf-chip">RF-028, RF-032, RF-042</span>`,
      sub: "Confirma los conteos físicos para ajustar el stock y mueve existencias entre almacenes.", tabs: tabsDe("m2", "#/m2/ajustes"),
      acciones: `<button class="btn btn-outline" id="ex-conteo">Registrar conteo</button><button class="btn btn-primary" id="ex-transf">Nueva transferencia</button>`, cuerpo: `
      ${sug.length ? `<section class="card"><div class="card-head"><h2>Sugerencias de transferencia de la IA</h2><span class="badge b-info plain">Requieren revisión</span></div>
        ${sug.map((s) => `<div class="ai-box" style="display:flex;justify-content:space-between;gap:1rem;align-items:center;flex-wrap:wrap"><span><strong>${esc(s.cod)}:</strong> mover ${s.cantidad} u. de ${esc(s.producto)} de ${esc(s.origen)} a ${esc(s.destino)}. ${esc(s.motivo)}</span>
          <span class="head-actions"><button class="btn btn-outline btn-sm" data-sug-desc="${esc(s.cod)}">Descartar</button><button class="btn btn-primary btn-sm" data-sug-ok="${esc(s.cod)}">Revisar y transferir</button></span></div>`).join("")}</section>` : ""}
      <section class="card flush"><div class="card-head"><h2>Conteos físicos</h2></div><div class="table-wrap"><table class="responsive"><thead><tr><th>Conteo</th><th>Fecha</th><th>Producto</th><th>Almacén</th><th class="num">Sistema</th><th class="num">Contado</th><th class="num">Diferencia</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${(DB.conteos || []).map((c) => `<tr><td data-label="Conteo"><span class="code">${esc(c.cod)}</span></td><td data-label="Fecha">${esc(c.fecha)}</td><td data-label="Producto">${esc(c.producto)}</td><td data-label="Almacén">${esc(c.almacen)}</td><td data-label="Sistema" class="num">${c.registrado}</td><td data-label="Contado" class="num">${c.contada}</td>
          <td data-label="Diferencia" class="num" style="font-weight:600;color:${c.diferencia < 0 ? "var(--err-tx)" : c.diferencia > 0 ? "var(--ok-tx)" : "inherit"}">${c.diferencia > 0 ? "+" : ""}${c.diferencia}</td><td data-label="Estado">${badge(c.estado)}</td>
          <td data-label="">${c.estadoCod === "REGISTRADO" ? `<button class="btn btn-outline btn-sm" data-conf-cnt="${esc(c.cod)}" data-dif="${c.diferencia}">Confirmar ajuste</button>` : ""}</td></tr>`).join("") || vacio("No hay conteos registrados.", 9)}
      </tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Transferencias</h2></div><div class="table-wrap"><table class="responsive"><thead><tr><th>Transferencia</th><th>Fecha</th><th>Producto</th><th>Origen</th><th>Destino</th><th class="num">Cantidad</th><th>Motivo</th><th>Estado</th></tr></thead><tbody>
        ${(DB.transferencias || []).map((t) => `<tr><td data-label="Transferencia"><span class="code">${esc(t.cod)}</span></td><td data-label="Fecha">${esc(t.fecha)}</td><td data-label="Producto">${esc(t.producto)}</td><td data-label="Origen">${esc(t.origen)}</td><td data-label="Destino">${esc(t.destino)}</td><td data-label="Cantidad" class="num">${t.cantidad}</td><td data-label="Motivo">${esc(t.motivo)}${t.sugerencia ? ` <span class="badge b-info plain">IA ${esc(t.sugerencia)}</span>` : ""}</td><td data-label="Estado">${badge(t.estado)}</td></tr>`).join("") || vacio("Sin transferencias.", 8)}
      </tbody></table></div></section>` });
  };

  // RF-036 · Procesar devoluciones recibidas
  V.m2devoluciones = () => {
    const pend = (DB.devoluciones || []).filter((d) => d.estadoCod !== "PROCESADA");
    const d = pend.find((x) => x.cod === state.sel.devRecibir) || pend[0];
    return layout({ modulo: "m2", crumbs: crumbs(["Inventario y Almacén", "#/m2/existencias"], ["Devoluciones recibidas"]), titulo: `Devoluciones recibidas<span class="rf-chip">RF-036</span>`,
      sub: "Registra lo que devolvió el cliente. Lo reintegrable vuelve al stock con una entrada en el kárdex; la merma no.", tabs: tabsDe("m2", "#/m2/devoluciones"), cuerpo: d ? `
      <section class="card"><div class="card-head"><h2>Devolución ${esc(d.cod)} · ${esc(d.cliente)}</h2>${pend.length > 1 ? `<select id="dr-sel" style="width:auto">${opciones(pend.map((x) => [x.cod, `${x.cod} · ${x.pedido}`]), d.cod)}</select>` : badge(d.estado)}</div>
        <dl class="details"><div><dt>Pedido</dt><dd>${esc(d.pedido)}</dd></div><div><dt>Motivo</dt><dd>${esc(d.motivo)}</dd></div><div><dt>Detalle</dt><dd>${esc(d.descripcion || "—")}</dd></div></dl>
        <form id="f-devrec" novalidate data-dev="${esc(d.cod)}" style="margin-top:1rem">
          <div class="field" style="max-width:320px"><label for="dr-alm">Almacén que recibe</label><select id="dr-alm" name="almacen">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), "ALM-TRU")}</select></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th class="num">Pendiente</th><th>Recibido ahora</th><th>Condición</th></tr></thead><tbody>
          ${d.lineas.map((l) => { const pend2 = l.solicitada - l.recibida; return `<tr><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Pendiente" class="num">${pend2}</td>
            <td data-label="Recibido"><input type="number" name="c${l.linea}" min="0" max="${pend2}" value="${pend2}" ${pend2 ? "" : "disabled"} style="width:90px;min-height:34px" aria-label="Cantidad recibida"></td>
            <td data-label="Condición"><select name="k${l.linea}" ${pend2 ? "" : "disabled"} style="min-height:34px"><option value="REINTEGRABLE">Reintegrable (vuelve al stock)</option><option value="MERMA">Merma (no vuelve)</option></select></td></tr>`; }).join("")}
          </tbody></table></div>
          <div style="text-align:right;margin-top:1rem"><button class="btn btn-primary">Registrar recepción</button></div></form></section>`
      : `<section class="card"><p class="empty">${ic("check")}No hay devoluciones pendientes de recepción.</p></section>` });
  };
  function formMovimientoInv(pre = {}) {
    abrirDrawer({ titulo: "Movimiento manual de inventario", sub: "Entradas y salidas sin documento de origen, o ajuste al stock correcto.", boton: "Registrar movimiento", cuerpo: `
      <div class="form-grid">
        <div class="field span2"><label for="mi-prod">Producto<span class="req">*</span></label><select id="mi-prod" name="producto">${opciones(DB.existencias.filter((e, i, a) => a.findIndex((x) => x.cod === e.cod) === i).map((e) => [e.cod, e.nombre]), pre.producto)}</select></div>
        <div class="field"><label for="mi-alm">Almacén<span class="req">*</span></label><select id="mi-alm" name="almacen">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), pre.almacen || "ALM-TRU")}</select></div>
        <div class="field"><label for="mi-tipo">Tipo<span class="req">*</span></label><select id="mi-tipo" name="tipo"><option value="ENTRADA">Entrada</option><option value="SALIDA">Salida</option><option value="AJUSTE">Ajuste al stock correcto</option></select></div>
        <div class="field" id="mi-cant-w"><label for="mi-cant">Cantidad<span class="req">*</span></label><input id="mi-cant" name="cantidad" type="number" min="1" step="1"></div>
        <div class="field" id="mi-saldo-w" hidden><label for="mi-saldo">Stock correcto<span class="req">*</span></label><input id="mi-saldo" name="saldo" type="number" min="0" step="1"><span class="hint" id="mi-actual"></span></div>
        <div class="field span2"><label for="mi-mot">Motivo<span class="req">*</span></label><textarea id="mi-mot" name="motivo" rows="2" placeholder="Ej.: unidades encontradas en exhibición"></textarea></div>
        <div class="field span2"><label for="mi-ref">Referencia</label><input id="mi-ref" name="referencia" placeholder="Documento o acta, si existe"></div>
      </div>`,
      alAbrir: (f) => { const upd = () => { const aj = f.tipo.value === "AJUSTE"; $("#mi-cant-w").hidden = aj; $("#mi-saldo-w").hidden = !aj;
          const e = DB.existencias.find((x) => x.cod === f.producto.value && x.cod_almacen === f.almacen.value); $("#mi-actual").textContent = `Stock físico actual: ${e ? e.fisico : 0} u.`; };
        f.tipo.onchange = f.producto.onchange = f.almacen.onchange = upd; upd(); },
      enviar: async (f) => {
        const aj = f.tipo.value === "AJUSTE";
        if (!validar(f, [aj ? ["saldo", (v) => v !== "" && +v >= 0, "Indica el stock correcto."] : ["cantidad", (v) => +v >= 1, "La cantidad debe ser mayor que cero."], ["motivo", (v) => v.length >= 5, "Explica el motivo."]])) return false;
        const r = await api("/inventario/movimientos", { producto: f.producto.value, almacen: f.almacen.value, tipo: f.tipo.value, cantidad: +f.cantidad.value, saldo: +f.saldo.value, motivo: f.motivo.value.trim(), referencia: f.referencia.value.trim() });
        return `Movimiento ${r.cod} registrado. Nuevo saldo: ${r.saldo} u.`;
      } });
  }
  function formConteo() {
    abrirDrawer({ titulo: "Registrar conteo físico", sub: "La diferencia con el sistema se ajusta recién al confirmar el conteo.", boton: "Registrar conteo", cuerpo: `
      <div class="form-grid">
        <div class="field span2"><label for="cf-prod">Producto<span class="req">*</span></label><select id="cf-prod" name="producto">${opciones(DB.existencias.filter((e, i, a) => a.findIndex((x) => x.cod === e.cod) === i).map((e) => [e.cod, e.nombre]))}</select></div>
        <div class="field"><label for="cf-alm">Almacén<span class="req">*</span></label><select id="cf-alm" name="almacen">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), "ALM-TRU")}</select></div>
        <div class="field"><label for="cf-cant">Cantidad contada<span class="req">*</span></label><input id="cf-cant" name="contada" type="number" min="0" step="1"></div>
        <div class="field span2"><label for="cf-obs">Observación</label><textarea id="cf-obs" name="observacion" rows="2"></textarea></div>
      </div>`,
      enviar: async (f) => { if (!validar(f, [["contada", (v) => v !== "" && +v >= 0, "Indica la cantidad contada."]])) return false;
        const r = await api("/inventario/conteos", { producto: f.producto.value, almacen: f.almacen.value, contada: +f.contada.value, observacion: f.observacion.value.trim() });
        state.sel.irAjustes = true;
        return `Conteo ${r.cod} registrado: sistema ${r.registrado}, contado ${f.contada.value}, diferencia ${r.diferencia > 0 ? "+" : ""}${r.diferencia}. Confírmalo para ajustar el stock.`; } });
  }
  function formTransferencia(pre = {}) {
    abrirDrawer({ titulo: pre.sugerencia ? `Transferencia sugerida ${esc(pre.sugerencia)}` : "Transferir entre almacenes", sub: "Genera la salida en el origen y la entrada en el destino en una sola operación.", boton: "Transferir", cuerpo: `
      ${pre.sugerencia ? `<p class="alert alert-info top">${ic("info")}Sugerencia de la IA: puedes ajustar la cantidad antes de confirmar.</p>` : ""}
      <div class="form-grid">
        <div class="field span2"><label for="tf-prod">Producto<span class="req">*</span></label><select id="tf-prod" name="producto">${opciones(DB.existencias.filter((e, i, a) => a.findIndex((x) => x.cod === e.cod) === i).map((e) => [e.cod, e.nombre]), pre.producto)}</select></div>
        <div class="field"><label for="tf-ori">Origen<span class="req">*</span></label><select id="tf-ori" name="origen">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), pre.origen || "ALM-LIM")}</select><span class="hint" id="tf-disp"></span></div>
        <div class="field"><label for="tf-des">Destino<span class="req">*</span></label><select id="tf-des" name="destino">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), pre.destino || "ALM-TRU")}</select></div>
        <div class="field"><label for="tf-cant">Cantidad<span class="req">*</span></label><input id="tf-cant" name="cantidad" type="number" min="1" step="1" value="${pre.cantidad || ""}"></div>
        <div class="field span2"><label for="tf-mot">Motivo<span class="req">*</span></label><textarea id="tf-mot" name="motivo" rows="2">${esc(pre.motivo || "")}</textarea></div>
      </div>`,
      alAbrir: (f) => { const upd = () => { const e = DB.existencias.find((x) => x.cod === f.producto.value && x.cod_almacen === f.origen.value); $("#tf-disp").textContent = `Disponible en el origen: ${e ? e.stock : 0} u.`; };
        f.producto.onchange = f.origen.onchange = upd; upd(); },
      enviar: async (f) => {
        if (!validar(f, [["cantidad", (v) => +v >= 1, "La cantidad debe ser mayor que cero."], ["destino", (v) => v !== f.origen.value, "Elige un destino distinto del origen."], ["motivo", (v) => v.length >= 5, "Explica el motivo."]])) return false;
        const r = await api("/inventario/transferencias", { producto: f.producto.value, origen: f.origen.value, destino: f.destino.value, cantidad: +f.cantidad.value, motivo: f.motivo.value.trim(), sugerencia: pre.sugerencia || null });
        return `Transferencia ${r.cod} registrada: salida del origen y entrada en el destino.`;
      } });
  }

  /* ---------- M3 Abastecimiento y Proveedores ---------- */
  // Panel lateral reutilizable para formularios de operación (registrar factura, pagar, recibir, etc.)
  function abrirDrawer({ titulo, sub = "", cuerpo, boton = "Guardar", alAbrir, enviar }) {
    const dlg = $("#drawer");
    dlg.innerHTML = `<form id="dw-form" novalidate style="display:contents">
      <div class="drawer-head"><div><h2>${titulo}</h2>${sub ? `<p>${sub}</p>` : ""}</div><button type="button" class="btn btn-ghost" id="dw-cerrar" aria-label="Cerrar">${ic("close")}</button></div>
      <div class="drawer-body"><div id="dw-error"></div>${cuerpo}</div>
      <div class="drawer-foot"><button type="button" class="btn btn-outline" id="dw-cancelar">Cancelar</button><button class="btn btn-primary" id="dw-ok">${boton}</button></div></form>`;
    dlg.showModal();
    const form = $("#dw-form"), btn = $("#dw-ok");
    $("#dw-cerrar").onclick = $("#dw-cancelar").onclick = () => dlg.close();
    if (alAbrir) alAbrir(form);
    const primero = $("input:not([disabled]):not([type=hidden]),select:not([disabled]),textarea", dlg); if (primero) primero.focus();
    form.onsubmit = async (e) => {
      e.preventDefault();
      btn.disabled = true; const txt = btn.textContent; btn.textContent = "Guardando…";
      try {
        const msg = await enviar(form);
        if (msg === false) { btn.disabled = false; btn.textContent = txt; return; }
        dlg.close(); await cargar(); if (msg) toast(msg, "ok"); router();
      } catch (err) {
        $("#dw-error").innerHTML = `<p class="alert alert-err top" role="alert">${ic("alert")}${esc(err.message)}</p>`;
        $(".drawer-body", dlg).scrollTop = 0; btn.disabled = false; btn.textContent = txt;
      }
    };
  }
  const libreSol = (s) => s.cant - (s.comprometida || 0);
  V.m3solicitudes = () => {
    const activas = DB.solicitudes.filter((s) => s.estadoCod !== "DESCARTADA");
    return layout({ modulo: "m3", crumbs: crumbs(["Abastecimiento y Proveedores"]), titulo: `Solicitudes de reposición<span class="rf-chip">RF-037, RF-048, RF-058, RF-059</span>`,
      sub: "Selecciona las solicitudes con unidades por comprar y genera una orden de compra.",
      acciones: `<button class="btn btn-outline" id="sol-nueva">${ic("plus")} Nueva solicitud</button><button class="btn btn-primary" id="gen-orden">Generar orden</button>`,
      tabs: tabsDe("m3", "#/m3/solicitudes"), cuerpo: `
      <section class="card flush">
        <div class="table-wrap"><table class="responsive"><thead><tr><th><span class="sr-only">Seleccionar</span></th><th>Solicitud</th><th>Producto</th><th>Almacén</th><th class="num">Solicitado</th><th class="num">En compra</th><th class="num">Recibido</th><th>Origen</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${DB.solicitudes.map((s) => {
          const elegible = s.estadoCod !== "DESCARTADA" && libreSol(s) > 0;
          return `<tr class="${s.estadoCod === "DESCARTADA" ? "inactive" : ""}"><td data-label="Seleccionar">${elegible ? `<input type="checkbox" class="sel-sol" value="${esc(s.cod)}" ${s.estadoCod === "PENDIENTE" ? "checked" : ""} aria-label="Seleccionar ${esc(s.cod)}" style="width:18px;min-height:18px">` : ""}</td>
          <td data-label="Solicitud"><span class="code">${esc(s.cod)}</span></td><td data-label="Producto"><strong>${esc(prod(s.prod).nombre)}</strong></td><td data-label="Almacén">${esc(s.almacen)}</td>
          <td data-label="Solicitado" class="num">${s.cant}</td><td data-label="En compra" class="num">${s.comprometida}</td><td data-label="Recibido" class="num">${s.recibida}</td>
          <td data-label="Origen">${esc(s.origen)}${s.ia ? ` <button class="link-btn" data-why="${esc(s.cod)}" aria-expanded="false">¿Por qué?</button>` : ""}</td>
          <td data-label="Estado">${badge(s.estado)}${s.motivoDescarte ? `<div class="muted" style="font-size:.74rem">${esc(s.motivoDescarte)}</div>` : ""}</td>
          <td data-label=""><div class="row-actions">${s.estadoCod !== "DESCARTADA" && !s.comprometida ? `<button class="btn btn-ghost btn-sm" data-descartar="${esc(s.cod)}" title="Descartar">${ic("ban")}<span class="sr-only">Descartar ${esc(s.cod)}</span></button>` : ""}</div></td></tr>
          ${s.ia ? `<tr hidden id="why-${esc(s.cod)}"><td colspan="10"><div class="ai-box"><strong>Explicación de la IA:</strong> ${esc(s.ia)}</div></td></tr>` : ""}`; }).join("") || vacio("No hay solicitudes.", 10)}
        </tbody></table></div></section>
      <p class="alert alert-info">${ic("info")}Las recomendaciones de IA son sugerencias: una persona autorizada las revisa antes de generar la orden (RNF-063). ${activas.length} solicitud(es) activas.</p>` });
  };

  const totalOC = (lineas) => lineas.reduce((s, l) => s + l.cant * l.precio, 0);
  V.m3orden = () => {
    const ruc = state.ocRuc || (DB.proveedores[0] || {}).ruc;
    const ofertas = DB.ofertas.filter((o) => o.ruc === ruc);
    return layout({ modulo: "m3", crumbs: crumbs(["Abastecimiento y Proveedores", "#/m3/solicitudes"], ["Nueva orden"]), titulo: `Orden de compra<span class="rf-chip">RF-048, RF-051</span>`,
      sub: "Arma la orden con las ofertas vigentes del proveedor y confírmala.",
      acciones: `<a class="btn btn-outline" href="#/m3/solicitudes" id="oc-salir">Cancelar</a><button class="btn btn-outline" id="borr-oc">${state.ocEditando ? "Guardar cambios del borrador" : "Guardar borrador"}</button>${state.ocEditando ? "" : `<button class="btn btn-primary" id="conf-oc">Confirmar orden</button>`}`, tabs: tabsDe("m3", "#/m3/orden"), cuerpo: `
      ${state.ocEditando ? `<p class="alert alert-info top">${ic("edit")}Editando la orden en borrador ${esc(state.ocEditando)}. Al terminar, confírmala desde la pestaña Órdenes.</p>` : ""}
      <section class="card"><div class="card-head"><h2>Cabecera</h2></div>
        <form id="f-oc" class="form-row" novalidate>
          <div class="field"><label for="oc-prov">Proveedor</label><select id="oc-prov" name="ruc">${opciones(DB.proveedores.map((p) => [p.ruc, `${p.nombre} · RUC ${p.ruc}`]), ruc)}</select></div>
          <div class="field"><label for="oc-alm">Almacén de destino</label><select id="oc-alm" name="alm">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]), state.sel.ocAlmacen)}</select></div>
          <div class="field"><label for="oc-ent">Entrega esperada</label><input id="oc-ent" name="ent" type="date" value="${masDias(7)}" min="${hoyISO()}"></div>
        </form></section>
      <div class="grid g2e stack">
        <section class="card"><div class="card-head"><h2>Ofertas vigentes del proveedor</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>Oferta</th><th class="num">Precio unitario</th><th class="num">Plazo</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
          ${ofertas.map((o) => `<tr><td data-label="Producto">${esc(prod(o.prod).nombre)}</td><td data-label="Oferta"><span class="code">${esc(o.cod)}</span></td><td data-label="Precio" class="num">${money(o.precio)}</td><td data-label="Plazo" class="num">${o.plazo} días</td><td data-label=""><button class="btn btn-outline btn-sm" data-oferta="${esc(o.cod)}">Agregar</button></td></tr>`).join("") || vacio("Este proveedor no tiene ofertas vigentes.", 5)}
          </tbody></table></div></section>
        <section class="card"><div class="card-head"><h2>Líneas de compra</h2></div><div id="lineas-oc"></div></section>
      </div>
      <p class="alert alert-info">${ic("info")}Si el importe alcanza el umbral vigente (${money(DB.umbralAprobacion)}), la orden pasa a aprobación; si no, queda lista para envío.</p>` });
  };

  function pintarLineasOC() {
    $("#lineas-oc").innerHTML = state.lineasOC.length ? `<div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>Solicitud</th><th class="num">Cant.</th><th class="num">Precio unitario</th><th class="num">Importe</th><th><span class="sr-only">Quitar</span></th></tr></thead><tbody>
      ${state.lineasOC.map((l, i) => `<tr><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Solicitud"><span class="code">${esc(l.sol || "—")}</span></td><td data-label="Cant." class="num"><input type="number" min="1" value="${l.cant}" data-ocqty="${i}" aria-label="Cantidad" style="width:84px;min-height:34px"></td><td data-label="Precio" class="num">${money(l.precio)}</td><td data-label="Importe" class="num">${money(l.cant * l.precio)}</td><td data-label=""><button class="btn btn-ghost btn-sm" data-ocdel="${i}">Quitar</button></td></tr>`).join("")}
      </tbody></table></div><div class="totals"><span class="big">Total: ${money(totalOC(state.lineasOC))}</span></div>` : `<p class="empty">${ic("inbox")}Agrega líneas desde las ofertas del proveedor.</p>`;
  }

  const lineasOCTabla = (o) => `<div class="table-wrap"><table class="responsive"><thead><tr><th>#</th><th>Producto</th><th class="num">Pedido</th><th class="num">Recibido conforme</th><th class="num">Pendiente</th><th class="num">Precio unitario</th><th class="num">Importe</th></tr></thead><tbody>
    ${o.lineas.map((l) => `<tr><td data-label="#">${l.linea}</td><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Pedido" class="num">${l.cant}</td><td data-label="Recibido" class="num">${l.recibido}</td><td data-label="Pendiente" class="num">${Math.max(l.cant - l.recibido, 0)}</td><td data-label="Precio" class="num">${money(l.precio)}</td><td data-label="Importe" class="num">${money(l.cant * l.precio)}</td></tr>`).join("")}
    </tbody></table></div>`;
  const resumenOC = (o) => `
    <dl class="details"><div><dt>Orden</dt><dd>${esc(o.cod)}</dd></div><div><dt>Proveedor</dt><dd>${esc(o.proveedor)}</dd></div><div><dt>Estado</dt><dd>${badge(o.estado)}</dd></div>
    <div><dt>Almacén</dt><dd>${esc(o.almacen)}</dd></div><div><dt>Entrega esperada</dt><dd>${esc(o.entrega)}</dd></div><div><dt>Total</dt><dd><strong>${money(o.total)}</strong></dd></div>
    ${o.solicitudes ? `<div><dt>Atiende solicitudes</dt><dd>${esc(o.solicitudes)}</dd></div>` : ""}${o.envio ? `<div><dt>Enviada</dt><dd>${esc(o.envio)} · ${esc(o.refEnvio || "")}</dd></div>` : ""}
    ${o.motivoCancelacion ? `<div><dt>Motivo de cancelación</dt><dd>${esc(o.motivoCancelacion)}</dd></div>` : ""}</dl>
    <div style="margin-top:1rem">${lineasOCTabla(o)}</div>`;

  V.m3aprobacion = () => {
    const pend = DB.ordenes.filter((o) => o.estadoCod === "PENDIENTE_APROBACION");
    const o = pend.find((x) => x.cod === state.sel.orden) || pend[0];
    return layout({ modulo: "m3", crumbs: crumbs(["Abastecimiento y Proveedores", "#/m3/solicitudes"], ["Aprobación"]), titulo: `Aprobación de órdenes<span class="rf-chip">RF-052, RF-053</span>`,
      sub: "Revisa las órdenes que superan el umbral y registra tu decisión.", tabs: tabsDe("m3", "#/m3/aprobacion"), cuerpo: o ? `
      ${pend.length > 1 ? `<section class="card"><div class="field" style="margin:0"><label for="apr-sel">Orden pendiente</label><select id="apr-sel">${opciones(pend.map((x) => [x.cod, `${x.cod} · ${x.proveedor} · ${money(x.total)}`]), o.cod)}</select></div></section>` : ""}
      <div class="grid g2">
        <section class="card"><div class="card-head"><h2>Orden de compra</h2></div>${resumenOC(o)}</section>
        <section class="card"><div class="card-head"><h2>Decisión</h2></div>
          <form id="f-apr" novalidate data-orden="${esc(o.cod)}">
            <div class="field"><label for="a-res">Resultado</label><select id="a-res" name="res"><option value="">Selecciona…</option><option value="APROBADA">Aprobada</option><option value="RECHAZADA">Rechazada</option></select></div>
            <div class="field"><label for="a-com">Comentario</label><textarea id="a-com" name="com" rows="4"></textarea><span class="hint">Obligatorio si rechazas la orden.</span></div>
            <button class="btn btn-primary btn-block">Resolver</button></form></section>
      </div>` : `<section class="card"><p class="empty">${ic("check")}No hay órdenes pendientes de aprobación. Las que alcancen el umbral de ${money(DB.umbralAprobacion)} aparecerán aquí.</p></section>` });
  };

  const ESTADOS_OC_ABIERTOS = ["PENDIENTE_APROBACION", "LISTA_ENVIO", "ENVIADA", "PARCIALMENTE_RECIBIDA", "RECIBIDA"];
  V.m3ordenes = () => {
    const o = DB.ordenes.find((x) => x.cod === state.sel.orden) || DB.ordenes.find((x) => ESTADOS_OC_ABIERTOS.includes(x.estadoCod)) || DB.ordenes[0];
    const acc = [];
    if (o) {
      if (["BORRADOR", "PENDIENTE_APROBACION", "LISTA_ENVIO", "ENVIADA", "RECHAZADA"].includes(o.estadoCod) && !o.lineas.some((l) => l.recibido > 0)) acc.push(`<button class="btn btn-danger" id="oc-cancelar">Cancelar orden</button>`);
      if (o.estadoCod === "BORRADOR") acc.push(`<button class="btn btn-outline" id="oc-editar">${ic("edit")} Editar</button><button class="btn btn-primary" id="oc-confirmar">Confirmar orden</button>`);
      if (o.estadoCod === "LISTA_ENVIO") acc.push(`<button class="btn btn-primary" id="oc-enviar">Registrar envío</button>`);
      if (["ENVIADA", "PARCIALMENTE_RECIBIDA"].includes(o.estadoCod)) acc.push(`<a class="btn btn-primary" href="#/m3/recepcion" data-orden="${esc(o.cod)}">Registrar recepción</a>`);
      if (["RECIBIDA", "PARCIALMENTE_RECIBIDA"].includes(o.estadoCod)) acc.push(`<button class="btn btn-outline" id="oc-cerrar">Cerrar orden</button>`);
    }
    return layout({ modulo: "m3", crumbs: crumbs(["Abastecimiento y Proveedores", "#/m3/solicitudes"], ["Órdenes"]), titulo: `Órdenes de compra<span class="rf-chip">RF-054, RF-056, RF-057, RF-060</span>`,
      sub: "Selecciona una orden para ver su avance y continuar su ciclo: envío, recepción y cierre.", tabs: tabsDe("m3", "#/m3/ordenes"), cuerpo: `
      <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>Orden</th><th>Proveedor</th><th>Almacén</th><th>Fecha</th><th>Entrega</th><th>Estado</th><th class="num">Total</th></tr></thead><tbody>
      ${DB.ordenes.map((x) => `<tr ${o && x.cod === o.cod ? 'style="background:var(--primary-50)"' : ""}><td data-label="Orden"><button class="link-btn" data-sel-oc="${esc(x.cod)}">${esc(x.cod)}</button></td><td data-label="Proveedor">${esc(x.proveedor)}</td><td data-label="Almacén">${esc(x.almacen)}</td><td data-label="Fecha">${esc(x.fecha)}</td><td data-label="Entrega">${esc(x.entrega)}</td><td data-label="Estado">${badge(x.estado)}</td><td data-label="Total" class="num">${money(x.total)}</td></tr>`).join("") || vacio("Sin órdenes.", 7)}
      </tbody></table></div></section>
      ${o ? `<section class="card"><div class="card-head"><h2>Orden ${esc(o.cod)}</h2><div class="head-actions">${acc.join("")}</div></div>${resumenOC(o)}</section>` : ""}` });
  };

  V.m3recepcion = () => {
    const abiertas = DB.ordenes.filter((x) => ["ENVIADA", "PARCIALMENTE_RECIBIDA"].includes(x.estadoCod));
    const o = abiertas.find((x) => x.cod === state.sel.recepcion) || abiertas[0];
    return layout({ modulo: "m3", crumbs: crumbs(["Abastecimiento y Proveedores", "#/m3/solicitudes"], ["Recepción de mercadería"]), titulo: `Recepción de mercadería<span class="rf-chip">RF-055, RF-061</span>`,
      sub: "Registra lo que llegó del proveedor. Las unidades conformes entran al kárdex; las defectuosas generan una incidencia.", tabs: tabsDe("m3", "#/m3/recepcion"), cuerpo: `
      ${o ? `<section class="card"><div class="card-head"><h2>Orden enviada</h2>
          ${abiertas.length > 1 ? `<select id="rc-sel" style="width:auto">${opciones(abiertas.map((x) => [x.cod, `${x.cod} · ${x.proveedor}`]), o.cod)}</select>` : badge(o.estado)}</div>
        <dl class="details"><div><dt>Orden</dt><dd>${esc(o.cod)}</dd></div><div><dt>Proveedor</dt><dd>${esc(o.proveedor)}</dd></div><div><dt>Almacén de destino</dt><dd>${esc(o.almacen)}</dd></div></dl>
        <form id="f-rec" novalidate data-orden="${esc(o.cod)}" style="margin-top:1rem">
          <div class="table-wrap"><table class="responsive"><thead><tr><th>#</th><th>Producto</th><th class="num">Pendiente</th><th>Conforme</th><th>Defectuosa</th><th>Incidencia (si hay defectuosas)</th></tr></thead><tbody>
          ${o.lineas.map((l) => { const pend = Math.max(l.cant - l.recibido, 0); return `<tr><td data-label="#">${l.linea}</td><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Pendiente" class="num">${pend}</td>
            <td data-label="Conforme"><input type="number" name="ok${l.linea}" min="0" max="${pend}" value="${pend}" ${pend ? "" : "disabled"} style="width:90px;min-height:34px" aria-label="Unidades conformes de la línea ${l.linea}"></td>
            <td data-label="Defectuosa"><input type="number" name="def${l.linea}" min="0" value="0" ${pend ? "" : "disabled"} style="width:90px;min-height:34px" aria-label="Unidades defectuosas de la línea ${l.linea}"></td>
            <td data-label="Incidencia"><input name="inc${l.linea}" placeholder="Describe el daño o la diferencia" ${pend ? "" : "disabled"} style="min-height:34px"></td></tr>`; }).join("")}
          </tbody></table></div>
          <div style="text-align:right;margin-top:1rem"><button class="btn btn-primary">Registrar recepción</button></div></form></section>`
      : `<section class="card"><p class="empty">${ic("inbox")}No hay órdenes enviadas pendientes de recepción. Registra el envío de una orden en la pestaña Órdenes.</p></section>`}
      <section class="card flush"><div class="card-head"><h2>Recepciones registradas</h2><span class="muted">${DB.recepciones.length} recepción(es)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Recepción</th><th>Fecha</th><th>Orden</th><th>Proveedor</th><th>Producto</th><th class="num">Conforme</th><th class="num">Defectuosa</th><th>Incidencia</th></tr></thead><tbody>
        ${DB.recepciones.flatMap((r) => r.lineas.map((l, i) => `<tr><td data-label="Recepción">${i ? "" : `<span class="code">${esc(r.cod)}</span>`}</td><td data-label="Fecha">${i ? "" : esc(r.fecha)}</td><td data-label="Orden">${i ? "" : esc(r.orden)}</td><td data-label="Proveedor">${i ? "" : esc(r.proveedor)}</td>
          <td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Conforme" class="num">${l.conforme}</td><td data-label="Defectuosa" class="num">${l.defectuosa ? `<span class="badge b-warn">${l.defectuosa}</span>` : 0}</td><td data-label="Incidencia">${esc(l.incidencia || "—")}</td></tr>`)).join("") || vacio("Aún no hay recepciones.", 8)}
        </tbody></table></div></section>` });
  };

  /* ---------- M4 Finanzas y Pagos ---------- */
  V.m4cobros = () => {
    const c = DB.cobros.find((x) => x.pedido === state.sel.cobro) || DB.cobros[0];
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos"]), titulo: "Cobros de pedidos", sub: "Registra el pago de un pedido pendiente.",
      tabs: tabsDe("m4", "#/m4/cobros"), cuerpo: `
      <div class="grid g2">
        <section class="card"><div class="card-head"><h2>Pedidos pendientes de pago</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Pedido</th><th>Cliente</th><th>Fecha</th><th class="num">Total</th></tr></thead><tbody>
          ${DB.cobros.map((x) => `<tr><td data-label="Pedido"><button class="link-btn" data-cobro="${esc(x.pedido)}">${esc(x.pedido)}</button></td><td data-label="Cliente">${esc(x.cliente)}</td><td data-label="Fecha">${esc(x.fecha)}</td><td data-label="Total" class="num">${money(x.total)}</td></tr>`).join("") || vacio("No hay pedidos pendientes de pago.", 4)}
          </tbody></table></div></section>
        <section class="card"><div class="card-head"><h2>Registro de pago</h2></div>
          ${c ? `<form id="f-pago" novalidate>
            <div class="field"><label for="pg-ped">Pedido</label><input id="pg-ped" name="pedido" value="${esc(c.pedido)}" readonly></div>
            <div class="field"><label for="pg-imp">Importe</label><input id="pg-imp" name="importe" inputmode="decimal" value="${c.total.toFixed(2)}"></div>
            <div class="field"><label for="pg-met">Método</label><select id="pg-met" name="metodo"><option value="TARJETA">Tarjeta</option><option value="TRANSFERENCIA">Transferencia</option><option value="BILLETERA">Yape / Plin</option><option value="EFECTIVO">Efectivo</option></select></div>
            <div class="field"><label for="pg-ref">Referencia de la operación</label><input id="pg-ref" name="ref" placeholder="Código de la pasarela o del banco"></div>
            <button class="btn btn-primary btn-block">Registrar pago</button></form>` : `<p class="empty">Selecciona un pedido pendiente.</p>`}</section>
      </div>` });
  };

  V.m4comprobante = () => {
    const lista = DB.porFacturar;
    const p = lista.find((x) => x.cod === state.sel.comprobante) || lista[0];
    const out = state.sel.comprobanteEmitido;
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Comprobantes"]), titulo: "Comprobantes de venta",
      sub: "Con el pago aprobado, emite la boleta o factura electrónica del pedido.", tabs: tabsDe("m4", "#/m4/comprobante"), cuerpo: `
      ${out ? `<p class="alert alert-ok" style="margin-top:0">${ic("check")}${esc(out.tipo)} ${esc(out.serie)}-${esc(out.numero)} emitida por ${money(out.total)} (op. gravada ${money(out.subtotal)} + IGV ${money(out.igv)}).</p>` : ""}
      <div class="grid g2e stack" style="margin-top:1rem">
        <section class="card"><div class="card-head"><h2>Emitir comprobante</h2></div>
          ${p ? `<form id="f-comp" novalidate>
            <div class="field"><label for="c-ped">Pedido pagado</label><select id="c-ped" name="pedido">${opciones(lista.map((x) => [x.cod, `${x.cod} · ${x.cliente} · ${money(x.total)}`]), p.cod)}</select></div>
            <div class="form-row"><div class="field"><label for="c-tipo">Tipo</label><select id="c-tipo" name="tipo"><option value="BOLETA">Boleta</option><option value="FACTURA">Factura</option></select></div>
            <div class="field"><label for="c-serie">Serie</label><input id="c-serie" name="serie" value="B001" maxlength="4"></div></div>
            <div class="field"><label for="c-env">Entrega del comprobante</label><select id="c-env"><option>Electrónico por correo (sin papel)</option><option>Impreso</option></select></div>
            <button class="btn btn-primary btn-block">Emitir</button></form>` : `<p class="empty">No hay pedidos pagados pendientes de comprobante.</p>`}</section>
        <section class="card"><div class="card-head"><h2>Comprobantes emitidos</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Comprobante</th><th>Pedido</th><th>Fecha</th><th class="num">Total</th></tr></thead><tbody>
          ${DB.comprobantes.map((x) => `<tr><td data-label="Comprobante">${esc(x.tipo)} ${esc(x.serie)}-${esc(x.numero)}</td><td data-label="Pedido">${esc(x.pedido)}</td><td data-label="Fecha">${esc(x.fecha)}</td><td data-label="Total" class="num">${money(x.total)}</td></tr>`).join("") || vacio("Sin comprobantes.", 4)}
          </tbody></table></div></section>
      </div>` });
  };

  V.m4conciliacion = () => {
    const abiertas = (DB.diferencias || []).filter((d) => d.estadoCod === "ABIERTA");
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Conciliación bancaria"]), titulo: `Conciliación bancaria<span class="rf-chip">RF-083–088</span>`,
      sub: "Importa el extracto, relaciona cada movimiento con su operación y resuelve las diferencias.",
      acciones: `<button class="btn btn-primary" id="cb-importar">${ic("plus")} Importar extracto (CSV)</button>`, tabs: tabsDe("m4", "#/m4/conciliacion"), cuerpo: `
      <section class="grid g3" style="margin-bottom:1.25rem">
        <div class="kpi"><span class="kico">${ic("clock")}</span><div><div class="v">${DB.movBanco.filter((m) => m.estado !== "Conciliado").length}</div><div class="l">Movimientos por conciliar</div></div></div>
        <div class="kpi"><span class="kico">${ic("alert")}</span><div><div class="v">${abiertas.length}</div><div class="l">Diferencias abiertas</div></div></div>
        <div class="kpi"><span class="kico">${ic("inbox")}</span><div><div class="v">${(DB.importaciones || []).length}</div><div class="l">Extractos importados</div></div></div></section>
      <section class="card flush"><div class="card-head"><h2>Movimientos bancarios</h2></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Movimiento</th><th>Fecha</th><th>Concepto</th><th class="num">Importe</th><th>Coincidencia</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody id="mb-body"></tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Diferencias de conciliación</h2><span class="muted">${(DB.diferencias || []).length} registrada(s)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Diferencia</th><th>Movimiento</th><th>Tipo</th><th>Concepto</th><th class="num">Importe</th><th>Estado</th><th>Resolución</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${(DB.diferencias || []).map((d) => `<tr><td data-label="Diferencia"><span class="code">${esc(d.cod)}</span></td><td data-label="Movimiento">${esc(d.mov || "—")}</td><td data-label="Tipo">${esc(d.tipo)}</td><td data-label="Concepto">${esc(d.concepto || "")}</td><td data-label="Importe" class="num">${money(d.importe)}</td>
          <td data-label="Estado">${d.estadoCod === "ABIERTA" ? `<span class="badge b-warn">Abierta</span>` : `<span class="badge b-ok">Resuelta</span>`}</td><td data-label="Resolución">${esc(d.motivo || "—")}${d.op ? ` <span class="code">${esc(d.op)}</span>` : ""}</td>
          <td data-label="">${d.estadoCod === "ABIERTA" ? `<button class="btn btn-outline btn-sm" data-resdif="${esc(d.cod)}">Resolver</button>` : ""}</td></tr>`).join("") || vacio("Sin diferencias registradas.", 8)}
        </tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Extractos importados</h2></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Importación</th><th>Cuenta</th><th>Periodo</th><th>Carga</th><th class="num">Movimientos</th><th>Resultado</th></tr></thead><tbody>
        ${(DB.importaciones || []).map((i) => `<tr><td data-label="Importación"><span class="code">${esc(i.cod)}</span></td><td data-label="Cuenta">${esc(i.cuenta)}</td><td data-label="Periodo">${esc(i.desde)} – ${esc(i.hasta)}</td><td data-label="Carga">${esc(i.carga)}</td><td data-label="Movimientos" class="num">${i.movimientos}</td><td data-label="Resultado">${esc(i.resultado)}</td></tr>`).join("") || vacio("Sin extractos.", 6)}
        </tbody></table></div></section>
      <p class="alert alert-info">${ic("info")}Las coincidencias se sugieren por importe, sentido y cuenta. Deshacer una conciliación o resolver una diferencia pide motivo y queda en la auditoría.</p>` });
  };
  function pintarMovs() {
    $("#mb-body").innerHTML = DB.movBanco.map((m) => `<tr><td data-label="Movimiento"><span class="code">${esc(m.cod)}</span></td><td data-label="Fecha">${esc(m.fecha)}</td><td data-label="Concepto">${esc(m.concepto)}</td>
      <td data-label="Importe" class="num" style="font-weight:600;color:${m.importe < 0 ? "var(--err-tx)" : "var(--ok-tx)"}">${money(m.importe)}</td><td data-label="Coincidencia">${esc(m.sugerido || "—")}</td><td data-label="Estado">${badge(m.estado)}</td>
      <td data-label=""><div class="row-actions">${m.estado === "Sugerido" ? `<button class="btn btn-outline btn-sm" data-conc="${esc(m.cod)}">Conciliar</button>` : m.estado === "Conciliado" ? `<button class="btn btn-ghost btn-sm" data-undo="${esc(m.conciliacion)}" data-mov="${esc(m.cod)}">Deshacer</button>`
        : (DB.diferencias || []).some((d) => d.mov === m.cod && d.estadoCod === "ABIERTA") ? `<span class="badge b-warn">Con diferencia</span>` : `<button class="btn btn-ghost btn-sm" data-dif="${esc(m.cod)}">Registrar diferencia</button>`}</div></td></tr>`).join("") || vacio("Sin movimientos importados.", 7);
  }
  // RF-083 · Importación del extracto bancario (CSV)
  function formImportarExtracto() {
    abrirDrawer({ titulo: "Importar extracto bancario", sub: "Archivo CSV con columnas fecha, concepto, importe y referencia (máx. 1 MB y 500 filas).", boton: "Importar", cuerpo: `
      <div class="field"><label for="ib-cta">Cuenta bancaria<span class="req">*</span></label><select id="ib-cta" name="cuenta">${opciones(DB.cuentasBancarias.map((x) => [x.cod, x.nombre]))}</select></div>
      <div class="field"><label for="ib-arch">Archivo CSV<span class="req">*</span></label><input id="ib-arch" name="archivo" type="file" accept=".csv,text/csv"><span class="hint">Fechas AAAA-MM-DD; importes negativos son egresos. <button type="button" class="link-btn" id="ib-ej">Descargar plantilla de ejemplo</button></span></div>
      <div id="ib-prev"></div>`,
      alAbrir: (f) => {
        $("#ib-ej").onclick = () => descargar("extracto_ejemplo.csv", `fecha,concepto,importe,referencia\n${hoyISO()},Abono pasarela IZI lote 9100,278.80,IZI-9100\n${hoyISO()},Comisión por transferencias,-12.50,\n`, "text/csv");
        f.archivo.onchange = async () => {
          const a = f.archivo.files[0]; f._filas = null;
          if (!a) return;
          if (a.size > 1024 * 1024) { $("#ib-prev").innerHTML = `<p class="alert alert-err">${ic("alert")}El archivo supera 1 MB (RNF-050).</p>`; return; }
          if (!/\.csv$/i.test(a.name)) { $("#ib-prev").innerHTML = `<p class="alert alert-err">${ic("alert")}Solo se aceptan archivos .csv (RNF-049).</p>`; return; }
          const filas = parseCSV(await a.text());
          const cab = (filas.shift() || []).map((x) => x.trim().toLowerCase());
          const ix = ["fecha", "concepto", "importe", "referencia"].map((k) => cab.indexOf(k));
          if (ix.slice(0, 3).some((i) => i < 0)) { $("#ib-prev").innerHTML = `<p class="alert alert-err">${ic("alert")}Faltan columnas: se esperan fecha, concepto, importe y referencia.</p>`; return; }
          f._filas = filas.filter((r) => r.some((c) => c.trim())).map((r) => ({ fecha: (r[ix[0]] || "").trim(), concepto: (r[ix[1]] || "").trim(), importe: (r[ix[2]] || "").trim(), referencia: ix[3] >= 0 ? (r[ix[3]] || "").trim() : "" }));
          f._nombre = a.name;
          $("#ib-prev").innerHTML = `<p class="muted">${f._filas.length} movimiento(s) leídos de ${esc(a.name)}:</p><div class="table-wrap"><table><thead><tr><th>Fecha</th><th>Concepto</th><th class="num">Importe</th></tr></thead><tbody>
            ${f._filas.slice(0, 8).map((r) => `<tr><td>${esc(r.fecha)}</td><td>${esc(r.concepto)}</td><td class="num">${esc(r.importe)}</td></tr>`).join("")}</tbody></table></div>`;
        };
      },
      enviar: async (f) => {
        if (!f._filas || !f._filas.length) { toast("Elige un archivo CSV válido.", "err"); return false; }
        const r = await api("/importaciones/banco", { cuenta: f.cuenta.value, archivo: f._nombre, filas: f._filas });
        return `Extracto ${r.cod} importado: ${r.creados} movimiento(s) nuevos${r.duplicados ? `, ${r.duplicados} duplicado(s) omitidos` : ""}.`;
      } });
  }
  function parseCSV(t) {
    const filas = []; let fila = [], campo = "", q = false;
    for (let i = 0; i < t.length; i++) {
      const ch = t[i];
      if (q) { if (ch === '"' && t[i + 1] === '"') { campo += '"'; i++; } else if (ch === '"') q = false; else campo += ch; }
      else if (ch === '"') q = true; else if (ch === "," || ch === ";") { fila.push(campo); campo = ""; }
      else if (ch === "\n") { fila.push(campo.replace(/\r$/, "")); filas.push(fila); fila = []; campo = ""; } else campo += ch;
    }
    if (campo || fila.length) { fila.push(campo); filas.push(fila); }
    return filas;
  }
  function descargar(nombre, contenido, tipo) {
    const a = document.createElement("a"); a.href = URL.createObjectURL(new Blob(["﻿" + contenido], { type: tipo + ";charset=utf-8" })); a.download = nombre; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  }

  // RF-071 a RF-074 · Facturas de proveedor con conciliación de tres vías
  V.m4facturas = () => {
    const f = DB.facturas.find((x) => x.cod === state.sel.factura);
    const cuenta = (e) => DB.facturas.filter((x) => x.estadoCod === e).length;
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Facturas de proveedor"]), titulo: `Facturas de proveedor<span class="rf-chip">RF-071, RF-072, RF-073, RF-074</span>`,
      sub: "Registra la factura, concíliala contra la orden (precio) y la recepción (cantidad) y resuelve las observadas.",
      acciones: `<button class="btn btn-primary" id="fac-nueva" ${DB.ocFacturables.length ? "" : "disabled title='No hay órdenes con mercadería recibida por facturar'"}>${ic("plus")} Registrar factura</button>`,
      tabs: tabsDe("m4", "#/m4/facturas"), cuerpo: `
      <section class="grid g4" style="margin-bottom:1.25rem">
        <div class="kpi"><span class="kico">${ic("clipboard")}</span><div><div class="v">${cuenta("REGISTRADA")}</div><div class="l">Por conciliar</div></div></div>
        <div class="kpi"><span class="kico">${ic("alert")}</span><div><div class="v">${cuenta("OBSERVADA")}</div><div class="l">Observadas</div></div></div>
        <div class="kpi"><span class="kico">${ic("check")}</span><div><div class="v">${cuenta("VALIDADA")}</div><div class="l">Validadas</div></div></div>
        <div class="kpi"><span class="kico">${ic("truck")}</span><div><div class="v">${DB.ocFacturables.length}</div><div class="l">Órdenes por facturar</div></div></div></section>
      <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>Factura</th><th>Proveedor</th><th>Orden</th><th>Emisión</th><th>Vence</th><th class="num">Total</th><th>Estado</th><th><span class="sr-only">Acciones</span></th></tr></thead><tbody>
        ${DB.facturas.map((x) => `<tr ${f && f.cod === x.cod ? 'style="background:var(--primary-50)"' : ""}><td data-label="Factura"><button class="link-btn" data-sel-fac="${esc(x.cod)}">${esc(x.numero)}</button></td><td data-label="Proveedor">${esc(x.proveedor)}</td><td data-label="Orden">${esc(x.orden)}</td>
          <td data-label="Emisión">${esc(x.emision)}</td><td data-label="Vence">${esc(x.vence)}</td><td data-label="Total" class="num">${money(x.total)}</td>
          <td data-label="Estado">${badge(x.estado)}</td><td data-label=""><div class="row-actions">
            ${x.estadoCod === "REGISTRADA" ? `<button class="btn btn-outline btn-sm" data-conciliar="${esc(x.cod)}">Conciliar</button>` : ""}
            ${x.estadoCod === "OBSERVADA" ? `<button class="btn btn-outline btn-sm" data-resolver="${esc(x.cod)}">Resolver</button>` : ""}</div></td></tr>`).join("") || vacio("Aún no hay facturas registradas.", 8)}
      </tbody></table></div></section>
      ${f ? `<section class="card"><div class="card-head"><h2>Factura ${esc(f.numero)} · ${esc(f.proveedor)}</h2>${badge(f.estado)}</div>
        ${f.diferencias ? `<p class="alert alert-warn top">${ic("alert")}<span><strong>Diferencias encontradas en la conciliación:</strong><br>${esc(f.diferencias).replace(/\n/g, "<br>")}</span></p>` : ""}
        ${f.motivoRechazo ? `<p class="alert alert-err top">${ic("x")}Rechazada: ${esc(f.motivoRechazo)}</p>` : ""}
        <dl class="details"><div><dt>Orden</dt><dd>${esc(f.orden)}</dd></div><div><dt>Emisión</dt><dd>${esc(f.emision)}</dd></div><div><dt>Vencimiento</dt><dd>${esc(f.vence)}</dd></div></dl>
        ${f.lineas.length ? `<div class="table-wrap" style="margin-top:1rem"><table class="responsive"><thead><tr><th>Línea OC</th><th>Producto</th><th class="num">Cant. facturada</th><th class="num">Recibido conforme</th><th class="num">Precio factura</th><th class="num">Precio orden</th><th class="num">Importe</th></tr></thead><tbody>
          ${f.lineas.map((l) => `<tr><td data-label="Línea OC">${l.lineaOC}</td><td data-label="Producto">${esc(prod(l.prod).nombre)}</td><td data-label="Cant." class="num">${l.cant}</td><td data-label="Recibido" class="num">${l.recibido}</td>
            <td data-label="Precio factura" class="num" ${l.precio !== l.precioOC ? 'style="color:var(--err-tx);font-weight:600"' : ""}>${money(l.precio)}</td><td data-label="Precio orden" class="num">${money(l.precioOC)}</td><td data-label="Importe" class="num">${money(l.cant * l.precio)}</td></tr>`).join("")}
          </tbody></table></div>` : ""}
        <div class="totals">Subtotal: <strong>${money(f.subtotal)}</strong><br>IGV (18 %): <strong>${money(f.igv)}</strong><br><span class="big">Total: ${money(f.total)}</span></div></section>` : ""}` });
  };
  function formFactura() {
    const ocs = DB.ocFacturables;
    const filas = (o) => o.lineas.filter((l) => l.recibido - l.facturado > 0).map((l) => `<tr><td data-label="Producto">${esc(prod(l.prod).nombre)}<div class="muted" style="font-size:.74rem">Línea ${l.linea} · por facturar ${l.recibido - l.facturado}</div></td>
      <td data-label="Cantidad"><input type="number" name="cant${l.linea}" min="0" max="${l.recibido - l.facturado}" value="${l.recibido - l.facturado}" style="width:84px;min-height:34px" aria-label="Cantidad"></td>
      <td data-label="Precio"><input type="number" name="precio${l.linea}" min="0" step="0.01" value="${l.precio.toFixed(2)}" style="width:104px;min-height:34px" aria-label="Precio unitario"></td></tr>`).join("");
    abrirDrawer({ titulo: "Registrar factura de proveedor", sub: "Solo se puede facturar lo recibido conforme.", boton: "Registrar factura", cuerpo: `
      <div class="form-grid">
        <div class="field span2"><label for="fa-oc">Orden de compra<span class="req">*</span></label><select id="fa-oc" name="orden">${opciones(ocs.map((o) => [o.cod, `${o.cod} · ${o.proveedor}`]), ocs[0].cod)}</select></div>
        <div class="field"><label for="fa-num">Número de factura<span class="req">*</span></label><input id="fa-num" name="numero" placeholder="F001-00012345"></div>
        <div class="field"><label for="fa-emi">Fecha de emisión<span class="req">*</span></label><input id="fa-emi" name="emision" type="date" value="${hoyISO()}"></div>
        <div class="field"><label for="fa-ven">Vencimiento<span class="req">*</span></label><input id="fa-ven" name="vencimiento" type="date" value="${masDias(30)}"></div>
      </div>
      <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>Cantidad</th><th>Precio unit.</th></tr></thead><tbody id="fa-lineas">${filas(ocs[0])}</tbody></table></div>
      <div class="totals" id="fa-tot"></div>`,
      alAbrir: (form) => {
        const total = () => { const o = ocs.find((x) => x.cod === form.orden.value); let s = 0;
          o.lineas.forEach((l) => { if (form["cant" + l.linea]) s += (+form["cant" + l.linea].value || 0) * (+form["precio" + l.linea].value || 0); });
          $("#fa-tot").innerHTML = `Subtotal: <strong>${money(s)}</strong><br>IGV (18 %): <strong>${money(s * 0.18)}</strong><br><span class="big">Total: ${money(s * 1.18)}</span>`; };
        form.orden.onchange = () => { $("#fa-lineas").innerHTML = filas(ocs.find((x) => x.cod === form.orden.value)); total(); };
        form.oninput = total; total();
      },
      enviar: async (form) => {
        if (!validar(form, [["numero", (v) => /^[A-Za-z0-9]{4}-\d{1,8}$/.test(v), "Usa el formato F001-00012345."], ["vencimiento", (v) => v >= form.emision.value, "Debe ser igual o posterior a la emisión."]])) return false;
        const o = ocs.find((x) => x.cod === form.orden.value);
        const lineas = o.lineas.filter((l) => form["cant" + l.linea]).map((l) => ({ linea: l.linea, cant: +form["cant" + l.linea].value, precio: +form["precio" + l.linea].value }));
        const r = await api("/facturas", { orden: o.cod, numero: form.numero.value.trim(), emision: form.emision.value, vencimiento: form.vencimiento.value, lineas });
        state.sel.factura = r.cod; return `Factura ${form.numero.value.trim().toUpperCase()} registrada. Concíliala para generar la cuenta por pagar.`;
      } });
  }

  // RF-075 a RF-077 · Cuentas por pagar y pagos a proveedores
  V.m4cxp = () => {
    const hoy = hoyISO(), pend = DB.cxp.filter((c) => c.estadoCod !== "PAGADA");
    const vencidas = pend.filter((c) => c.venceISO && String(c.venceISO).slice(0, 10) < hoy);
    const pagos = DB.cxp.flatMap((c) => c.pagos.map((p) => ({ ...p, cxp: c.cod, proveedor: c.proveedor, numero: c.numero })));
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Cuentas por pagar"]), titulo: `Cuentas por pagar<span class="rf-chip">RF-075, RF-076, RF-077</span>`,
      sub: "Se generan al validar una factura. Registra pagos totales o parciales; el saldo lo recalcula la base de datos.",
      tabs: tabsDe("m4", "#/m4/cxp"), cuerpo: `
      <section class="grid g3" style="margin-bottom:1.25rem">
        <div class="kpi"><span class="kico">${ic("card")}</span><div><div class="v">${money(pend.reduce((s, c) => s + c.saldo, 0))}</div><div class="l">Saldo por pagar</div></div></div>
        <div class="kpi"><span class="kico">${ic("alert")}</span><div><div class="v">${vencidas.length}</div><div class="l">Cuentas vencidas</div></div></div>
        <div class="kpi"><span class="kico">${ic("check")}</span><div><div class="v">${money(pagos.reduce((s, p) => s + p.importe, 0))}</div><div class="l">Pagado a proveedores</div></div></div></section>
      <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>Cuenta</th><th>Proveedor</th><th>Factura</th><th>Vence</th><th class="num">Importe</th><th class="num">Saldo</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${DB.cxp.map((c) => { const venc = c.estadoCod !== "PAGADA" && String(c.venceISO).slice(0, 10) < hoy;
          return `<tr><td data-label="Cuenta"><span class="code">${esc(c.cod)}</span></td><td data-label="Proveedor"><strong>${esc(c.proveedor)}</strong></td><td data-label="Factura">${esc(c.numero)}</td>
          <td data-label="Vence">${esc(c.vence)}${venc ? ` <span class="badge b-err">Vencida</span>` : ""}</td><td data-label="Importe" class="num">${money(c.importe)}</td><td data-label="Saldo" class="num"><strong>${money(c.saldo)}</strong></td>
          <td data-label="Estado">${badge(c.estado)}</td><td data-label="">${c.estadoCod !== "PAGADA" ? `<button class="btn btn-outline btn-sm" data-pagar="${esc(c.cod)}">Registrar pago</button>` : ""}</td></tr>`; }).join("") || vacio("No hay cuentas por pagar. Se crean al validar una factura de proveedor.", 8)}
      </tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Pagos a proveedores</h2></div><div class="table-wrap"><table class="responsive"><thead><tr><th>Operación</th><th>Fecha</th><th>Proveedor</th><th>Factura</th><th>Método</th><th>Referencia</th><th class="num">Importe</th></tr></thead><tbody>
        ${pagos.sort((a, b) => b.op.localeCompare(a.op)).map((p) => `<tr><td data-label="Operación"><span class="code">${esc(p.op)}</span></td><td data-label="Fecha">${esc(p.fecha)}</td><td data-label="Proveedor">${esc(p.proveedor)}</td><td data-label="Factura">${esc(p.numero)}</td><td data-label="Método">${esc(p.metodo)}</td><td data-label="Referencia">${esc(p.ref)}</td><td data-label="Importe" class="num">${money(p.importe)}</td></tr>`).join("") || vacio("Sin pagos registrados.", 7)}
      </tbody></table></div></section>` });
  };
  const METODOS = [["TRANSFERENCIA", "Transferencia"], ["TARJETA", "Tarjeta"], ["EFECTIVO", "Efectivo"], ["CHEQUE", "Cheque"], ["BILLETERA", "Yape / Plin"]];
  function formPagoProveedor(cod) {
    const c = DB.cxp.find((x) => x.cod === cod);
    abrirDrawer({ titulo: `Pagar ${esc(c.numero)}`, sub: `${esc(c.proveedor)} · saldo ${money(c.saldo)}`, boton: "Registrar pago", cuerpo: `
      <div class="form-grid">
        <div class="field"><label for="pp-imp">Importe<span class="req">*</span></label><input id="pp-imp" name="importe" type="number" step="0.01" min="0.01" max="${c.saldo}" value="${c.saldo.toFixed(2)}"><span class="hint">Puedes registrar un pago parcial.</span></div>
        <div class="field"><label for="pp-met">Método<span class="req">*</span></label><select id="pp-met" name="metodo">${opciones(METODOS, "TRANSFERENCIA")}</select></div>
        <div class="field span2"><label for="pp-cta">Cuenta de origen<span class="req">*</span></label><select id="pp-cta" name="cuenta">${opciones(DB.cuentasBancarias.map((x) => [x.cod, x.nombre]))}</select></div>
        <div class="field span2"><label for="pp-ref">Referencia de la operación<span class="req">*</span></label><input id="pp-ref" name="ref" placeholder="N.º de transferencia o voucher"></div>
      </div>`,
      enviar: async (form) => {
        if (!validar(form, [["importe", (v) => +v > 0 && +v <= c.saldo + 0.001, `Entre S/ 0.01 y ${money(c.saldo)}.`], ["ref", (v) => v.length >= 4, "Indica la referencia."]])) return false;
        const r = await api(`/cxp/${encodeURIComponent(cod)}/pagar`, { importe: +form.importe.value, metodo: form.metodo.value, cuenta: form.cuenta.value, ref: form.ref.value.trim() });
        return `Pago ${r.cod} registrado. La cuenta quedó ${r.estado.toLowerCase()}.`;
      } });
  }

  // RF-065, RF-078, RF-089 · Ingresos y egresos
  V.m4movimientos = () => {
    const f = state.sel.movFiltro || "todos";
    const rows = DB.operaciones.filter((o) => f === "todos" || o.sentido === f);
    const ing = DB.operaciones.filter((o) => o.sentido === "INGRESO").reduce((s, o) => s + o.importe, 0), egr = DB.operaciones.filter((o) => o.sentido === "EGRESO").reduce((s, o) => s + o.importe, 0);
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Ingresos y egresos"]), titulo: `Ingresos y egresos<span class="rf-chip">RF-065, RF-078, RF-089</span>`,
      sub: "Todas las operaciones financieras: cobros de pedidos, pagos a proveedores y otros movimientos.",
      acciones: `<button class="btn btn-primary" id="mov-nuevo">${ic("plus")} Registrar movimiento</button>`, tabs: tabsDe("m4", "#/m4/movimientos"), cuerpo: `
      <section class="grid g3" style="margin-bottom:1.25rem">
        <div class="kpi"><span class="kico">${ic("check")}</span><div><div class="v">${money(ing)}</div><div class="l">Ingresos</div></div></div>
        <div class="kpi"><span class="kico">${ic("card")}</span><div><div class="v">${money(egr)}</div><div class="l">Egresos</div></div></div>
        <div class="kpi"><span class="kico">${ic("clipboard")}</span><div><div class="v">${money(ing - egr)}</div><div class="l">Resultado neto</div></div></div></section>
      <section class="card flush"><div class="toolbar"><div class="seg" role="group" aria-label="Filtrar por sentido">${[["todos", "Todos"], ["INGRESO", "Ingresos"], ["EGRESO", "Egresos"]].map(([v, t]) => `<button type="button" data-movf="${v}" aria-pressed="${f === v}">${t}</button>`).join("")}</div><span class="count">${rows.length} operación(es)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Operación</th><th>Fecha</th><th>Tipo</th><th>Detalle</th><th>Método</th><th>Cuenta</th><th class="num">Importe</th></tr></thead><tbody>
        ${rows.map((o) => `<tr><td data-label="Operación"><span class="code">${esc(o.cod)}</span></td><td data-label="Fecha">${esc(o.fecha)}</td><td data-label="Tipo">${esc(o.tipo)}</td><td data-label="Detalle">${esc(o.detalle || o.ref || "")}</td><td data-label="Método">${esc(o.metodo)}</td><td data-label="Cuenta">${esc(o.cuenta)}</td>
          <td data-label="Importe" class="num" style="color:${o.sentido === "INGRESO" ? "var(--ok-tx)" : "var(--err-tx)"};font-weight:600">${o.sentido === "INGRESO" ? "+" : "−"} ${money(o.importe)}</td></tr>`).join("") || vacio("Sin operaciones.", 7)}
        </tbody></table></div></section>` });
  };
  function formMovimiento() {
    abrirDrawer({ titulo: "Registrar otro ingreso o egreso", sub: "Para gastos y cobros que no vienen de un pedido ni de una factura de proveedor.", boton: "Registrar", cuerpo: `
      <div class="form-grid">
        <div class="field"><label for="mv-sen">Tipo<span class="req">*</span></label><select id="mv-sen" name="sentido"><option value="EGRESO">Egreso</option><option value="INGRESO">Ingreso</option></select></div>
        <div class="field"><label for="mv-cat">Categoría<span class="req">*</span></label><select id="mv-cat" name="categoria">${opciones([["Servicios", "Servicios"], ["Planilla", "Planilla"], ["Impuestos", "Impuestos"], ["Gastos bancarios", "Gastos bancarios"], ["Alquiler", "Alquiler"], ["Otros ingresos", "Otros ingresos"], ["Otros", "Otros"]])}</select></div>
        <div class="field span2"><label for="mv-con">Concepto<span class="req">*</span></label><input id="mv-con" name="concepto" maxlength="120" placeholder="Ej.: Pago de internet de noviembre"></div>
        <div class="field"><label for="mv-imp">Importe<span class="req">*</span></label><input id="mv-imp" name="importe" type="number" step="0.01" min="0.01"></div>
        <div class="field"><label for="mv-fec">Fecha<span class="req">*</span></label><input id="mv-fec" name="fecha" type="date" value="${hoyISO()}"></div>
        <div class="field"><label for="mv-met">Método</label><select id="mv-met" name="metodo">${opciones(METODOS, "TRANSFERENCIA")}</select></div>
        <div class="field"><label for="mv-cta">Cuenta</label><select id="mv-cta" name="cuenta"><option value="">— Ninguna —</option>${opciones(DB.cuentasBancarias.map((x) => [x.cod, x.nombre]))}</select></div>
        <div class="field span2"><label for="mv-ref">Referencia</label><input id="mv-ref" name="ref"></div>
        <div class="field span2"><label for="mv-obs">Observación</label><textarea id="mv-obs" name="observacion" rows="2"></textarea></div>
      </div>`,
      enviar: async (form) => {
        if (!validar(form, [["concepto", (v) => v.length >= 3, "Escribe el concepto."], ["importe", (v) => +v > 0, "El importe debe ser mayor que cero."]])) return false;
        const r = await api("/movimientos", { sentido: form.sentido.value, categoria: form.categoria.value, concepto: form.concepto.value.trim(), importe: +form.importe.value,
          fecha: form.fecha.value, metodo: form.metodo.value, cuenta: form.cuenta.value || null, ref: form.ref.value.trim() || null, observacion: form.observacion.value.trim() || null });
        return `Movimiento ${r.cod} registrado.`;
      } });
  }

  /* ---------- M5 Clientes y CRM ---------- */
  const clienteSel = () => DB.clientes.find((x) => x.cod === state.sel.cliente) || DB.clientes[0];
  V.m5perfil = () => {
    const c = clienteSel();
    const canal = (k, txt) => `<label class="check"><input type="checkbox" data-consent="${k}" ${c.consent[k] ? "checked" : ""}> ${txt}</label>`;
    const peds = DB.pedidos.filter((p) => p.cod_cliente === c.cod);
    return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], ["Clientes", "#/m5/clientes"], [c.nombre]), titulo: "Perfil del cliente",
      sub: "Datos de contacto, consentimientos por canal e historial.", acciones: `<a class="btn btn-primary" href="#/m5/ticket">${ic("plus")} Nuevo ticket</a>`, tabs: tabsDe("m5", "#/m5/perfil"), cuerpo: `
      <section class="card"><div class="field" style="margin:0"><label for="pf-sel">Cliente</label><select id="pf-sel">${opciones(DB.clientes.map((x) => [x.cod, x.nombre]), c.cod)}</select></div></section>
      ${c.estado === "Bloqueado" ? `<p class="alert alert-err" style="margin-top:0">${ic("ban")}Cliente bloqueado: ${esc(c.motivoBloqueo || "")}. No se pueden confirmar sus pedidos.</p>` : ""}
      <div class="grid g2">
        <section class="card"><div class="card-head"><h2>${esc(c.nombre)}</h2>${badge(c.estado)}</div>
          <dl class="details"><div><dt>Código</dt><dd>${esc(c.cod)}</dd></div><div><dt>Tipo</dt><dd>${esc(c.tipo)}</dd></div><div><dt>Documento</dt><dd id="pf-doc">${esc(c.doc)}</dd></div>
          <div><dt>Correo</dt><dd id="pf-mail">${esc(c.correo)}</dd></div><div><dt>Teléfono</dt><dd id="pf-tel">${esc(c.tel)}</dd></div><div><dt>Pedidos</dt><dd>${peds.length}</dd></div></dl>
          <button class="btn btn-outline" id="ver-datos" style="margin-top:.9rem">${ic("lock")} Mostrar datos completos</button>
          <p class="muted" style="font-size:.8rem">Mostrar datos completos queda registrado en la auditoría con usuario, fecha y motivo.</p></section>
        <section class="card"><div class="card-head"><h2>Consentimientos para campañas</h2></div>
          ${canal("correo", "Correo electrónico")}${canal("whatsapp", "WhatsApp")}${canal("sms", "Mensajes de texto (SMS)")}
          <p class="muted" style="font-size:.8rem;margin-top:.6rem">Antes de cada envío se excluye a quien no tenga consentimiento vigente en ese canal (RNF-055). Cada cambio guarda fecha, canal y origen.</p></section>
      </div>
      <div class="grid g2e stack">
        <section class="card"><div class="card-head"><h2>Pedidos</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Pedido</th><th>Fecha</th><th>Estado</th><th class="num">Total</th></tr></thead><tbody>
          ${peds.map((p) => `<tr><td data-label="Pedido">${esc(p.cod)}</td><td data-label="Fecha">${esc(p.fecha)}</td><td data-label="Estado">${badge(p.estado)}</td><td data-label="Total" class="num">${money(p.total)}</td></tr>`).join("") || vacio("Sin pedidos.", 4)}
          </tbody></table></div></section>
        <section class="card"><div class="card-head"><h2>Tickets</h2></div>
          <div class="table-wrap"><table class="responsive"><thead><tr><th>Ticket</th><th>Asunto</th><th>Prioridad</th><th>Estado</th></tr></thead><tbody>
          ${DB.tickets.filter((t) => t.cod_cliente === c.cod).map((t) => `<tr><td data-label="Ticket"><a href="#/m5/atencion" data-tck="${esc(t.cod)}">${esc(t.cod)}</a></td><td data-label="Asunto">${esc(t.asunto)}</td><td data-label="Prioridad">${badge(t.prioridad)}</td><td data-label="Estado">${badge(t.estado)}</td></tr>`).join("") || vacio("Sin tickets.", 4)}
          </tbody></table></div></section>
      </div>` });
  };

  V.m5ticket = () => {
    const c = clienteSel();
    return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], [c.nombre, "#/m5/perfil"], ["Nuevo ticket"]), titulo: "Registrar ticket",
      sub: "Registra un ticket de atención para el cliente.", tabs: tabsDe("m5", "#/m5/ticket"), cuerpo: `
      <section class="card"><div class="card-head"><h2>Nuevo ticket</h2></div>
        <form id="f-ticket" novalidate>
          <div class="form-row"><div class="field"><label for="t-cli">Cliente</label><select id="t-cli" name="cliente">${opciones(DB.clientes.map((x) => [x.cod, x.nombre]), c.cod)}</select></div>
          <div class="field"><label for="t-ped">Pedido relacionado</label><select id="t-ped" name="pedido"><option value="">Ninguno</option>${opciones(DB.pedidos.filter((p) => p.cod_cliente === c.cod).map((p) => [p.cod, p.cod]))}</select></div>
          <div class="field"><label for="t-can">Canal de origen</label><select id="t-can" name="canal">${opciones((DB.canales || ["Correo"]).map((c) => [c, c]), "Correo")}</select></div>
          <div class="field"><label for="t-pri">Prioridad</label><select id="t-pri" name="prioridad"><option value="BAJA">Baja</option><option value="MEDIA" selected>Media</option><option value="ALTA">Alta</option></select></div></div>
          <div class="field"><label for="t-asu">Asunto</label><input id="t-asu" name="asunto" maxlength="120" placeholder="Resumen del problema"></div>
          <div class="field"><label for="t-des">Descripción</label><textarea id="t-des" name="descripcion" rows="4"></textarea><span class="hint">No registres datos sensibles que no sean necesarios para atender el caso.</span></div>
          <div class="head-actions" style="justify-content:flex-end"><a class="btn btn-outline" href="#/m5/perfil">Cancelar</a><button class="btn btn-primary">Registrar</button></div>
        </form></section>` });
  };

  // RF-100 a RF-105 · Atención de tickets
  V.m5atencion = () => {
    const t = DB.tickets.find((x) => x.cod === state.sel.ticket) || DB.tickets.find((x) => !["CERRADO", "RESUELTO"].includes(x.estadoCod)) || DB.tickets[0];
    if (!t) return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], ["Atención"]), titulo: "Atención de tickets", sub: "", tabs: tabsDe("m5", "#/m5/atencion"), cuerpo: `<section class="card"><p class="empty">${ic("inbox")}No hay tickets.</p></section>` });
    const p = DB.pedidos.find((x) => x.cod === t.pedido), cerrado = ["CERRADO", "RESUELTO"].includes(t.estadoCod);
    return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], ["Atención del ticket"]), titulo: `Ticket ${esc(t.cod)}<span class="rf-chip">RF-100–104</span>`,
      sub: "Asigna el ticket, registra el seguimiento, resuélvelo, ciérralo o reábrelo.", tabs: tabsDe("m5", "#/m5/atencion"), cuerpo: `
      <section class="card"><div class="form-row" style="align-items:end">
        <div class="field" style="margin:0"><label for="tk-sel">Ticket</label><select id="tk-sel">${opciones(DB.tickets.map((x) => [x.cod, `${x.cod} · ${x.cliente} · ${x.estado}`]), t.cod)}</select></div>
        <div class="field" style="margin:0"><label for="tk-asig">Responsable</label><select id="tk-asig"><option value="">Sin asignar</option>${opciones((DB.asignables || []).map((x) => [x.id, x.nombre]), t.asignadoA || "")}</select></div>
      </div></section>
      <div class="grid g2">
        <section class="card"><div class="card-head"><h2>${esc(t.asunto)}</h2>${badge(t.estado)}</div>
          <dl class="details"><div><dt>Cliente</dt><dd>${esc(t.cliente)}</dd></div><div><dt>Pedido</dt><dd>${esc(t.pedido)}</dd></div><div><dt>Prioridad</dt><dd>${badge(t.prioridad)}</dd></div>
          <div><dt>Canal</dt><dd>${esc(t.canal || "—")}</dd></div><div><dt>Creado</dt><dd>${esc(t.fecha)}</dd></div><div><dt>Responsable</dt><dd>${esc(t.asignado || "Sin asignar")}</dd></div></dl>
          <p class="muted" style="margin:.9rem 0 0">${esc(t.descripcion)}</p>
          ${p ? `<div class="ai-box"><strong>Asistente:</strong> el pedido ${esc(p.cod)} está «${esc(p.estado)}» y su pago figura como «${esc(p.pago)}»${p.entrega ? `; se entregó el ${esc(p.entrega)}` : ""}. Fuente: M1 Pedidos y M4 Cobros, datos en tiempo real. Revisa antes de responder (RNF-068).</div>` : ""}
          <h2 style="margin:1.25rem 0 .6rem">Historial</h2>
          <div class="timeline">${t.seguimientos.map((s) => `<div class="tl-item"><div class="tl-meta">${esc(s.fecha)} · ${esc(s.usuario || "")} ${badge(s.estado)}</div><div>${esc(s.comentario)}</div></div>`).join("") || `<p class="muted">Sin seguimientos todavía.</p>`}</div></section>
        <section class="card"><div class="card-head"><h2>${cerrado ? "Reabrir ticket" : "Registrar seguimiento"}</h2></div>
          <form id="f-aten" novalidate data-ticket="${esc(t.cod)}">
            <div class="field"><label for="at-resp">${cerrado ? "Motivo de la reapertura" : "Respuesta o comentario"}</label><textarea id="at-resp" name="resp" rows="5"></textarea></div>
            <div class="field"><label for="at-est">Nuevo estado</label><select id="at-est" name="est">${cerrado ? `<option value="ABIERTO">Reabrir (Abierto)</option>${t.estadoCod === "RESUELTO" ? `<option value="CERRADO">Cerrar definitivamente</option>` : ""}`
              : opciones([["EN_ATENCION", "En atención"], ["EN_ESPERA", "En espera del cliente"], ["RESUELTO", "Resuelto (registra la solución)"], ["CERRADO", "Cerrado"]], "EN_ATENCION")}</select></div>
            <button class="btn btn-primary btn-block">Guardar</button></form></section>
      </div>` });
  };
  V.m5tickets = () => {
    const f = state.sel.tkf || {};
    const rows = DB.tickets.filter((t) => (!f.estado || t.estadoCod === f.estado) && (!f.prioridad || t.prioridad === f.prioridad) && (!f.asignado || (f.asignado === "-" ? !t.asignadoA : t.asignadoA === f.asignado)) && (!f.q || (t.cod + t.cliente + t.asunto).toLowerCase().includes(f.q.toLowerCase())));
    return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], ["Tickets"]), titulo: `Tickets<span class="rf-chip">RF-105</span>`, sub: "Consulta y filtra los tickets de atención.",
      acciones: `<a class="btn btn-primary" href="#/m5/ticket">${ic("plus")} Nuevo ticket</a>`, tabs: tabsDe("m5", "#/m5/tickets"), cuerpo: `
      <section class="card flush"><form class="toolbar" id="f-tkf">
        <div class="search">${ic("search")}<input name="q" placeholder="Buscar por código, cliente o asunto" value="${esc(f.q || "")}" aria-label="Buscar"></div>
        <select name="estado" aria-label="Estado"><option value="">Todos los estados</option>${opciones([["ABIERTO", "Abierto"], ["EN_ATENCION", "En atención"], ["EN_ESPERA", "En espera"], ["RESUELTO", "Resuelto"], ["CERRADO", "Cerrado"]], f.estado)}</select>
        <select name="prioridad" aria-label="Prioridad"><option value="">Todas las prioridades</option>${opciones([["Baja", "Baja"], ["Media", "Media"], ["Alta", "Alta"], ["Crítica", "Crítica"]], f.prioridad)}</select>
        <select name="asignado" aria-label="Responsable"><option value="">Cualquier responsable</option><option value="-" ${f.asignado === "-" ? "selected" : ""}>Sin asignar</option>${opciones((DB.asignables || []).map((x) => [x.id, x.nombre]), f.asignado)}</select>
        <span class="count">${rows.length} ticket(s)</span></form>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Ticket</th><th>Fecha</th><th>Cliente</th><th>Asunto</th><th>Prioridad</th><th>Responsable</th><th>Estado</th></tr></thead><tbody>
        ${rows.map((t) => `<tr><td data-label="Ticket"><a href="#/m5/atencion" data-tck="${esc(t.cod)}">${esc(t.cod)}</a></td><td data-label="Fecha">${esc(t.fecha)}</td><td data-label="Cliente">${esc(t.cliente)}</td><td data-label="Asunto">${esc(t.asunto)}</td><td data-label="Prioridad">${badge(t.prioridad)}</td><td data-label="Responsable">${esc(t.asignado || "—")}</td><td data-label="Estado">${badge(t.estado)}</td></tr>`).join("") || vacio("Ningún ticket coincide con los filtros.", 7)}
        </tbody></table></div></section>` });
  };

  // RF-106 a RF-111, RF-113 · Campañas comerciales
  V.m5campanias = () => {
    const k = (DB.campanias || []).find((x) => x.cod === state.sel.campania);
    return layout({ modulo: "m5", crumbs: crumbs(["Clientes y CRM", "#/m5/clientes"], ["Campañas"]), titulo: `Campañas comerciales<span class="rf-chip">RF-106–111, RF-113</span>`,
      sub: "Crea la campaña, elige la audiencia (solo clientes con consentimiento en el canal), prográmala y ejecútala.",
      acciones: `<button class="btn btn-primary" id="cam-nueva">${ic("plus")} Nueva campaña</button>`, tabs: tabsDe("m5", "#/m5/campanias"), cuerpo: `
      <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>Campaña</th><th>Nombre</th><th>Canal</th><th>Vigencia</th><th class="num">Audiencia</th><th class="num">Enviados</th><th class="num">Pedidos</th><th>Estado</th></tr></thead><tbody>
        ${(DB.campanias || []).map((x) => `<tr ${k && k.cod === x.cod ? 'style="background:var(--primary-50)"' : ""}><td data-label="Campaña"><button class="link-btn" data-sel-cam="${esc(x.cod)}">${esc(x.cod)}</button></td><td data-label="Nombre"><strong>${esc(x.nombre)}</strong></td><td data-label="Canal">${esc(x.canal)}</td><td data-label="Vigencia">${esc(x.inicio)} – ${esc(x.fin)}</td>
          <td data-label="Audiencia" class="num">${x.envios.length}</td><td data-label="Enviados" class="num">${x.envios.filter((e) => e.estado === "ENVIADO").length}</td><td data-label="Pedidos" class="num">${x.pedidos}</td><td data-label="Estado">${badge(x.estado)}</td></tr>`).join("") || vacio("Aún no hay campañas.", 8)}
      </tbody></table></div></section>
      ${k ? `<section class="card"><div class="card-head"><h2>${esc(k.nombre)}</h2><div class="head-actions">
          ${["BORRADOR", "PROGRAMADA"].includes(k.estadoCod) ? `<button class="btn btn-danger" id="cam-cancelar">Cancelar</button><button class="btn btn-outline" id="cam-editar">${ic("edit")} Editar</button><button class="btn btn-outline" id="cam-audiencia">Elegir audiencia</button>` : ""}
          ${k.estadoCod === "BORRADOR" ? `<button class="btn btn-primary" id="cam-programar">Programar</button>` : ""}
          ${k.estadoCod === "PROGRAMADA" ? `<button class="btn btn-primary" id="cam-ejecutar">Ejecutar envío</button>` : ""}</div></div>
        ${k.motivoCancelacion ? `<p class="alert alert-err top">${ic("x")}Cancelada: ${esc(k.motivoCancelacion)}</p>` : ""}
        <dl class="details"><div><dt>Objetivo</dt><dd>${esc(k.objetivo)}</dd></div><div><dt>Canal</dt><dd>${esc(k.canal)}</dd></div><div><dt>Estado</dt><dd>${badge(k.estado)}</dd></div>
          <div><dt>Promoción</dt><dd>${esc(k.promocion || "—")}</dd></div><div><dt>Cupón</dt><dd>${esc(k.cupon || "—")}</dd></div><div><dt>Productos</dt><dd>${esc(k.productos.map((x) => prod(x).nombre).join(", ") || "—")}</dd></div></dl>
        ${k.contenido ? `<div class="ai-box" style="background:var(--surface-2);border-color:var(--border)"><strong style="color:var(--text)">Mensaje:</strong> ${esc(k.contenido)}</div>` : ""}
        <section class="grid g3" style="margin:1.25rem 0">
          <div class="kpi"><span class="kico">${ic("users")}</span><div><div class="v">${k.envios.length}</div><div class="l">Clientes en la audiencia</div></div></div>
          <div class="kpi"><span class="kico">${ic("check")}</span><div><div class="v">${k.envios.filter((e) => e.estado === "ENVIADO").length}</div><div class="l">Mensajes enviados</div></div></div>
          <div class="kpi"><span class="kico">${ic("cart")}</span><div><div class="v">${k.pedidos} · ${money(k.ventas)}</div><div class="l">Pedidos atribuidos · ventas cobradas</div></div></div></section>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Cliente</th><th>Envío</th><th>Fecha</th></tr></thead><tbody>
          ${k.envios.map((e) => `<tr><td data-label="Cliente">${esc(e.nombre)}</td><td data-label="Envío">${badge(e.estado === "ENVIADO" ? "Enviado" : e.estado === "FALLIDO" ? "Fallido" : "Pendiente")}</td><td data-label="Fecha">${esc(e.fecha || "—")}</td></tr>`).join("") || vacio("Sin audiencia todavía.", 3)}</tbody></table></div>
        <p class="alert alert-info">${ic("info")}En el prototipo el envío es simulado: se registra cada mensaje como entregado, pero no se envía un correo ni un WhatsApp real.</p></section>` : ""}` });
  };
  function formCampania(k) {
    const cats = (DB.promociones || []);
    abrirDrawer({ titulo: k ? `Editar ${esc(k.cod)}` : "Nueva campaña", sub: "La campaña queda en borrador hasta que la programes.", boton: k ? "Guardar cambios" : "Crear campaña", cuerpo: `
      <div class="form-grid">
        <div class="field span2"><label for="cm-nom">Nombre<span class="req">*</span></label><input id="cm-nom" name="nombre" value="${esc(k ? k.nombre : "")}"></div>
        <div class="field span2"><label for="cm-obj">Objetivo<span class="req">*</span></label><textarea id="cm-obj" name="objetivo" rows="2">${esc(k ? k.objetivo : "")}</textarea></div>
        <div class="field"><label for="cm-can">Canal<span class="req">*</span></label><select id="cm-can" name="canal">${opciones((DB.refs.canales || []).map((x) => [x[0], x[1]]), k ? k.codCanal : "CAN-MAIL")}</select></div>
        <div class="field"><label for="cm-cup">Cupón asociado</label><select id="cm-cup" name="cupon"><option value="">— Ninguno —</option>${opciones(DB.cupones.map((x) => [x.codigo, x.codigo]), k ? k.cupon : "")}</select></div>
        <div class="field"><label for="cm-ini">Inicio<span class="req">*</span></label><input id="cm-ini" name="inicio" type="date" value="${k ? k.inicioISO : hoyISO()}"></div>
        <div class="field"><label for="cm-fin">Fin<span class="req">*</span></label><input id="cm-fin" name="fin" type="date" value="${k ? k.finISO : masDias(15)}"></div>
        <div class="field span2"><label for="cm-pro">Promoción asociada</label><select id="cm-pro" name="promocion"><option value="">— Ninguna —</option>${opciones(cats.map((x) => [x.cod, x.nombre]), k ? k.codPromocion : "")}</select></div>
        <div class="field span2"><label>Productos de la campaña</label><div class="checks">${DB.productos.map((p) => `<label class="check"><input type="checkbox" name="prod" value="${esc(p.cod)}" ${k && k.productos.includes(p.cod) ? "checked" : ""}> ${esc(p.nombre)}</label>`).join("")}</div></div>
        <div class="field span2"><label for="cm-con">Mensaje</label><textarea id="cm-con" name="contenido" rows="3" placeholder="Texto que recibirán los clientes">${esc(k ? k.contenido || "" : "")}</textarea></div>
      </div>`,
      enviar: async (f) => {
        if (!validar(f, [["nombre", (v) => v.length >= 3, "Escribe el nombre."], ["objetivo", (v) => v.length >= 5, "Describe el objetivo."], ["fin", (v) => v >= f.inicio.value, "Debe ser posterior al inicio."]])) return false;
        const body = { nombre: f.nombre.value.trim(), objetivo: f.objetivo.value.trim(), canal: f.canal.value, cupon: f.cupon.value || null, promocion: f.promocion.value || null,
          inicio: f.inicio.value, fin: f.fin.value, contenido: f.contenido.value.trim(), productos: $$("input[name=prod]:checked", f).map((x) => x.value) };
        const r = await api(k ? `/campanias/${encodeURIComponent(k.cod)}` : "/campanias", body);
        state.sel.campania = r.cod; return k ? "Campaña actualizada." : `Campaña ${r.cod} creada en borrador. Ahora elige la audiencia.`;
      } });
  }
  async function formAudiencia(k) {
    let lista;
    try { lista = await api(`/ia/audiencia?campania=${encodeURIComponent(k.cod)}`); } catch (e) { toast(e.message, "err"); return; }
    const actuales = new Set(k.envios.map((e) => e.cliente));
    abrirDrawer({ titulo: `Audiencia de ${esc(k.cod)}`, sub: "Ordenada por la IA según segmento y afinidad con los productos (RF-113). Revisa antes de confirmar.", boton: "Guardar audiencia", cuerpo: `
      <div class="table-wrap"><table><thead><tr><th></th><th>Cliente</th><th>Segmento</th><th class="num">Puntaje</th><th>Motivo</th></tr></thead><tbody>
      ${lista.map((c) => `<tr class="${c.puntaje ? "" : "inactive"}"><td><input type="checkbox" name="cli" value="${esc(c.cod)}" ${c.puntaje ? "" : "disabled"} ${actuales.has(c.cod) || (!actuales.size && c.puntaje >= 0.4) ? "checked" : ""} aria-label="Incluir ${esc(c.nombre)}" style="width:18px;min-height:18px"></td>
        <td><strong>${esc(c.nombre)}</strong></td><td>${esc(c.segmento)}</td><td class="num">${c.puntaje ? c.puntaje.toFixed(2) : "—"}</td><td class="muted" style="font-size:.8rem">${esc(c.motivo)}</td></tr>`).join("")}</tbody></table></div>
      <p class="muted" style="font-size:.8rem">Los clientes sin consentimiento en el canal o bloqueados no se pueden incluir (RNF-055).</p>`,
      enviar: async (f) => {
        const clientes = $$("input[name=cli]:checked", f).map((x) => x.value);
        if (!clientes.length) { toast("Elige al menos un cliente.", "err"); return false; }
        const r = await api(`/campanias/${encodeURIComponent(k.cod)}/audiencia`, { clientes });
        return `Audiencia guardada: ${r.incluidos} cliente(s)${r.excluidos.length ? `; ${r.excluidos.length} excluido(s) por consentimiento o bloqueo` : ""}.`;
      } });
  }

  /* ---------- Mantenimientos (vista genérica a partir de la definición que envía la API) ---------- */
  const rutaMaestro = (ent) => ent === "clientes" ? "#/m5/clientes" : ent === "usuarios" ? "#/admin/usuarios" : `#/${DB.maestrosDef[ent].modulo}/catalogo/${ent}`;
  function tabsDe(mod, activo) {
    const op = TABS[mod] || [];
    const cat = Object.entries(DB.maestrosDef || {}).filter(([, d]) => d.modulo === mod).map(([k, d]) => [rutaMaestro(k), d.titulo]).filter(([h]) => !op.some(([x]) => x === h));
    const a = ([href, txt]) => `<a href="${href}" ${href === activo ? 'aria-current="page"' : ""}>${esc(txt)}</a>`;
    if (op.length + cat.length < 2) return "";
    return `<nav class="tabs" aria-label="Secciones del módulo">${op.map(a).join("")}${cat.length ? `<span class="tabs-sep" aria-hidden="true"></span><span class="tabs-grp">Catálogos</span>${cat.map(a).join("")}` : ""}</nav>`;
  }
  const refEtq = (ref, v) => ((DB.refs[ref] || []).find((x) => x[0] === v) || [v, v])[1];
  const fFecha = (v) => v ? v.slice(0, 10).split("-").reverse().join("/") + (v.length > 10 ? " " + v.slice(11, 16) : "") : "";
  function fmtCampo(c, v) {
    if (v == null || v === "") return `<span class="muted">—</span>`;
    switch (c.t) {
      case "money": return money(v);
      case "bool": return v ? `<span class="badge b-info plain">Sí</span>` : `<span class="muted">No</span>`;
      case "date": case "datetime": return esc(fFecha(v));
      case "select": return esc((c.opts.find((o) => o[0] === v) || [v, v])[1]);
      case "ref": return esc(refEtq(c.ref, v));
      default: return esc(v);
    }
  }
  const estadoMaestro = (d, r) => {
    if (!d.estado) return "";
    const e = d.estado, act = r._estado === e.activo, extra = e.extra && e.extra[r._estado], txt = act ? e.etqActivo : extra || e.etqInactivo;
    return `<span class="badge ${act ? "b-ok" : r._estado === "BLOQUEADO" ? "b-err" : extra ? "b-warn" : "b-neutral"}">${esc(txt)}</span>`;
  };
  const MF = {};
  function filasMaestro(ent) {
    const d = DB.maestrosDef[ent], f = MF[ent] || (MF[ent] = { q: "", est: d.estado ? "activos" : "todos", sort: null, dir: 1 });
    const visibles = d.campos.filter((c) => c.list);
    let rows = (DB.maestros[ent] || []).slice();
    if (d.estado && f.est !== "todos") rows = rows.filter((r) => (r._estado === d.estado.activo) === (f.est === "activos"));
    if (f.q) { const q = f.q.toLowerCase(); rows = rows.filter((r) => [r.id, ...visibles.map((c) => c.t === "ref" ? refEtq(c.ref, r[c.k]) : r[c.k])].join(" ").toLowerCase().includes(q)); }
    if (f.sort) {
      const c = d.campos.find((x) => x.k === f.sort);
      const val = (r) => c && c.t === "ref" ? refEtq(c.ref, r[f.sort]) : r[f.sort] ?? "";
      rows.sort((a, b) => (typeof val(a) === "number" ? val(a) - val(b) : String(val(a)).localeCompare(String(val(b)), "es")) * f.dir);
    }
    return { d, f, rows, visibles };
  }
  V.maestro = (ent) => {
    const d = (DB.maestrosDef || {})[ent];
    if (!d) return layout({ modulo: "inicio", crumbs: crumbs(["Inicio"]), titulo: "No disponible", sub: "Tu rol no administra este catálogo.", cuerpo: "" });
    const f = filasMaestro(ent).f, mod = MODULOS.find((m) => m.id === d.modulo) || {};
    const verbos = d.estado ? (d.estado.verboInactivar === "Bloquear" ? ", bloquea y reactiva" : ", activa y desactiva") : "";
    return layout({ modulo: d.modulo, crumbs: crumbs([mod.nombre, mod.ruta], [d.titulo]),
      titulo: `${esc(d.titulo)}<span class="rf-chip">${esc(d.rf)}</span>`,
      sub: d.nota ? esc(d.nota) : `Registra, edita${verbos} ${esc(d.titulo.toLowerCase())}. Los cambios quedan en la auditoría.`,
      acciones: `<button class="btn btn-primary" id="mf-nuevo">${ic("plus")} ${d.sinEdicion ? "Registrar" : "Nuevo"} ${esc(d.singular)}</button>`,
      tabs: tabsDe(d.modulo, rutaMaestro(ent)), cuerpo: `
      <section class="card flush">
        <div class="toolbar">
          <div class="search">${ic("search")}<input id="mf-q" type="search" placeholder="Buscar en ${esc(d.titulo.toLowerCase())}…" value="${esc(f.q)}" aria-label="Buscar"></div>
          ${d.estado ? `<div class="seg" role="group" aria-label="Filtrar por estado">${[["activos", d.estado.etqActivo + "s"], ["inactivos", d.estado.etqInactivo + "s"], ["todos", "Todos"]].map(([v, t]) => `<button type="button" data-est="${v}" aria-pressed="${f.est === v}">${esc(t)}</button>`).join("")}</div>` : ""}
          <span class="count" id="mf-count"></span>
        </div>
        <div class="table-wrap"><table class="responsive"><thead id="mf-head"></thead><tbody id="mf-body"></tbody></table></div>
      </section>` });
  };
  function pintarMaestro(ent) {
    const { d, f, rows, visibles } = filasMaestro(ent);
    const pkVisible = visibles.some((c) => c.k === d.pk), e = d.estado;
    const th = (k, txt, num) => `<th class="sortable${num ? " num" : ""}" data-sort="${k}" ${f.sort === k ? `aria-sort="${f.dir > 0 ? "ascending" : "descending"}"` : ""}>${esc(txt)}<span class="arr" aria-hidden="true">${f.sort === k ? (f.dir > 0 ? "↑" : "↓") : "↕"}</span></th>`;
    $("#mf-head").innerHTML = `<tr>${pkVisible ? "" : th("id", "Código")}${visibles.map((c) => th(c.k, c.l, ["money", "number"].includes(c.t))).join("")}${e ? "<th>Estado</th>" : ""}<th><span class="sr-only">Acciones</span></th></tr>`;
    $("#mf-body").innerHTML = rows.map((r) => {
      const act = !e || r._estado === e.activo;
      const vt = act ? e && (e.verboInactivar || "Desactivar") : e && (e.verboActivar || "Activar");
      const acciones = [
        ent === "usuarios" ? `<button class="btn btn-ghost btn-sm" data-reset="${esc(r.id)}" title="Restablecer contraseña">${ic("key")}<span class="sr-only">Restablecer contraseña de ${esc(r.id)}</span></button>` : "",
        ent === "clientes" ? `<a class="btn btn-ghost btn-sm" href="#/m5/perfil" data-cli="${esc(r.id)}" title="Ver perfil">${ic("eye")}<span class="sr-only">Perfil de ${esc(r.id)}</span></a>` : "",
        d.sinEdicion ? "" : `<button class="btn btn-ghost btn-sm" data-edit="${esc(r.id)}" title="Editar">${ic("edit")}<span class="sr-only">Editar ${esc(r.id)}</span></button>`,
        e ? `<button class="btn btn-ghost btn-sm" data-toggle="${esc(r.id)}" title="${vt}">${ic(act ? (e.verboInactivar === "Bloquear" ? "ban" : "power") : "check")}<span class="sr-only">${vt} ${esc(r.id)}</span></button>` : ""
      ].join("");
      const celdas = visibles.map((c, i) => {
        const num = ["money", "number"].includes(c.t), v = fmtCampo(c, r[c.k]);
        return `<td data-label="${esc(c.l)}" class="${num ? "num" : ""}">${i === 0 && !num && c.t !== "bool" ? `<strong>${v}</strong>` : v}</td>`;
      }).join("");
      return `<tr class="${act ? "" : "inactive"}">${pkVisible ? "" : `<td data-label="Código"><span class="code">${esc(r.id)}</span></td>`}${celdas}
        ${e ? `<td data-label="Estado">${estadoMaestro(d, r)}${r._motivo ? `<div class="muted" style="font-size:.74rem;margin-top:.2rem">${esc(r._motivo)}</div>` : ""}</td>` : ""}
        <td data-label=""><div class="row-actions">${acciones}</div></td></tr>`;
    }).join("") || vacio(f.q ? "Sin resultados para esa búsqueda." : `Aún no hay ${d.titulo.toLowerCase()} en este filtro.`, visibles.length + 3);
    $("#mf-count").textContent = `${rows.length} de ${(DB.maestros[ent] || []).length} registro(s)`;
  }
  function campoForm(c, v, editando) {
    const id = "mf-" + c.k, bloqueado = (editando && c.soloCrear) || c.soloLectura, req = c.req && !bloqueado;
    const lab = `<label for="${id}">${esc(c.l)}${req ? '<span class="req" aria-hidden="true">*</span>' : ""}</label>`;
    const comunes = `id="${id}" name="${c.k}" ${bloqueado ? "disabled" : ""} ${req ? 'aria-required="true"' : ""}`;
    let ctrl;
    if (c.t === "bool") return `<div class="field span2"><label class="check"><input type="checkbox" ${comunes} ${v ? "checked" : ""}> ${esc(c.l)}</label></div>`;
    if (c.t === "textarea") ctrl = `<textarea ${comunes} rows="3">${esc(v ?? "")}</textarea>`;
    else if (c.t === "select" || c.t === "ref") {
      const opts = c.t === "select" ? c.opts : (DB.refs[c.ref] || []).slice();
      if (c.t === "ref" && v && !opts.some((o) => o[0] === v)) opts.unshift([v, v + " (inactivo)"]);
      ctrl = `<select ${comunes}><option value="">${req ? "Selecciona…" : "— Ninguno —"}</option>${opciones(opts, v ?? "")}</select>`;
    } else {
      const tipo = { email: "email", tel: "tel", number: "number", money: "number", date: "date", datetime: "datetime-local", password: "password" }[c.t] || "text";
      const extra = c.t === "money" ? 'step="0.01" inputmode="decimal"' : c.t === "number" ? 'step="1"' : "";
      ctrl = `<input type="${tipo}" ${comunes} ${extra} ${c.min != null ? `min="${c.min}"` : ""} ${c.max ? `maxlength="${c.max}"` : ""} value="${esc(v ?? "")}" ${c.t === "password" ? 'autocomplete="new-password"' : ""}>`;
    }
    return `<div class="field ${c.ancho === 2 || c.t === "textarea" ? "span2" : ""}">${lab}${ctrl}${c.help ? `<span class="hint">${esc(c.help)}</span>` : ""}</div>`;
  }
  function reglasMaestro(campos, form, body) {
    return campos.filter((c) => form.elements[c.k] && !form.elements[c.k].disabled && c.t !== "bool").map((c) => {
      const pp = c.patronPor ? c.patronPor[body[c.patronPor.campo]] : null;
      let msg = "Revisa este valor.";
      const test = (v) => {
        if (!v) { msg = "Este campo es obligatorio."; return !c.req; }
        if (c.mayus) v = v.toUpperCase();
        if (c.t === "email" && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v)) { msg = "Escribe un correo válido."; return false; }
        if (c.patron && !new RegExp(c.patron).test(v)) { msg = c.msg; return false; }
        if (pp && !new RegExp(pp[0]).test(v)) { msg = pp[1]; return false; }
        if (c.min != null && ["money", "number"].includes(c.t) && +v < c.min) { msg = `Debe ser mayor o igual a ${c.min}.`; return false; }
        if (c.despuesDe && body[c.despuesDe] && v <= body[c.despuesDe]) { msg = "Debe ser posterior a la fecha de inicio."; return false; }
        return true;
      };
      const ok = test(body[c.k] || "");
      return [c.k, () => ok, msg];
    });
  }
  function abrirFormMaestro(ent, fila) {
    const d = DB.maestrosDef[ent], editando = !!fila, dlg = $("#drawer");
    const campos = d.campos.filter((c) => !(c.soloLectura && !editando) && !(c.t === "password" && editando));
    const val = (c) => editando ? fila[c.k] : c.def ?? (c.t === "date" ? hoyISO() : c.t === "datetime" ? hoyISO() + "T00:00" : null);
    dlg.innerHTML = `<form id="mf-form" novalidate style="display:contents">
      <div class="drawer-head"><div><h2>${editando ? `Editar ${esc(d.singular)}` : `Nuevo ${esc(d.singular)}`}</h2><p>${editando ? `Código ${esc(fila.id)}` : "Los campos con * son obligatorios."}</p></div>
        <button type="button" class="btn btn-ghost" id="mf-cerrar" aria-label="Cerrar">${ic("close")}</button></div>
      <div class="drawer-body"><div id="mf-error"></div>
        ${d.sensible && editando ? `<p class="alert alert-info top">${ic("lock")}Estás viendo datos personales completos; el acceso quedó registrado en la auditoría.</p>` : ""}
        <div class="form-grid">${campos.map((c) => campoForm(c, val(c), editando)).join("")}</div></div>
      <div class="drawer-foot"><button type="button" class="btn btn-outline" id="mf-cancelar">Cancelar</button><button class="btn btn-primary" id="mf-guardar">${editando ? "Guardar cambios" : "Registrar"}</button></div>
    </form>`;
    dlg.showModal();
    const cerrar = () => dlg.close();
    $("#mf-cerrar").onclick = cerrar; $("#mf-cancelar").onclick = cerrar;
    const primero = $("input:not([disabled]),select:not([disabled]),textarea:not([disabled])", dlg); if (primero) primero.focus();
    $("#mf-form").onsubmit = async (e) => {
      e.preventDefault();
      const form = e.target, body = {};
      campos.forEach((c) => { const el = form.elements[c.k]; if (!el || el.disabled) return; body[c.k] = c.t === "bool" ? el.checked : el.value.trim(); });
      if (!validar(form, reglasMaestro(campos, form, body))) return;
      const btn = $("#mf-guardar"); btn.disabled = true; btn.textContent = "Guardando…";
      try {
        const r = await api(`/maestros/${ent}${editando ? "/" + encodeURIComponent(fila.id) : ""}`, body);
        dlg.close();
        await cargar();
        toast(`${d.singular[0].toUpperCase() + d.singular.slice(1)} ${r.id} ${editando ? "actualizado" : "registrado"}.`, "ok");
        router();
      } catch (err) {
        $("#mf-error").innerHTML = `<p class="alert alert-err top" role="alert">${ic("alert")}${esc(err.message)}</p>`;
        $(".drawer-body", dlg).scrollTop = 0; btn.disabled = false; btn.textContent = editando ? "Guardar cambios" : "Registrar";
      }
    };
  }
  function enlazarMaestro(ent) {
    const d = (DB.maestrosDef || {})[ent]; if (!d) return;
    pintarMaestro(ent);
    $("#mf-q").oninput = (e) => { MF[ent].q = e.target.value; pintarMaestro(ent); };
    $$("[data-est]").forEach((b) => b.onclick = () => { MF[ent].est = b.dataset.est; $$("[data-est]").forEach((x) => x.setAttribute("aria-pressed", x === b)); pintarMaestro(ent); });
    $("#mf-head").onclick = (e) => { const th = e.target.closest("[data-sort]"); if (!th) return; const f = MF[ent]; f.dir = f.sort === th.dataset.sort ? -f.dir : 1; f.sort = th.dataset.sort; pintarMaestro(ent); };
    $("#mf-nuevo").onclick = () => abrirFormMaestro(ent, null);
    $("#mf-body").onclick = async (e) => {
      const b = e.target.closest("button,a"); if (!b) return;
      if (b.dataset.cli) { state.sel.cliente = b.dataset.cli; return; }
      if (b.dataset.reset) {
        const u = DB.maestros.usuarios.find((x) => x.id === b.dataset.reset);
        const r = await confirmar({ titulo: "Restablecer contraseña", texto: `Se generará una contraseña temporal para ${u.nombres} ${u.apellidos}. La actual dejará de funcionar.`, boton: "Restablecer" });
        if (!r.ok) return;
        try {
          const x = await api(`/usuarios/${encodeURIComponent(u.id)}/restablecer`, {});
          abrirDrawer({ titulo: "Contraseña temporal", sub: `${esc(u.correo)}`, boton: "Listo", cuerpo: `<p class="alert alert-ok top">${ic("check")}Entrégala al usuario por un canal seguro. Se muestra una sola vez; el usuario debe cambiarla al ingresar.</p>
            <div class="code-block" style="font-size:1.3rem;text-align:center;letter-spacing:.08em">${esc(x.temporal)}</div>`, enviar: async () => null });
        } catch (err) { toast(err.message, "err"); }
        return;
      }
      const id = b.dataset.edit || b.dataset.toggle; if (!id) return;
      const fila = DB.maestros[ent].find((x) => String(x.id) === id);
      if (b.dataset.edit) {
        if (d.sensible) { try { abrirFormMaestro(ent, await api(`/maestros/${ent}/${encodeURIComponent(id)}/ficha`, {})); } catch (err) { toast(err.message, "err"); } }
        else abrirFormMaestro(ent, fila);
        return;
      }
      const es = d.estado, activar = fila._estado !== es.activo, verbo = activar ? es.verboActivar || "Activar" : es.verboInactivar || "Desactivar";
      const etq = fila[d.etiqueta] || id;
      const r = await confirmar({ titulo: `${verbo} ${d.singular}`,
        texto: activar ? `${etq} volverá a estar disponible en las operaciones.` : `${etq} dejará de estar disponible para nuevas operaciones. Se conserva todo su historial.`,
        boton: verbo, pedirMotivo: !activar && !!(es.motivo || es.pideMotivo) });
      if (r.ok) ejecutar(b, () => api(`/maestros/${ent}/${encodeURIComponent(id)}/estado`, { activar, motivo: r.motivo }),
        `${etq}: ${activar ? "activado" : verbo === "Bloquear" ? "bloqueado" : "desactivado"}.`);
    };
  }

  /* ---------- M4 · Reembolsos (RF-068 a RF-070) ---------- */
  V.m4reembolsos = () => {
    const cand = DB.candidatosReembolso || [], lista = DB.reembolsos || [];
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Reembolsos"]), titulo: `Reembolsos<span class="rf-chip">RF-068, RF-069, RF-070</span>`,
      sub: "Genera el reembolso de pedidos cancelados ya pagados o de devoluciones recibidas, y registra su ejecución.", tabs: tabsDe("m4", "#/m4/reembolsos"), cuerpo: `
      ${cand.length ? `<section class="card"><div class="card-head"><h2>Por generar</h2><span class="badge b-warn">${cand.length} pendiente(s)</span></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Pedido</th><th>Cliente</th><th>Origen</th><th class="num">Importe</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${cand.map((c, i) => `<tr><td data-label="Pedido">${esc(c.pedido)}</td><td data-label="Cliente">${esc(c.cliente)}</td><td data-label="Origen">${c.origen === "DEVOLUCION" ? "Devolución " + esc(c.devolucion) : "Pedido cancelado"}</td><td data-label="Importe" class="num">${money(c.importe)}</td>
          <td data-label=""><button class="btn btn-outline btn-sm" data-gen-rmb="${i}">Generar reembolso</button></td></tr>`).join("")}</tbody></table></div></section>` : ""}
      <section class="card flush"><div class="card-head"><h2>Reembolsos</h2></div><div class="table-wrap"><table class="responsive"><thead><tr><th>Reembolso</th><th>Pedido</th><th>Cliente</th><th>Origen</th><th class="num">Importe</th><th class="num">Reembolsado</th><th class="num">Saldo</th><th>Estado</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
        ${lista.map((r) => `<tr><td data-label="Reembolso"><span class="code">${esc(r.cod)}</span></td><td data-label="Pedido">${esc(r.pedido)}</td><td data-label="Cliente">${esc(r.cliente)}</td><td data-label="Origen">${esc(r.origen)}${r.devolucion ? " · " + esc(r.devolucion) : ""}</td>
          <td data-label="Importe" class="num">${money(r.importe)}</td><td data-label="Reembolsado" class="num">${money(r.reembolsado)}</td><td data-label="Saldo" class="num"><strong>${money(r.saldo)}</strong></td><td data-label="Estado">${badge(r.estado)}</td>
          <td data-label="">${r.estadoCod !== "REEMBOLSADO" ? `<button class="btn btn-outline btn-sm" data-abonar="${esc(r.cod)}">Registrar abono</button>` : ""}</td></tr>`).join("") || vacio("Aún no hay reembolsos.", 9)}
      </tbody></table></div></section>` });
  };
  function formAbono(r) {
    abrirDrawer({ titulo: `Ejecutar ${esc(r.cod)}`, sub: `${esc(r.cliente)} · saldo ${money(r.saldo)}`, boton: "Registrar abono", cuerpo: `
      <div class="form-grid">
        <div class="field"><label for="ab-imp">Importe<span class="req">*</span></label><input id="ab-imp" name="importe" type="number" step="0.01" min="0.01" max="${r.saldo}" value="${r.saldo.toFixed(2)}"></div>
        <div class="field"><label for="ab-met">Método<span class="req">*</span></label><select id="ab-met" name="metodo">${opciones(METODOS, "TRANSFERENCIA")}</select></div>
        <div class="field span2"><label for="ab-cta">Cuenta de origen</label><select id="ab-cta" name="cuenta">${opciones(DB.cuentasBancarias.map((x) => [x.cod, x.nombre]))}</select></div>
        <div class="field span2"><label for="ab-ref">Referencia<span class="req">*</span></label><input id="ab-ref" name="ref" placeholder="N.º de operación o extorno en la pasarela"></div>
      </div>`,
      enviar: async (f) => { if (!validar(f, [["importe", (v) => +v > 0 && +v <= r.saldo + 0.001, `Entre S/ 0.01 y ${money(r.saldo)}.`], ["ref", (v) => v.length >= 4, "Indica la referencia."]])) return false;
        const x = await api(`/reembolsos/${encodeURIComponent(r.cod)}/abonar`, { importe: +f.importe.value, metodo: f.metodo.value, cuenta: f.cuenta.value, ref: f.ref.value.trim() });
        return `Abono ${x.cod} registrado. Reembolso ${x.estado.toLowerCase()}.`; } });
  }

  /* ---------- M4 · Reportes exportables (RF-090, RNF-016, RNF-018) ---------- */
  const REPORTES = [["ingresos-egresos", "Ingresos y egresos", "m4"], ["cobros", "Cobros de pedidos", "m4"], ["cuentas-pagar", "Cuentas por pagar", "m4"], ["ventas-producto", "Ventas por producto", "m1"], ["inventario", "Inventario valorizado", "m2"]];
  V.m4reportes = () => {
    const r = state.reporte, f = state.sel.repf || { tipo: "ingresos-egresos", desde: isoLocal(Date.now() - 30 * 864e5), hasta: hoyISO() };
    const tipos = REPORTES.filter((x) => permitido(x[2]));
    return layout({ modulo: "m4", crumbs: crumbs(["Finanzas y Pagos", "#/m4/cobros"], ["Reportes"]), titulo: `Reportes<span class="rf-chip">RF-090, RNF-016, RNF-018</span>`,
      sub: "Genera el reporte para un periodo y expórtalo en CSV (Excel) o PDF.", tabs: tabsDe("m4", "#/m4/reportes"), cuerpo: `
      <section class="card"><form id="f-rep" class="form-row" novalidate>
        <div class="field"><label for="rp-t">Reporte</label><select id="rp-t" name="tipo">${opciones(tipos.map((x) => [x[0], x[1]]), f.tipo)}</select></div>
        <div class="field"><label for="rp-d">Desde</label><input id="rp-d" name="desde" type="date" value="${f.desde}"></div>
        <div class="field"><label for="rp-h">Hasta</label><input id="rp-h" name="hasta" type="date" value="${f.hasta}"></div>
        <div class="field"><button class="btn btn-primary" id="rp-gen">Generar</button></div></form></section>
      <div id="rp-out">${r ? `<section class="card flush reporte"><div class="card-head"><div><h2>${esc(r.titulo)}</h2><span class="muted">Periodo ${esc(fFecha(r.desde))} – ${esc(fFecha(r.hasta))} · generado ${esc(r.generado)} · ${r.filas.length} fila(s)</span></div>
          <div class="head-actions no-print"><button class="btn btn-outline btn-sm" id="rp-csv">Exportar CSV</button><button class="btn btn-outline btn-sm" id="rp-pdf">Exportar PDF</button></div></div>
        <div class="table-wrap"><table><thead><tr>${r.columnas.map((c, i) => `<th class="${typeof (r.filas[0] || [])[i] === "number" ? "num" : ""}">${esc(c)}</th>`).join("")}</tr></thead><tbody>
          ${r.filas.map((f2) => `<tr>${f2.map((v, i) => `<td class="${typeof v === "number" ? "num" : ""}">${typeof v === "number" && /importe|saldo|precio|valor/i.test(r.columnas[i]) ? money(v) : esc(v ?? "")}</td>`).join("")}</tr>`).join("") || vacio("Sin datos en el periodo.", r.columnas.length)}
          <tr style="background:var(--surface-2)"><td colspan="${r.totalCol}"><strong>Total</strong></td><td class="num"><strong>${money(r.total)}</strong></td>${r.columnas.length - r.totalCol - 1 > 0 ? `<td colspan="${r.columnas.length - r.totalCol - 1}"></td>` : ""}</tr>
        </tbody></table></div></section>` : `<section class="card"><p class="empty">${ic("clipboard")}Elige un reporte y un periodo, y pulsa Generar.</p></section>`}</div>` });
  };

  /* ---------- Administración · Roles y permisos (RF-117) ---------- */
  const NOMBRES_MOD = { m1: "Pedidos", m2: "Inventario", m3: "Compras", m4: "Finanzas", m5: "Clientes", admin: "Administración", priv: "Privacidad", ia: "IA" };
  V.adminPermisos = () => layout({ modulo: "admin", crumbs: crumbs(["Administración", "#/admin/usuarios"], ["Roles y permisos"]), titulo: `Roles y permisos<span class="rf-chip">RF-117, RNF-036</span>`,
    sub: "Define a qué módulos accede cada rol. Los permisos se guardan en la base de datos y se validan en el servidor; se aplican en el próximo inicio de sesión.",
    tabs: `<nav class="tabs"><a href="#/admin/usuarios">Usuarios</a><a href="#/admin/permisos" aria-current="page">Roles y permisos</a></nav>`, cuerpo: `
    <section class="card flush"><div class="table-wrap"><table class="responsive matriz"><thead><tr><th>Rol</th>${Object.values(NOMBRES_MOD).map((m) => `<th class="num" style="text-align:center">${esc(m)}</th>`).join("")}<th><span class="sr-only">Acción</span></th></tr></thead><tbody>
      ${(DB.matrizPermisos || []).map((r) => `<tr data-rol="${esc(r.cod_rol)}"><td data-label="Rol"><strong>${esc(r.nombre)}</strong></td>
        ${Object.entries(NOMBRES_MOD).map(([k, n]) => `<td data-label="${esc(n)}" style="text-align:center"><input type="checkbox" value="${k}" ${r.modulos.includes(k) ? "checked" : ""} aria-label="${esc(r.nombre)}: ${esc(n)}" style="width:18px;min-height:18px"></td>`).join("")}
        <td data-label=""><button class="btn btn-outline btn-sm" data-guardar-rol="${esc(r.cod_rol)}">Guardar</button></td></tr>`).join("")}
    </tbody></table></div></section>
    <p class="alert alert-info">${ic("info")}El rol Administrador siempre conserva el acceso a Administración. Cada cambio queda en la auditoría.</p>` });

  /* ---------- Centro de privacidad y auditoría (RF-123, ISO/IEC 27701) ---------- */
  V.priv = () => {
    const f = state.sel.audf || {}, aud = state.auditoria || DB.auditoria || [];
    return layout({ modulo: "priv", crumbs: crumbs(["Inicio", "#/inicio"], ["Privacidad"]), titulo: `Centro de privacidad<span class="rf-chip">RF-123, RNF-052–054</span>`,
      sub: "Bitácora de auditoría (solo inserción), tratamientos de datos personales y solicitudes de derechos.", cuerpo: `
      <section class="grid g3" style="margin-bottom:1.25rem">
        <div class="kpi"><span class="kico">${ic("clipboard")}</span><div><div class="v">${DB.tratamientos.length}</div><div class="l">Tratamientos inventariados</div></div></div>
        <div class="kpi"><span class="kico">${ic("users")}</span><div><div class="v">${DB.solicitudesARCO.filter((s) => s.estado !== "Atendida").length}</div><div class="l">Solicitudes ARCO en curso</div></div></div>
        <div class="kpi"><span class="kico">${ic("lock")}</span><div><div class="v">${aud.filter((a) => /Mostró|ficha completa/.test(a.accion)).length}</div><div class="l">Accesos a datos completos (en la consulta)</div></div></div></section>
      <section class="card flush"><div class="card-head"><h2>Bitácora de auditoría</h2><button class="btn btn-outline btn-sm" id="au-csv">Exportar CSV</button></div>
        <form id="f-aud" class="toolbar" novalidate>
          <div class="search">${ic("search")}<input name="texto" placeholder="Acción o registro" value="${esc(f.texto || "")}" aria-label="Texto"></div>
          <select name="modulo" aria-label="Módulo"><option value="">Todos los módulos</option>${opciones([["ventas", "Ventas"], ["inventario", "Inventario"], ["compras", "Compras"], ["finanzas", "Finanzas"], ["crm", "CRM"], ["seguridad", "Seguridad"], ["ia", "IA"], ["m1", "Catálogos M1"], ["m2", "Catálogos M2"], ["m3", "Catálogos M3"], ["m4", "Catálogos M4"], ["m5", "Catálogos M5"], ["admin", "Administración"]], f.modulo)}</select>
          <select name="usuario" aria-label="Usuario"><option value="">Todos los usuarios</option>${opciones(((DB.maestros || {}).usuarios || []).map((x) => [x.id, x.nombres + " " + x.apellidos]), f.usuario)}</select>
          <input type="date" name="desde" value="${esc(f.desde || "")}" aria-label="Desde" style="width:auto"><input type="date" name="hasta" value="${esc(f.hasta || "")}" aria-label="Hasta" style="width:auto">
          <button class="btn btn-outline btn-sm">Filtrar</button><span class="count">${aud.length} registro(s)</span></form>
        <div class="table-wrap" style="max-height:480px"><table class="responsive"><thead><tr><th>Fecha</th><th>Usuario</th><th>Módulo</th><th>Acción</th><th>Registro</th></tr></thead><tbody>
        ${aud.map((a) => `<tr><td data-label="Fecha" style="white-space:nowrap">${esc(a.fecha)}</td><td data-label="Usuario">${esc(a.usuario)}</td><td data-label="Módulo"><span class="code">${esc(a.modulo || "")}</span></td><td data-label="Acción">${esc(a.accion)}</td><td data-label="Registro">${esc(a.id ? `${a.entidad} · ${a.id}` : a.entidad)}</td></tr>`).join("") || vacio("Sin registros para esos filtros.", 5)}
        </tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Inventario de tratamientos</h2></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Código</th><th>Tratamiento</th><th>Base</th><th>Datos</th><th>Conservación</th></tr></thead><tbody>
        ${DB.tratamientos.map((t) => `<tr><td data-label="Código">${t.cod}</td><td data-label="Tratamiento">${esc(t.nombre)}</td><td data-label="Base">${esc(t.base)}</td><td data-label="Datos">${esc(t.datos)}</td><td data-label="Conservación">${esc(t.conservacion)}</td></tr>`).join("")}
        </tbody></table></div></section>
      <section class="card flush"><div class="card-head"><h2>Solicitudes de derechos (ARCO)</h2></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Solicitud</th><th>Titular</th><th>Derecho</th><th>Recibida</th><th>Vence</th><th>Estado</th></tr></thead><tbody>
        ${DB.solicitudesARCO.map((s) => `<tr><td data-label="Solicitud">${s.cod}</td><td data-label="Titular">${esc(s.titular)}</td><td data-label="Derecho">${esc(s.derecho)}</td><td data-label="Recibida">${s.recibida}</td><td data-label="Vence">${s.vence}</td><td data-label="Estado">${badge(s.estado)}</td></tr>`).join("")}
        </tbody></table></div></section>` });
  };

  /* ---------- Cambio de contraseña (RF-121, RNF-037) ---------- */
  function formClave() {
    abrirDrawer({ titulo: "Cambiar contraseña", sub: "Entre 8 y 64 caracteres, con letras y números.", boton: "Cambiar contraseña", cuerpo: `
      <div class="field"><label for="cl-a">Contraseña actual<span class="req">*</span></label><input id="cl-a" name="actual" type="password" autocomplete="current-password"></div>
      <div class="field"><label for="cl-n">Nueva contraseña<span class="req">*</span></label><input id="cl-n" name="nueva" type="password" autocomplete="new-password" maxlength="64"></div>
      <div class="field"><label for="cl-c">Repite la nueva contraseña<span class="req">*</span></label><input id="cl-c" name="confirma" type="password" autocomplete="new-password" maxlength="64"></div>`,
      enviar: async (f) => {
        if (!validar(f, [["actual", (v) => v.length > 0, "Escribe tu contraseña actual."], ["nueva", (v) => /^(?=.*[A-Za-z])(?=.*\d).{8,64}$/.test(v), "Entre 8 y 64 caracteres, con letras y números."], ["confirma", (v) => v === f.nueva.value, "Las contraseñas no coinciden."]])) return false;
        await api("/clave", { actual: f.actual.value, nueva: f.nueva.value }); return "Contraseña actualizada.";
      } });
  }

  /* ---------- Inteligencia artificial (RF-018, 019, 041, 042, 062, 063, 091, 092, 112, 113, 124) ---------- */
  // Gráfico de línea SVG: serie histórica + pronóstico punteado
  function grafico(serie, pron, alto = 64) {
    const todo = [...serie, ...pron], max = Math.max(...todo, 1), w = 260, paso = w / (todo.length - 1 || 1);
    const pts = (arr, off) => arr.map((v, i) => `${((i + off) * paso).toFixed(1)},${(alto - 4 - (v / max) * (alto - 10)).toFixed(1)}`).join(" ");
    return `<svg viewBox="0 0 ${w} ${alto}" class="spark" role="img" aria-label="Serie de ${serie.length} semanas y pronóstico de ${pron.length}">
      <polyline points="${pts(serie, 0)}" fill="none" stroke="var(--primary-600)" stroke-width="2"/>
      <polyline points="${pts([serie[serie.length - 1], ...pron], serie.length - 1)}" fill="none" stroke="#f79009" stroke-width="2" stroke-dasharray="4 3"/></svg>`;
  }
  const iaSin = (x) => x && x.error ? `<p class="alert alert-warn top">${ic("alert")}${esc(x.error)}</p>` : "";
  V.ia = () => {
    const P = state.ia;
    if (!P) {
      if (!state.iaCargando) { state.iaCargando = true; api("/ia/panel").then((r) => { state.ia = r; }).catch((e) => { state.ia = { error: e.message }; }).finally(() => { state.iaCargando = false; if (/^#\/ia/.test(location.hash)) router(); }); }
      return layout({ modulo: "ia", crumbs: crumbs(["Inteligencia artificial"]), titulo: "Inteligencia artificial", sub: "Calculando los modelos…", tabs: tabsIA("#/ia/panel"), cuerpo: `<section class="card"><div class="empty"><div class="spinner"></div>Analizando ventas, stock y finanzas…</div></section>` });
    }
    if (P.error) return layout({ modulo: "ia", crumbs: crumbs(["Inteligencia artificial"]), titulo: "Inteligencia artificial", sub: "", tabs: tabsIA("#/ia/panel"), cuerpo: `<p class="alert alert-warn top">${ic("alert")}La IA no está disponible en este momento (${esc(P.error)}). Puedes seguir operando el ERP con normalidad (RNF-070).</p>` });
    const sec = [];
    if (P.demanda && !P.demanda.error) {
      const r = (cod) => (P.riesgos || []).find((x) => x.cod === cod) || {};
      sec.push(`<section class="card flush"><div class="card-head"><div><h2>Pronóstico de demanda y riesgos de stock</h2><span class="muted">${esc(P.modelos.demanda[0])} · ${esc(P.modelos.demanda[1])} · 16 semanas (histórico de demostración + pedidos del ERP)</span></div>
          <button class="btn btn-outline btn-sm" data-ia-ej="pronosticos">Registrar pronóstico</button></div>
        <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>Historial y pronóstico</th><th class="num">Próx. 4 sem.</th><th class="num">Error (MAE)</th><th class="num">vs. ingenuo</th><th class="num">Cobertura</th><th>Riesgo</th></tr></thead><tbody>
        ${P.demanda.map((p) => { const x = r(p.cod); return `<tr><td data-label="Producto"><strong>${esc(p.nombre)}</strong><div class="muted" style="font-size:.74rem">Tendencia ${p.tendencia > 0 ? "+" : ""}${p.tendencia} %</div></td><td data-label="Serie">${grafico(p.serie, p.pronostico)}</td>
          <td data-label="Próx. 4 sem." class="num">${Math.round(p.pronostico.reduce((s, v) => s + v, 0))} u.</td><td data-label="MAE" class="num">${p.mae}</td><td data-label="vs. ingenuo" class="num">${p.mejora > 0 ? `<span style="color:var(--ok-tx)">−${p.mejora} %</span>` : `${p.mejora} %`}</td>
          <td data-label="Cobertura" class="num">${x.cobertura == null ? "—" : x.cobertura + " sem."}</td><td data-label="Riesgo" title="${esc(x.explicacion || "")}">${badge({ falta: "Riesgo de falta", exceso: "Exceso de stock", normal: "Normal", "sin datos": "Sin historial" }[x.nivel] || "—")}</td></tr>`; }).join("")}
        </tbody></table></div><p class="muted" style="padding:0 1.25rem 1rem;font-size:.8rem">Línea azul: unidades vendidas por semana. Línea naranja punteada: pronóstico. «vs. ingenuo» compara el error con repetir la última semana; negativo es mejor.</p></section>`);
    }
    const tarjetas = (titulo, items, boton, cuerpo) => `<section class="card"><div class="card-head"><h2>${titulo}</h2>${boton || ""}</div>${items.length ? items.map(cuerpo).join("") : `<p class="muted">Sin recomendaciones en este momento.</p>`}</section>`;
    const fila = [];
    if (P.compras) fila.push(tarjetas("Compras recomendadas <span class='rf-chip'>RF-062</span>", P.compras, permitido("m3") ? `<button class="btn btn-primary btn-sm" data-ia-ej="reposicion">Crear solicitudes</button>` : "",
      (c) => `<div class="ai-box"><strong>${esc(c.nombre)}: ${c.cantidad} u.</strong> ${esc(c.explicacion)}</div>`));
    if (P.transfer) fila.push(tarjetas("Transferencias sugeridas <span class='rf-chip'>RF-042</span>", P.transfer, permitido("m2") ? `<button class="btn btn-primary btn-sm" data-ia-ej="transferencias">Crear sugerencias</button>` : "",
      (t) => `<div class="ai-box"><strong>${esc(t.nombre)}: ${t.cantidad} u. de ${esc(t.origenNombre)}</strong> ${esc(t.explicacion)}</div>`));
    if (P.promos) fila.push(tarjetas("Productos para promoción <span class='rf-chip'>RF-019</span>", P.promos, permitido("m1") ? `<a class="btn btn-outline btn-sm" href="#/m1/catalogo/promociones">Ir a promociones</a>` : "",
      (p) => `<div class="ai-box"><strong>${esc(p.nombre)}: ${p.descuento} % sugerido.</strong> ${esc(p.explicacion)}</div>`));
    if (fila.length) sec.push(`<div class="grid g3">${fila.join("")}</div>`);
    if (P.proveedores && !P.proveedores.error && P.proveedores.length) sec.push(`<section class="card flush"><div class="card-head"><div><h2>Proveedor recomendado por producto <span class="rf-chip">RF-063</span></h2><span class="muted">${esc(P.modelos.proveedores[0])}: 60 % precio, 30 % plazo, 10 % calidad de recepciones</span></div></div>
      <div class="table-wrap"><table class="responsive"><thead><tr><th>Producto</th><th>Recomendado</th><th class="num">Puntaje</th><th>Por qué</th><th>Alternativas</th></tr></thead><tbody>
      ${P.proveedores.map((x) => `<tr><td data-label="Producto"><strong>${esc(prod(x.cod).nombre)}</strong></td><td data-label="Recomendado">${esc(x.ranking[0].proveedor)} · ${money(x.ranking[0].precio)}</td><td data-label="Puntaje" class="num">${x.ranking[0].puntaje.toFixed(2)}</td>
        <td data-label="Por qué" class="muted" style="font-size:.82rem">${esc(x.ranking[0].explicacion)}</td><td data-label="Alternativas" class="muted" style="font-size:.82rem">${x.ranking.slice(1).map((y) => `${esc(y.proveedor)} (${y.puntaje.toFixed(2)})`).join(", ") || "—"}</td></tr>`).join("")}
      </tbody></table></div></section>`);
    if (P.flujo) sec.push(P.flujo.error ? iaSin(P.flujo) : `<section class="card"><div class="card-head"><div><h2>Pronóstico de ingresos y egresos <span class="rf-chip">RF-092</span></h2><span class="muted">${esc(P.modelos.flujo[0])} · ${esc(P.modelos.flujo[1])} · error medio ingresos ${money(P.flujo.maeIngresos)}, egresos ${money(P.flujo.maeEgresos)}</span></div>
        <button class="btn btn-outline btn-sm" data-ia-ej="flujo">Registrar pronóstico</button></div>
      ${P.flujo.alerta ? `<p class="alert alert-warn top">${ic("alert")}${esc(P.flujo.alerta)}</p>` : ""}
      <div class="grid g2e"><div><div class="muted" style="font-size:.8rem">Ingresos</div>${grafico(P.flujo.ingresos, P.flujo.pronIngresos, 80)}</div><div><div class="muted" style="font-size:.8rem">Egresos</div>${grafico(P.flujo.egresos, P.flujo.pronEgresos, 80)}</div></div>
      <div class="table-wrap" style="margin-top:1rem"><table><thead><tr><th>Semana</th><th class="num">Ingresos previstos</th><th class="num">Egresos previstos</th><th class="num">Neto</th></tr></thead><tbody>
        ${P.flujo.pronNeto.map((n, i) => `<tr><td>+${i + 1}</td><td class="num">${money(P.flujo.pronIngresos[i])}</td><td class="num">${money(P.flujo.pronEgresos[i])}</td><td class="num" style="font-weight:600;color:${n < 0 ? "var(--err-tx)" : "var(--ok-tx)"}">${money(n)}</td></tr>`).join("")}</tbody></table></div></section>`);
    if (P.inusuales) sec.push(P.inusuales.error ? iaSin(P.inusuales) : `<section class="card"><div class="card-head"><div><h2>Operaciones inusuales <span class="rf-chip">RF-091, RNF-066, RNF-067</span></h2><span class="muted">${esc(P.modelos.inusual[0])} · no bloquea ninguna operación: una persona revisa cada alerta</span></div>
        <button class="btn btn-outline btn-sm" data-ia-ej="alertas">Registrar alertas para revisión</button></div>
      ${P.inusuales.length ? P.inusuales.map((a) => `<div class="ai-box"><strong>${esc(a.op)} · ${a.sentido === "EGRESO" ? "egreso" : "ingreso"} de ${money(a.importe)} · puntaje ${a.puntaje.toFixed(2)}</strong><br>${a.razones.map(esc).join("<br>")}</div>`).join("") : `<p class="muted">No se detectaron operaciones inusuales.</p>`}
      <p class="muted" style="font-size:.78rem;margin-top:.75rem">La precisión mínima del 80 % (RNF-066) solo puede medirse con alertas ya revisadas; el registro de revisiones de abajo sirve para calcularla.</p></section>`);
    if (P.segmentos) sec.push(P.segmentos.error ? iaSin(P.segmentos) : `<section class="card flush"><div class="card-head"><div><h2>Segmentos de clientes <span class="rf-chip">RF-112</span></h2><span class="muted">${esc(P.modelos.segmentos[0])}: recencia, frecuencia y monto</span></div><button class="btn btn-outline btn-sm" data-ia-ej="segmentos">Registrar segmentación</button></div>
      <div class="table-wrap"><table class="responsive"><thead><tr><th>Cliente</th><th class="num">Días desde la última compra</th><th class="num">Pedidos</th><th class="num">Monto pagado</th><th>Segmento</th><th>Acción sugerida</th></tr></thead><tbody>
      ${P.segmentos.map((s) => `<tr><td data-label="Cliente"><strong>${esc(s.nombre)}</strong></td><td data-label="Recencia" class="num">${s.recencia ?? "—"}</td><td data-label="Pedidos" class="num">${s.frecuencia}</td><td data-label="Monto" class="num">${money(s.monto)}</td><td data-label="Segmento">${badge(s.segmento)}</td><td data-label="Acción" class="muted">${esc(s.accion)}</td></tr>`).join("")}
      </tbody></table></div></section>`);
    return layout({ modulo: "ia", crumbs: crumbs(["Inteligencia artificial"]), titulo: `Panel de IA<span class="rf-chip">RNF-063–065, RNF-070</span>`,
      sub: "Modelos base explicables. Cada recomendación es una sugerencia: una persona la revisa antes de actuar.",
      acciones: `<button class="btn btn-outline" id="ia-recargar">Recalcular</button>`, tabs: tabsIA("#/ia/panel"), cuerpo: sec.join("") || `<section class="card"><p class="empty">Tu rol no tiene funciones de IA asignadas.</p></section>` });
  };
  const tabsIA = (act) => `<nav class="tabs">${[["#/ia/panel", "Panel"], ["#/ia/asistente", "Asistente"], ["#/ia/registro", "Registro y revisión"]].map(([h, t]) => `<a href="${h}" ${h === act ? 'aria-current="page"' : ""}>${t}</a>`).join("")}</nav>`;
  V.iaAsistente = () => layout({ modulo: "ia", crumbs: crumbs(["Inteligencia artificial", "#/ia/panel"], ["Asistente"]), titulo: `Asistente del ERP<span class="rf-chip">RF-124, RNF-068, RNF-069</span>`,
    sub: "Pregunta en lenguaje natural. Responde con datos del ERP, cita la fuente y solo muestra lo que tu rol puede ver.", tabs: tabsIA("#/ia/asistente"), cuerpo: `
    <section class="card chat"><div id="chat-log" class="chat-log">${(state.chat || []).map((m) => m.yo ? `<div class="msg yo">${esc(m.texto)}</div>`
      : `<div class="msg bot">${esc(m.texto)}${m.fuentes && m.fuentes.length ? `<div class="msg-meta">Fuente: ${esc(m.fuentes.join(" · "))} · datos al ${esc(m.datosAl)}</div>` : ""}</div>`).join("") || `<p class="empty">${ic("info")}Prueba: «¿cómo va el PED-0004?», «¿cuánto stock hay de teclado mecánico?», «pronóstico de audífonos», «cuentas por pagar».</p>`}</div>
      <form id="f-chat" class="chat-form"><input name="q" placeholder="Escribe tu pregunta…" autocomplete="off" aria-label="Pregunta"><button class="btn btn-primary">Preguntar</button></form>
      <p class="muted" style="font-size:.76rem;margin:.6rem 0 0">Las respuestas se generan con datos del ERP y quedan en el registro de IA. Verifícalas antes de comunicarlas.</p></section>` });
  V.iaRegistro = () => {
    const reg = (state.ia && state.ia.registro) || [];
    if (!state.ia && !state.iaCargando) { state.iaCargando = true; api("/ia/panel").then((r) => { state.ia = r; }).finally(() => { state.iaCargando = false; if (/^#\/ia/.test(location.hash)) router(); }); }
    return layout({ modulo: "ia", crumbs: crumbs(["Inteligencia artificial", "#/ia/panel"], ["Registro"]), titulo: `Registro de resultados de IA<span class="rf-chip">RNF-063, RNF-064</span>`,
      sub: "Cada resultado guarda el modelo, la versión y los datos de entrada. Las recomendaciones y alertas esperan la revisión de una persona.", tabs: tabsIA("#/ia/registro"), cuerpo: `
      <section class="card flush"><div class="table-wrap"><table class="responsive"><thead><tr><th>#</th><th>Fecha</th><th>Función</th><th>Modelo</th><th>Usuario</th><th>Revisión</th><th><span class="sr-only">Acción</span></th></tr></thead><tbody>
      ${reg.map((r) => `<tr><td data-label="#"><span class="code">${r.cod}</span></td><td data-label="Fecha" style="white-space:nowrap">${esc(r.fecha)}</td><td data-label="Función">${esc(r.funcion)}</td><td data-label="Modelo"><span class="code">${esc(r.version)}</span> ${esc(r.modelo)}</td><td data-label="Usuario">${esc(r.usuario)}</td>
        <td data-label="Revisión">${badge({ PENDIENTE: "Pendiente", ACEPTADA: "Aceptada", DESCARTADA: "Descartada", INFORMATIVA: "Informativa" }[r.revision])}${r.comentario ? `<div class="muted" style="font-size:.74rem">${esc(r.comentario)}</div>` : ""}</td>
        <td data-label="">${r.revision === "PENDIENTE" ? `<div class="row-actions"><button class="btn btn-outline btn-sm" data-rev="${r.cod}" data-dec="DESCARTADA">Descartar</button><button class="btn btn-primary btn-sm" data-rev="${r.cod}" data-dec="ACEPTADA">Aceptar</button></div>` : ""}</td></tr>`).join("") || vacio(state.ia ? "Aún no hay resultados registrados." : "Cargando…", 7)}
      </tbody></table></div></section>` });
  };

  // RF-013 · Registrar la entrega (desde Pedidos o Almacén)
  function formEntrega(cod) {
    abrirDrawer({ titulo: `Registrar entrega de ${esc(cod)}`, sub: "Deja constancia de quién recibió el pedido.", boton: "Registrar entrega", cuerpo: `
      <div class="field"><label for="en-ref2">Recibido por / constancia<span class="req">*</span></label><input id="en-ref2" name="referencia" placeholder="Ej.: Rosa Medina, DNI verificado; foto de cargo OLV-55821"></div>`,
      enviar: async (f) => { if (!validar(f, [["referencia", (v) => v.length >= 3, "Indica quién recibió."]])) return false;
        await api(`/pedidos/${encodeURIComponent(cod)}/entregar`, { referencia: f.referencia.value.trim() }); return `Pedido ${cod} entregado. Ya se pueden registrar devoluciones si corresponde.`; } });
  }

  /* ================= ENRUTADOR ================= */
  const RUTAS = {
    "login": V.login, "recuperar": V.recuperar, "aviso": V.aviso, "inicio": V.inicio, "admin/usuarios": () => V.maestro("usuarios"),
    "m1/pedidos": V.m1pedidos, "m1/nuevo": V.m1nuevo, "m2/existencias": V.m2existencias, "m2/kardex": V.m2kardex, "m2/despacho": V.m2despacho,
    "m3/solicitudes": V.m3solicitudes, "m3/orden": V.m3orden, "m3/aprobacion": V.m3aprobacion, "m3/ordenes": V.m3ordenes, "m3/recepcion": V.m3recepcion, "m1/devoluciones": V.m1devoluciones, "m1/tienda": V.m1tienda, "m2/ajustes": V.m2ajustes, "m2/devoluciones": V.m2devoluciones,
    "m4/reembolsos": V.m4reembolsos, "m4/reportes": V.m4reportes, "m5/tickets": V.m5tickets, "m5/campanias": V.m5campanias, "admin/permisos": V.adminPermisos,
    "ia/panel": V.ia, "ia/asistente": V.iaAsistente, "ia/registro": V.iaRegistro, "m4/facturas": V.m4facturas, "m4/cxp": V.m4cxp, "m4/movimientos": V.m4movimientos,
    "m4/cobros": V.m4cobros, "m4/comprobante": V.m4comprobante, "m4/conciliacion": V.m4conciliacion,
    "m5/clientes": () => V.maestro("clientes"), "m5/perfil": V.m5perfil, "m5/ticket": V.m5ticket, "m5/atencion": V.m5atencion, "priv/centro": V.priv
  };
  const PUBLICAS = ["login", "recuperar", "aviso"];

  function router() {
    let ruta = location.hash.replace(/^#\//, "") || (state.user ? "inicio" : "login");
    if (!state.user && !PUBLICAS.includes(ruta)) ruta = "login";
    if (state.user && ruta === "login") { location.hash = "#/inicio"; return; }
    const mod = ruta.split("/")[0];
    if (state.user && ["m1", "m2", "m3", "m4", "m5", "admin", "priv", "ia"].includes(mod) && !permitido(mod)) {
      toast("Tu rol no tiene acceso a ese módulo.", "err"); location.hash = "#/inicio"; return;
    }
    let html;
    const cat = /^(m\d|admin)\/catalogo\/(\w+)$/.exec(ruta);
    state.maestro = cat ? cat[2] : ruta === "m5/clientes" ? "clientes" : ruta === "admin/usuarios" ? "usuarios" : null;
    if (ruta.startsWith("m1/pedido/")) html = V.m1detalle(decodeURIComponent(ruta.split("/")[2]));
    else if (cat) html = V.maestro(cat[2]);
    else html = (RUTAS[ruta] || V.inicio)();
    $("#app").innerHTML = html;
    document.title = ($("h1") ? $("h1").firstChild.textContent + " · " : "") + "Novatech ERP";
    enlazar(ruta);
    const main = $("#main"); if (main && ruta !== "login") main.focus({ preventScroll: true });
    window.scrollTo(0, 0);
  }

  /* ================= EVENTOS POR VISTA ================= */
  function enlazar(ruta) {
    // Comunes: menú móvil, cierre de sesión y enlaces que seleccionan un registro
    const sb = $("#sidebar"), bd = $("#backdrop"), mb = $("#menu-btn");
    if (mb) mb.onclick = () => { const o = sb.classList.toggle("open"); bd.classList.toggle("show", o); mb.setAttribute("aria-expanded", o); if (o) $("a", sb).focus(); };
    if (bd) bd.onclick = () => { sb.classList.remove("open"); bd.classList.remove("show"); mb.setAttribute("aria-expanded", "false"); };
    if ($("#logout")) $("#logout").onclick = () => cerrarSesion();
    if ($("#btn-clave")) $("#btn-clave").onclick = () => formClave();
    $$("[data-kardex]").forEach((a) => a.addEventListener("click", () => { state.sel.kardex = a.dataset.kardex; }));
    $$("[data-cli]").forEach((a) => a.addEventListener("click", () => { state.sel.cliente = a.dataset.cli; }));
    $$("[data-tck]").forEach((a) => a.addEventListener("click", () => { state.sel.ticket = a.dataset.tck; }));
    if (state.maestro) enlazarMaestro(state.maestro);

    if (ruta === "login") {
      $("#ver-clave").onclick = (e) => { const i = $("#clave"); const v = i.type === "password"; i.type = v ? "text" : "password"; e.target.textContent = v ? "Ocultar" : "Mostrar"; e.target.setAttribute("aria-pressed", v); };
      $$("[data-demo]").forEach((b) => b.onclick = () => { $("#correo").value = b.dataset.demo; $("#clave").value = "Novatech2026"; $("#f-login").requestSubmit(); });
      $("#f-login").onsubmit = async (e) => {
        e.preventDefault();
        const f = e.target, msg = $("#login-msg"), btn = $("#btn-login");
        if (!validar(f, [["correo", (v) => /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v), "Escribe un correo válido, por ejemplo nombre@novatech.pe."],
                         ["clave", (v, el) => el.value.length >= 8 && el.value.length <= 64, "La contraseña debe tener entre 8 y 64 caracteres."]])) return;
        btn.disabled = true; btn.textContent = "Ingresando…"; msg.textContent = ""; msg.className = "";
        try {
          await api("/login", { correo: f.correo.value.trim(), clave: f.clave.value });
          await cargar();
          state.ultimaActividad = Date.now(); state.sel = {}; state.lineasPedido = []; state.cupon = null;
          location.hash = "#/inicio";
        } catch (err) {
          msg.className = "alert alert-err"; msg.textContent = err.message;
          btn.disabled = false; btn.textContent = "Ingresar";
        }
      };
    }
    if (ruta === "recuperar") $("#f-rec").onsubmit = (e) => { e.preventDefault(); if (!validar(e.target, [["rcorreo", (v) => /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v), "Escribe el correo de tu cuenta."]])) return;
      api("/recuperar", { correo: e.target.rcorreo.value.trim() }).catch(() => {});
      toast("Si el correo pertenece a una cuenta, un administrador recibirá tu solicitud y te dará una contraseña temporal.", "ok"); };

    if (ruta === "m1/pedidos") {
      pintarPedidos();
      $("#f-filtro-ped").onsubmit = (e) => e.preventDefault();
      $("#fp-q").oninput = pintarPedidos; $("#fp-e").onchange = pintarPedidos; $("#fp-c").onchange = pintarPedidos;
      $("#ped-nuevo").addEventListener("click", () => { state.editando = null; state.lineasPedido = []; state.cupon = null; state.promo = null; state.sel.nuevoCliente = null; });
    }

    if (ruta === "m1/nuevo") {
      const ed = state.editando ? DB.pedidos.find((p) => p.cod === state.editando) : null;
      if (state.editando && !ed) state.editando = null;
      if (!state.lineasPedido.length) {
        if (ed) { state.lineasPedido = ed.lineas.map((l) => ({ cod: l.cod, cant: l.cant })); state.cupon = ed.cupon ? DB.cupones.find((c) => c.codigo === ed.cupon.codigo) || null : null;
          state.promo = ed.promo ? (DB.promociones || []).find((p) => p.cod === ed.promo.cod) || null : null; $("#p-promo").value = state.promo ? state.promo.cod : ""; if (state.cupon) $("#cup").value = state.cupon.codigo; }
        else { const p = DB.productos.find((x) => x.stock > 0); if (p) state.lineasPedido = [{ cod: p.cod, cant: 1 }]; }
      }
      pintarCatalogo(); pintarLineas(); pintarDirecciones();
      $("#p-cli").onchange = () => { state.sel.nuevoCliente = $("#p-cli").value; pintarDirecciones(); };
      $("#p-mod").onchange = pintarDirecciones; $("#p-dir").onchange = pintarDirecciones;
      $("#p-promo").onchange = (e) => { state.promo = (DB.promociones || []).find((p) => p.cod === e.target.value) || null; pintarLineas(); };
      $("#cat-q").oninput = (e) => pintarCatalogo(e.target.value);
      $("#cat-body").onclick = (e) => { const b = e.target.closest("[data-add]"); if (!b) return; const l = state.lineasPedido.find((x) => x.cod === b.dataset.add);
        if (l) { if (l.cant >= prod(l.cod).stock) { toast("Solo hay " + prod(l.cod).stock + " unidades disponibles.", "err"); return; } l.cant++; } else state.lineasPedido.push({ cod: b.dataset.add, cant: 1 });
        pintarLineas(); toast(prod(b.dataset.add).nombre + " agregado."); };
      $("#lineas").onclick = (e) => { const b = e.target.closest("[data-del]"); if (!b) return; state.lineasPedido.splice(+b.dataset.del, 1); pintarLineas(); };
      $("#lineas").onchange = (e) => { const i = e.target.dataset.qty; if (i === undefined) return; const l = state.lineasPedido[i]; const max = prod(l.cod).stock;
        let v = parseInt(e.target.value, 10); if (!(v >= 1)) v = 1; if (v > max) { v = max; toast("Solo hay " + max + " unidades disponibles.", "err"); } l.cant = v; pintarLineas(); };
      $("#f-cupon").onsubmit = (e) => { e.preventDefault(); const code = $("#cup").value.trim().toUpperCase();
        const c = DB.cupones.find((x) => x.codigo === code);
        if (!code) { state.cupon = null; $("#cupon-msg").innerHTML = ""; }
        else if (c) { state.cupon = c; $("#cupon-msg").innerHTML = `<p class="alert alert-ok">${ic("check")}Cupón aplicado: ${c.tipo === "PORCENTUAL" ? c.valor + " %" : money(c.valor)} de descuento. Al guardar, la base de datos valida vigencia y límite por cliente.</p>`; }
        else { state.cupon = null; $("#cupon-msg").innerHTML = `<p class="alert alert-err" role="alert">${ic("alert")}El cupón no existe o no está vigente.</p>`; }
        pintarLineas(); };
      $("#ped-cancelar-edicion").addEventListener("click", () => { state.editando = null; state.lineasPedido = []; state.cupon = null; state.promo = null; });
      $("#guardar-ped").onclick = (e) => {
        const f = $("#f-ped"), dom = f.modalidad.value === "DOMICILIO", nueva = f.num_direccion.value === "nueva";
        if (!validar(f, [["cliente", (v) => !!v, "Elige un cliente registrado."], ["direccion", (v) => !dom || !nueva || v.length >= 5, "Indica la dirección para la entrega a domicilio."]])) return;
        if (!state.lineasPedido.length) { toast("Agrega al menos un producto.", "err"); return; }
        const body = { cod_cliente: f.cliente.value, modalidad: f.modalidad.value, num_direccion: dom && !nueva ? f.num_direccion.value : null, direccion: dom && nueva ? f.direccion.value : null,
          lineas: state.lineasPedido, cupon: state.cupon ? state.cupon.codigo : null, promocion: state.promo ? state.promo.cod : null };
        const editando = state.editando;
        ejecutar(e.currentTarget, () => api(editando ? `/pedidos/${encodeURIComponent(editando)}/editar` : "/pedidos", body),
          (r) => { state.lineasPedido = []; state.cupon = null; state.promo = null; state.editando = null; setTimeout(() => { location.hash = "#/m1/pedido/" + r.cod; }, 0); return editando ? `Pedido ${r.cod} actualizado.` : `Pedido ${r.cod} guardado en borrador.`; });
      };
    }

    if (ruta.startsWith("m1/pedido/")) {
      const cod = decodeURIComponent(ruta.split("/")[2]); const p = DB.pedidos.find((x) => x.cod === cod);
      if ($("#cancelar-ped")) $("#cancelar-ped").onclick = async (e) => {
        const r = await confirmar({ titulo: "Cancelar pedido", texto: `Vas a cancelar el pedido ${cod} de ${p.cliente}. Se liberará el stock reservado y se anulará el cupón.${p.pago === "Pagado" ? " El pago quedará disponible para reembolso en Finanzas." : ""}`, boton: "Cancelar pedido", pedirMotivo: true });
        if (r.ok) ejecutar(e.target, () => api(`/pedidos/${encodeURIComponent(cod)}/accion`, { accion: "cancelar", motivo: r.motivo }), "Pedido " + cod + " cancelado.");
      };
      if ($("#confirmar-ped")) $("#confirmar-ped").onclick = async (e) => {
        const r = await confirmar({ titulo: "Confirmar pedido", texto: `Se confirmará el pedido ${cod} y se reservará su stock en el Almacén Central.` });
        if (r.ok) ejecutar(e.target, () => api(`/pedidos/${encodeURIComponent(cod)}/accion`, { accion: "confirmar" }), "Pedido confirmado y stock reservado.");
      };
      if ($("#pago-ped")) $("#pago-ped").onclick = (e) => ejecutar(e.target, () => api(`/pedidos/${encodeURIComponent(cod)}/accion`, { accion: "enviar_pago" }), "Pedido enviado a Finanzas para el cobro.");
      if ($("#editar-ped")) $("#editar-ped").onclick = () => { state.editando = cod; state.lineasPedido = []; state.cupon = null; state.promo = null; state.sel.nuevoCliente = null; location.hash = "#/m1/nuevo"; };
      if ($("#entregar-ped")) $("#entregar-ped").onclick = () => formEntrega(cod);
      if ($("#devolver-ped")) $("#devolver-ped").onclick = () => {
        const devs = (DB.devoluciones || []).filter((d) => d.pedido === cod);
        const yaDev = (linea) => devs.reduce((s, d) => s + d.lineas.filter((l) => l.lineaPedido === linea).reduce((x, l) => x + l.solicitada, 0), 0);
        abrirDrawer({ titulo: `Solicitar devolución de ${esc(cod)}`, sub: "Solo se devuelve lo vendido; la base de datos lo verifica por línea.", boton: "Registrar solicitud", cuerpo: `
          <div class="form-grid">
            <div class="field span2"><label for="dv-mot">Motivo<span class="req">*</span></label><select id="dv-mot" name="motivo">${opciones([["Producto defectuoso", "Producto defectuoso"], ["No es lo que pedí", "No es lo que pedí"], ["Llegó dañado", "Llegó dañado"], ["Desistimiento", "Desistimiento (cambio de opinión)"], ["Otro", "Otro"]])}</select></div>
            <div class="field span2"><label for="dv-des">Descripción</label><textarea id="dv-des" name="descripcion" rows="2"></textarea></div>
          </div>
          <div class="table-wrap"><table><thead><tr><th>Producto</th><th class="num">Vendido</th><th class="num">Ya devuelto</th><th>Devolver</th></tr></thead><tbody>
          ${p.lineas.map((l) => { const max = l.cant - yaDev(l.linea); return `<tr><td>${esc(prod(l.cod).nombre)}</td><td class="num">${l.cant}</td><td class="num">${yaDev(l.linea)}</td><td><input type="number" name="d${l.linea}" min="0" max="${max}" value="0" ${max ? "" : "disabled"} style="width:84px;min-height:34px" aria-label="Unidades a devolver"></td></tr>`; }).join("")}
          </tbody></table></div>`,
          enviar: async (f) => {
            const lineas = p.lineas.map((l) => ({ linea: l.linea, cant: +(f["d" + l.linea] || {}).value || 0 })).filter((l) => l.cant > 0);
            if (!lineas.length) { toast("Indica al menos una unidad a devolver.", "err"); return false; }
            const r = await api("/devoluciones", { pedido: cod, motivo: f.motivo.value, descripcion: f.descripcion.value.trim() || null, lineas });
            return `Devolución ${r.cod} registrada. Almacén debe registrar lo recibido.`;
          } });
      };
    }
    if (ruta === "m1/devoluciones") {
      $("#dv-f").onchange = (e) => { state.sel.devFiltro = e.target.value; router(); };
      $$("[data-sel-dev]").forEach((b) => b.onclick = () => { state.sel.devolucion = b.dataset.selDev; router(); });
    }
    if (ruta === "m1/tienda") {
      $("#tn-ejemplo").onclick = () => { $("#tn-json").value = EJEMPLO_TIENDA(); };
      $("#tn-importar").onclick = async (e) => {
        let datos; try { datos = JSON.parse($("#tn-json").value); } catch { toast("El contenido no es un JSON válido.", "err"); return; }
        state.sel.tiendaJson = $("#tn-json").value;
        const b = e.target; b.disabled = true; b.textContent = "Importando…";
        try {
          const r = await api("/importaciones/tienda", { pedidos: Array.isArray(datos) ? datos : datos.pedidos || [datos] });
          await cargar(); router();
          $("#tn-res").innerHTML = `<div class="alert ${r.errores.length ? "alert-warn" : "alert-ok"}">${ic(r.errores.length ? "alert" : "check")}<span>
            <strong>${r.creados.length} creado(s)</strong>${r.creados.map((x) => ` · <a href="#/m1/pedido/${esc(x.pedido)}">${esc(x.pedido)}</a> (${esc(x.id)})`).join("")}<br>
            ${r.duplicados.length} duplicado(s) omitido(s)${r.duplicados.map((x) => ` · ${esc(x.id)} ya es ${esc(x.pedido)}`).join("")}<br>
            ${r.errores.length} con error${r.errores.map((x) => `<br>· ${esc(x.id)}: ${esc(x.error)}`).join("")}</span></div>`;
        } catch (err) { toast(err.message, "err"); b.disabled = false; b.textContent = "Importar pedidos"; }
      };
    }

    if (ruta === "m2/existencias" || ruta === "m2/ajustes") {
      if ($("#ex-mov")) $("#ex-mov").onclick = () => formMovimientoInv();
      if ($("#ex-conteo")) $("#ex-conteo").onclick = () => formConteo();
      if ($("#ex-transf")) $("#ex-transf").onclick = () => formTransferencia();
      $$("[data-conf-cnt]").forEach((b) => b.onclick = async () => {
        const dif = +b.dataset.dif;
        const r = await confirmar({ titulo: "Confirmar conteo", texto: dif ? `Se registrará ${dif > 0 ? "un sobrante" : "una merma"} de ${Math.abs(dif)} u. en el kárdex y el stock quedará igual a lo contado.` : "El conteo coincide con el sistema; no se generará movimiento." });
        if (r.ok) ejecutar(b, () => api(`/inventario/conteos/${encodeURIComponent(b.dataset.confCnt)}/confirmar`, {}), "Conteo confirmado; existencias ajustadas.");
      });
      $$("[data-sug-ok]").forEach((b) => b.onclick = () => { const s = DB.sugerencias.find((x) => x.cod === b.dataset.sugOk);
        formTransferencia({ sugerencia: s.cod, producto: s.prod, origen: s.codOrigen, destino: s.codDestino, cantidad: s.cantidad, motivo: "Sugerencia de IA " + s.cod }); });
      $$("[data-sug-desc]").forEach((b) => b.onclick = async () => {
        const r = await confirmar({ titulo: "Descartar sugerencia", texto: `La sugerencia ${b.dataset.sugDesc} se marcará como descartada.`, boton: "Descartar", pedirMotivo: true });
        if (r.ok) ejecutar(b, () => api(`/inventario/sugerencias/${encodeURIComponent(b.dataset.sugDesc)}/descartar`, { motivo: r.motivo }), "Sugerencia descartada.");
      });
    }
    if (ruta === "m2/kardex") $("#k-sel").onchange = (e) => { state.sel.kardex = e.target.value; router(); };
    if (ruta === "m2/despacho") {
      $$("[data-desp]").forEach((b) => b.onclick = () => { state.sel.despacho = b.dataset.desp; router(); });
      const ped = (DB.despachos.find((x) => x.pedido === state.sel.despacho) || DB.despachos.find((x) => x.estadoCod !== "DESPACHADO") || {}).pedido;
      if ($("#preparar")) $("#preparar").onclick = (e) => { state.sel.despacho = ped; ejecutar(e.target, () => api(`/pedidos/${encodeURIComponent(ped)}/preparar`, {}), `Preparación de ${ped} iniciada: líneas marcadas como preparadas.`); };
      if ($("#embalar")) $("#embalar").onclick = (e) => { state.sel.despacho = ped; ejecutar(e.target, () => api(`/pedidos/${encodeURIComponent(ped)}/embalar`, {}), "Embalaje confirmado para " + ped + "."); };
      if ($("#entregar")) $("#entregar").onclick = () => { state.sel.despacho = ped; formEntrega(ped); };
      if ($("#f-desp")) $("#f-desp").onsubmit = (e) => { e.preventDefault(); if (!validar(e.target, [["transportista", (v) => v.length >= 3, "Indica el transportista."], ["guia", (v) => v.length >= 3, "Indica la guía o referencia del envío."]])) return;
        state.sel.despacho = ped;
        ejecutar(e.target.querySelector("button"), () => api("/despachos", { pedido: ped, transportista: e.target.transportista.value, guia: e.target.guia.value }), (r) => `Despacho ${r.cod} registrado. El kárdex ya muestra la salida.`); };
    }
    if (ruta === "m2/devoluciones") {
      if ($("#dr-sel")) $("#dr-sel").onchange = (e) => { state.sel.devRecibir = e.target.value; router(); };
      if ($("#f-devrec")) $("#f-devrec").onsubmit = (e) => {
        e.preventDefault(); const f = e.target, cod = f.dataset.dev, d = DB.devoluciones.find((x) => x.cod === cod);
        const lineas = d.lineas.filter((l) => f["c" + l.linea] && !f["c" + l.linea].disabled).map((l) => ({ linea: l.linea, cant: +f["c" + l.linea].value || 0, condicion: f["k" + l.linea].value })).filter((l) => l.cant > 0);
        if (!lineas.length) { toast("Registra al menos una unidad recibida.", "err"); return; }
        state.sel.devRecibir = cod;
        ejecutar(f.querySelector("button"), () => api(`/devoluciones/${encodeURIComponent(cod)}/recepcion`, { almacen: f.almacen.value, lineas }), (r) => `Devolución ${cod}: ${r.estado.toLowerCase()}. Lo reintegrable ya entró al kárdex.`);
      };
    }

    if (ruta === "m3/solicitudes") {
      $$("[data-why]").forEach((b) => b.onclick = () => { const row = $("#why-" + b.dataset.why); row.hidden = !row.hidden; b.setAttribute("aria-expanded", !row.hidden); });
      $("#sol-nueva").onclick = () => abrirDrawer({ titulo: "Nueva solicitud de reposición", sub: "Pide la compra de un producto para un almacén.", boton: "Registrar solicitud", cuerpo: `
        <div class="form-grid">
          <div class="field span2"><label for="sn-prod">Producto<span class="req">*</span></label><select id="sn-prod" name="producto">${opciones(DB.productos.map((p) => [p.cod, `${p.nombre} · stock ${p.stock}`]))}</select></div>
          <div class="field"><label for="sn-alm">Almacén<span class="req">*</span></label><select id="sn-alm" name="almacen">${opciones(DB.almacenes.map((a) => [a.cod, a.nombre]))}</select></div>
          <div class="field"><label for="sn-cant">Cantidad<span class="req">*</span></label><input id="sn-cant" name="cantidad" type="number" min="1" step="1"></div>
          <div class="field span2"><label for="sn-mot">Motivo<span class="req">*</span></label><textarea id="sn-mot" name="motivo" rows="3" placeholder="Ej.: stock por debajo del mínimo por la campaña navideña"></textarea></div>
        </div>`,
        enviar: async (form) => {
          if (!validar(form, [["cantidad", (v) => +v >= 1, "Indica una cantidad mayor que cero."], ["motivo", (v) => v.length >= 5, "Explica el motivo (mínimo 5 caracteres)."]])) return false;
          const r = await api("/solicitudes", { producto: form.producto.value, almacen: form.almacen.value, cantidad: +form.cantidad.value, motivo: form.motivo.value.trim() });
          return `Solicitud ${r.cod} registrada.`;
        } });
      $$("[data-descartar]").forEach((b) => b.onclick = async () => {
        const r = await confirmar({ titulo: "Descartar solicitud", texto: `La solicitud ${b.dataset.descartar} dejará de considerarse para compras.`, boton: "Descartar", pedirMotivo: true });
        if (r.ok) ejecutar(b, () => api(`/solicitudes/${encodeURIComponent(b.dataset.descartar)}/descartar`, { motivo: r.motivo }), "Solicitud descartada.");
      });
      $("#gen-orden").onclick = () => { const sel = $$(".sel-sol:checked").map((c) => DB.solicitudes.find((x) => x.cod === c.value));
        if (!sel.length) { toast("Selecciona al menos una solicitud.", "err"); return; }
        // Proveedor con más ofertas para los productos elegidos
        const cuenta = {}; sel.forEach((s) => DB.ofertas.filter((o) => o.prod === s.prod).forEach((o) => { cuenta[o.ruc] = (cuenta[o.ruc] || 0) + 1; }));
        state.ocRuc = Object.keys(cuenta).sort((a, b) => cuenta[b] - cuenta[a])[0] || (DB.proveedores[0] || {}).ruc;
        state.sel.ocAlmacen = sel[0].cod_almacen;
        state.lineasOC = sel.map((s) => { const of = DB.ofertas.find((o) => o.prod === s.prod && o.ruc === state.ocRuc); return of ? { prod: s.prod, cant: libreSol(s), precio: of.precio, oferta: of.cod, sol: s.cod } : null; }).filter(Boolean);
        const faltan = sel.length - state.lineasOC.length;
        if (faltan) toast(`${faltan} solicitud(es) no tienen oferta de este proveedor y no se agregaron.`);
        if (new Set(sel.map((s) => s.cod_almacen)).size > 1) toast("Las solicitudes son de almacenes distintos: la orden va a un solo almacén de destino.", "err");
        location.hash = "#/m3/orden"; };
    }
    if (ruta === "m3/orden") {
      pintarLineasOC();
      $("#oc-salir").addEventListener("click", () => { state.ocEditando = null; });
      $("#borr-oc").onclick = (e) => {
        const f = $("#f-oc");
        if (!validar(f, [["ent", (v) => !!v && v >= hoyISO(), "Indica una fecha de entrega futura."]])) return;
        if (!state.lineasOC.length) { toast("Agrega al menos una línea.", "err"); return; }
        const ed = state.ocEditando;
        ejecutar(e.target, () => api(ed ? `/ordenes/${encodeURIComponent(ed)}/editar` : "/ordenes", { ruc: f.ruc.value, almacen: f.alm.value, entrega: f.ent.value, lineas: state.lineasOC, borrador: true }),
          (x) => { state.lineasOC = []; state.ocEditando = null; state.sel.orden = x.cod; setTimeout(() => { location.hash = "#/m3/ordenes"; }, 0); return ed ? `Borrador ${x.cod} actualizado.` : `Orden ${x.cod} guardada en borrador.`; });
      };
      $("#oc-prov").onchange = (e) => { state.ocRuc = e.target.value; state.lineasOC = []; router(); };
      $("#oc-alm").onchange = (e) => { state.sel.ocAlmacen = e.target.value; };
      $$("[data-oferta]").forEach((b) => b.onclick = () => { const o = DB.ofertas.find((x) => x.cod === b.dataset.oferta); const l = state.lineasOC.find((x) => x.prod === o.prod);
        if (l) l.cant += 5; else state.lineasOC.push({ prod: o.prod, cant: 10, precio: o.precio, oferta: o.cod }); pintarLineasOC(); toast("Línea actualizada."); });
      $("#lineas-oc").onchange = (e) => { const i = e.target.dataset.ocqty; if (i === undefined) return; state.lineasOC[i].cant = Math.max(1, parseInt(e.target.value, 10) || 1); pintarLineasOC(); };
      $("#lineas-oc").onclick = (e) => { const b = e.target.closest("[data-ocdel]"); if (!b) return; state.lineasOC.splice(+b.dataset.ocdel, 1); pintarLineasOC(); };
      $("#conf-oc").onclick = async (e) => {
        const f = $("#f-oc");
        if (!validar(f, [["ent", (v) => !!v && v >= hoyISO(), "Indica una fecha de entrega futura."]])) return;
        if (!state.lineasOC.length) { toast("Agrega al menos una línea.", "err"); return; }
        const total = totalOC(state.lineasOC), prov = DB.proveedores.find((p) => p.ruc === f.ruc.value);
        const r = await confirmar({ titulo: "Confirmar orden de compra", texto: `Orden a ${prov.nombre} por ${money(total)}. ${total >= DB.umbralAprobacion ? "Alcanza el umbral y pasará a aprobación." : "Quedará lista para envío."}` });
        if (!r.ok) return;
        ejecutar(e.target, () => api("/ordenes", { ruc: f.ruc.value, almacen: f.alm.value, entrega: f.ent.value, lineas: state.lineasOC }),
          (x) => { state.lineasOC = []; state.sel.orden = x.cod; setTimeout(() => { location.hash = x.estado === "Pendiente de aprobación" ? "#/m3/aprobacion" : "#/m3/ordenes"; }, 0); return `Orden ${x.cod} registrada: ${x.estado}.`; });
      };
    }
    if (ruta === "m3/aprobacion") {
      if ($("#apr-sel")) $("#apr-sel").onchange = (e) => { state.sel.orden = e.target.value; router(); };
      if ($("#f-apr")) $("#f-apr").onsubmit = async (e) => {
        e.preventDefault(); const f = e.target, cod = f.dataset.orden;
        if (!validar(f, [["res", (v) => !!v, "Elige el resultado de la revisión."], ["com", (v) => f.res.value !== "RECHAZADA" || v.length >= 5, "Explica el motivo del rechazo."]])) return;
        if (f.res.value === "RECHAZADA") { const r = await confirmar({ titulo: "Rechazar orden", texto: `Vas a rechazar la orden ${cod}.`, boton: "Rechazar" }); if (!r.ok) return; }
        state.sel.orden = cod;
        ejecutar(f.querySelector("button"), () => api(`/ordenes/${encodeURIComponent(cod)}/decision`, { resultado: f.res.value, motivo: f.com.value.trim() || null }), "Decisión registrada para " + cod + ".", "#/m3/ordenes");
      };
    }
    if (ruta === "m3/ordenes") {
      $$("[data-sel-oc]").forEach((b) => b.onclick = () => { state.sel.orden = b.dataset.selOc; router(); });
      $$("a[data-orden]").forEach((a) => a.addEventListener("click", () => { state.sel.recepcion = a.dataset.orden; }));
      const cod = (DB.ordenes.find((x) => x.cod === state.sel.orden) || DB.ordenes.find((x) => ESTADOS_OC_ABIERTOS.includes(x.estadoCod)) || DB.ordenes[0] || {}).cod;
      if ($("#oc-enviar")) $("#oc-enviar").onclick = () => abrirDrawer({ titulo: `Registrar envío de ${esc(cod)}`, sub: "Deja constancia de cómo se envió la orden al proveedor.", boton: "Registrar envío", cuerpo: `
        <div class="field"><label for="en-ref">Medio y referencia del envío<span class="req">*</span></label><input id="en-ref" name="referencia" placeholder="Ej.: correo a ventas@proveedor.pe del 30/11"></div>`,
        enviar: async (form) => { if (!validar(form, [["referencia", (v) => v.length >= 3, "Indica cómo se envió."]])) return false;
          state.sel.orden = cod; await api(`/ordenes/${encodeURIComponent(cod)}/enviar`, { referencia: form.referencia.value.trim() }); return `Orden ${cod} enviada al proveedor.`; } });
      if ($("#oc-editar")) $("#oc-editar").onclick = () => { const o = DB.ordenes.find((x) => x.cod === cod);
        state.ocEditando = cod; state.ocRuc = o.ruc; state.sel.ocAlmacen = o.cod_almacen; state.lineasOC = o.lineas.map((l) => ({ prod: l.prod, cant: l.cant, precio: l.precio, oferta: l.oferta })); location.hash = "#/m3/orden"; };
      if ($("#oc-confirmar")) $("#oc-confirmar").onclick = (e) => ejecutar(e.target, () => api(`/ordenes/${encodeURIComponent(cod)}/confirmar`, {}), (x) => `Orden ${cod} confirmada: ${x.estado}.`);
      if ($("#oc-cerrar")) $("#oc-cerrar").onclick = async (e) => {
        const r = await confirmar({ titulo: "Cerrar orden", texto: `La orden ${cod} se cerrará y no admitirá más recepciones. Lo pendiente quedará sin atender.` });
        if (r.ok) ejecutar(e.target, () => api(`/ordenes/${encodeURIComponent(cod)}/cerrar`, {}), `Orden ${cod} cerrada.`);
      };
      if ($("#oc-cancelar")) $("#oc-cancelar").onclick = async (e) => {
        const r = await confirmar({ titulo: "Cancelar orden", texto: `La orden ${cod} se cancelará y sus solicitudes de reposición volverán a quedar pendientes.`, boton: "Cancelar orden", pedirMotivo: true });
        if (r.ok) ejecutar(e.target, () => api(`/ordenes/${encodeURIComponent(cod)}/cancelar`, { motivo: r.motivo }), `Orden ${cod} cancelada.`);
      };
    }
    if (ruta === "m3/recepcion") {
      if ($("#rc-sel")) $("#rc-sel").onchange = (e) => { state.sel.recepcion = e.target.value; router(); };
      if ($("#f-rec")) $("#f-rec").onsubmit = (e) => {
        e.preventDefault(); const f = e.target, cod = f.dataset.orden, o = DB.ordenes.find((x) => x.cod === cod);
        const reglas = [];
        o.lineas.forEach((l) => { const pend = Math.max(l.cant - l.recibido, 0); if (!pend) return;
          reglas.push(["ok" + l.linea, (v) => +v >= 0 && +v <= pend, `Entre 0 y ${pend}.`]);
          reglas.push(["inc" + l.linea, (v) => !(+f["def" + l.linea].value > 0) || v.length >= 5, "Describe la incidencia de las defectuosas."]); });
        if (!validar(f, reglas)) return;
        const lineas = o.lineas.filter((l) => f["ok" + l.linea] && !f["ok" + l.linea].disabled)
          .map((l) => ({ linea: l.linea, conforme: +f["ok" + l.linea].value || 0, defectuosa: +f["def" + l.linea].value || 0, incidencia: f["inc" + l.linea].value.trim() }));
        if (!lineas.some((l) => l.conforme + l.defectuosa > 0)) { toast("Registra al menos una cantidad recibida.", "err"); return; }
        state.sel.orden = cod;
        ejecutar(f.querySelector("button"), () => api(`/ordenes/${encodeURIComponent(cod)}/recepcion`, { lineas }), (r) => `Recepción ${r.cod} registrada. La orden quedó ${r.estado.toLowerCase()} y el kárdex ya muestra la entrada.`);
      };
    }

    if (ruta === "m4/cobros") {
      $$("[data-cobro]").forEach((b) => b.onclick = () => { state.sel.cobro = b.dataset.cobro; router(); $("#pg-ref") && $("#pg-ref").focus(); });
      if ($("#f-pago")) $("#f-pago").onsubmit = (e) => { e.preventDefault(); const f = e.target; const c = DB.cobros.find((x) => x.pedido === f.pedido.value);
        if (!validar(f, [["importe", (v) => c && Math.abs(+v - c.total) < 0.005, c ? "El importe debe ser " + money(c.total) + "." : "Revisa el importe."],
                         ["ref", (v) => v.length >= 4, "Indica la referencia que entrega la pasarela o el banco."]])) return;
        state.sel.comprobante = c.pedido; state.sel.comprobanteEmitido = null;
        ejecutar(f.querySelector("button"), () => api("/pagos", { pedido: c.pedido, importe: +f.importe.value, metodo: f.metodo.value, ref: f.ref.value.trim() }), "Pago de " + c.pedido + " registrado. Ya puedes emitir el comprobante.", "#/m4/comprobante"); };
    }
    if (ruta === "m4/comprobante") {
      if ($("#c-tipo")) $("#c-tipo").onchange = (e) => { $("#c-serie").value = e.target.value === "FACTURA" ? "F001" : "B001"; };
      if ($("#f-comp")) $("#f-comp").onsubmit = (e) => {
        e.preventDefault(); const f = e.target;
        if (!validar(f, [["serie", (v) => /^[BF]\d{3}$/.test(v), "La serie tiene 4 caracteres: B001 o F001."]])) return;
        ejecutar(f.querySelector("button"), () => api("/comprobantes", { pedido: f.pedido.value, tipo: f.tipo.value, serie: f.serie.value }),
          (r) => { state.sel.comprobanteEmitido = r; return "Comprobante emitido."; });
      };
    }
    if (ruta === "m4/conciliacion") {
      pintarMovs();
      $("#cb-importar").onclick = () => formImportarExtracto();
      $("#mb-body").onclick = async (e) => {
        const b = e.target.closest("button"); if (!b) return;
        if (b.dataset.conc) { const m = DB.movBanco.find((x) => x.cod === b.dataset.conc);
          ejecutar(b, () => api("/conciliaciones", { mov: m.cod, op: m.op }), m.cod + " conciliado."); }
        if (b.dataset.undo) {
          const r = await confirmar({ titulo: "Deshacer conciliación", texto: `Se deshará la conciliación del movimiento ${b.dataset.mov}.`, boton: "Deshacer", pedirMotivo: true }); if (!r.ok) return;
          ejecutar(b, () => api(`/conciliaciones/${encodeURIComponent(b.dataset.undo)}/revertir`, { motivo: r.motivo }), "Conciliación deshecha.");
        }
        if (b.dataset.dif) {
          const m = DB.movBanco.find((x) => x.cod === b.dataset.dif);
          abrirDrawer({ titulo: `Registrar diferencia de ${esc(m.cod)}`, sub: `${esc(m.concepto)} · ${money(m.importe)}`, boton: "Registrar diferencia", cuerpo: `
            <div class="field"><label for="df-tipo">Tipo de diferencia<span class="req">*</span></label><select id="df-tipo" name="tipo">${opciones([["SOLO_BANCO", "Solo figura en el banco (falta registrarlo en el ERP)"], ["DIFERENCIA_IMPORTE", "El importe no coincide con la operación"], ["DIFERENCIA_CUENTA", "Se registró en otra cuenta"]], "SOLO_BANCO")}</select></div>
            <div class="field"><label for="df-nota">Observación</label><textarea id="df-nota" name="motivo" rows="2"></textarea></div>`,
            enviar: async (f) => { const r = await api("/diferencias", { mov: m.cod, tipo: f.tipo.value, motivo: f.motivo.value.trim() }); return `Diferencia ${r.cod} abierta. Resuélvela en la sección de diferencias.`; } });
        }
      };
      $$("[data-resdif]").forEach((b) => b.onclick = () => {
        const d = DB.diferencias.find((x) => x.cod === b.dataset.resdif);
        abrirDrawer({ titulo: `Resolver ${esc(d.cod)}`, sub: `${esc(d.tipo)} · ${esc(d.concepto || "")} · ${money(d.importe)}`, boton: "Resolver", cuerpo: `
          <div class="field"><label for="rd-forma">Cómo se resuelve<span class="req">*</span></label><select id="rd-forma" name="forma">${opciones([["REGISTRAR_OPERACION", "Registrar la operación en el ERP y conciliarla (p. ej., comisión o ITF)"], ["AJUSTE_SIN_OPERACION", "Cerrar sin registrar operación (error del banco ya corregido, etc.)"]], "REGISTRAR_OPERACION")}</select></div>
          <div class="field" id="rd-cat-w"><label for="rd-cat">Categoría</label><select id="rd-cat" name="categoria">${opciones([["Gastos bancarios", "Gastos bancarios"], ["Impuestos", "Impuestos"], ["Otros ingresos", "Otros ingresos"], ["Otros", "Otros"]], "Gastos bancarios")}</select></div>
          <div class="field"><label for="rd-mot">Sustento<span class="req">*</span></label><textarea id="rd-mot" name="motivo" rows="3"></textarea></div>`,
          alAbrir: (f) => { f.forma.onchange = () => { $("#rd-cat-w").hidden = f.forma.value !== "REGISTRAR_OPERACION"; }; },
          enviar: async (f) => { if (!validar(f, [["motivo", (v) => v.length >= 5, "Explica el sustento (mínimo 5 caracteres)."]])) return false;
            const r = await api(`/diferencias/${encodeURIComponent(d.cod)}/resolver`, { forma: f.forma.value, categoria: f.categoria.value, motivo: f.motivo.value.trim() });
            return r.op ? `Diferencia resuelta: se registró y concilió la operación ${r.op}.` : "Diferencia cerrada."; } });
      });
    }
    if (ruta === "m4/facturas") {
      if ($("#fac-nueva")) $("#fac-nueva").onclick = () => formFactura();
      $$("[data-sel-fac]").forEach((b) => b.onclick = () => { state.sel.factura = b.dataset.selFac; router(); });
      $$("[data-conciliar]").forEach((b) => b.onclick = () => { state.sel.factura = b.dataset.conciliar;
        ejecutar(b, () => api(`/facturas/${encodeURIComponent(b.dataset.conciliar)}/conciliar`, {}),
          (r) => r.estado === "Validada" ? `Factura validada: coincide con la orden y la recepción. Se generó la cuenta por pagar ${r.cxp}.` : `Factura observada: ${r.diferencias.length} diferencia(s). Revísalas y resuelve.`); });
      $$("[data-resolver]").forEach((b) => b.onclick = () => {
        const fac = DB.facturas.find((x) => x.cod === b.dataset.resolver); state.sel.factura = fac.cod;
        abrirDrawer({ titulo: `Resolver factura ${esc(fac.numero)}`, sub: esc(fac.proveedor), boton: "Registrar resolución", cuerpo: `
          <p class="alert alert-warn top">${ic("alert")}<span>${esc(fac.diferencias || "").replace(/\n/g, "<br>")}</span></p>
          <div class="field"><label for="rs-dec">Decisión<span class="req">*</span></label><select id="rs-dec" name="decision"><option value="rechazar">Rechazar: el proveedor debe emitir una factura corregida</option><option value="aceptar">Aceptar la diferencia y validar la factura</option></select></div>
          <div class="field"><label for="rs-mot">Sustento<span class="req">*</span></label><textarea id="rs-mot" name="motivo" rows="3" placeholder="Ej.: el proveedor aplicó un precio distinto al de la oferta vigente"></textarea></div>`,
          enviar: async (form) => { if (!validar(form, [["motivo", (v) => v.length >= 5, "Explica el sustento (mínimo 5 caracteres)."]])) return false;
            const aceptar = form.decision.value === "aceptar";
            const r = await api(`/facturas/${encodeURIComponent(fac.cod)}/resolver`, { aceptar, motivo: form.motivo.value.trim() });
            return aceptar ? `Factura validada; se generó la cuenta por pagar ${r.cxp}.` : "Factura rechazada. La orden vuelve a quedar disponible para facturar."; } });
      });
    }
    if (ruta === "m4/cxp") $$("[data-pagar]").forEach((b) => b.onclick = () => formPagoProveedor(b.dataset.pagar));
    if (ruta === "m4/movimientos") {
      $("#mov-nuevo").onclick = () => formMovimiento();
      $$("[data-movf]").forEach((b) => b.onclick = () => { state.sel.movFiltro = b.dataset.movf; router(); });
    }
    if (ruta === "m5/perfil") {
      const c = clienteSel();
      $("#pf-sel").onchange = (e) => { state.sel.cliente = e.target.value; router(); };
      $("#ver-datos").onclick = async () => {
        const r = await confirmar({ titulo: "Mostrar datos personales", texto: `Vas a ver el documento, correo y teléfono completos de ${c.nombre}. El acceso queda registrado.`, boton: "Mostrar", pedirMotivo: true });
        if (!r.ok) return;
        try {
          const d = await api(`/clientes/${encodeURIComponent(c.cod)}/datos`, { motivo: r.motivo });
          $("#pf-doc").textContent = d.doc; $("#pf-mail").textContent = d.correo || "—"; $("#pf-tel").textContent = d.tel || "—";
          toast("Acceso registrado en la auditoría. Los datos se ocultarán en 60 s.", "ok");
          setTimeout(() => { if ($("#pf-doc")) { $("#pf-doc").textContent = c.doc; $("#pf-mail").textContent = c.correo; $("#pf-tel").textContent = c.tel; } }, 60000);
        } catch (err) { toast(err.message, "err"); }
      };
      $$("[data-consent]").forEach((ch) => ch.onchange = () => ejecutar(null, () => api(`/clientes/${encodeURIComponent(c.cod)}/consentimiento`, { canal: ch.dataset.consent, acepta: ch.checked }),
        `Consentimiento ${ch.checked ? "otorgado" : "revocado"} · ${ch.dataset.consent}.`));
    }
    if (ruta === "m5/ticket") {
      $("#t-cli").onchange = (e) => { state.sel.cliente = e.target.value; router(); };
      $("#f-ticket").onsubmit = (e) => { e.preventDefault(); const f = e.target;
        if (!validar(f, [["asunto", (v) => v.length >= 5, "Escribe un asunto de al menos 5 caracteres."], ["descripcion", (v) => v.length >= 10, "Describe el problema (mínimo 10 caracteres)."]])) return;
        ejecutar(f.querySelector("button.btn-primary"), () => api("/tickets", { cod_cliente: f.cliente.value, pedido: f.pedido.value, canal: f.canal.value, prioridad: f.prioridad.value, asunto: f.asunto.value.trim(), descripcion: f.descripcion.value.trim() }),
          (r) => { state.sel.ticket = r.cod; return "Ticket " + r.cod + " registrado."; }, "#/m5/atencion"); };
    }
    if (ruta === "m5/atencion") {
      if ($("#tk-sel")) $("#tk-sel").onchange = (e) => { state.sel.ticket = e.target.value; router(); };
      if ($("#tk-asig")) $("#tk-asig").onchange = (e) => {
        const cod = $("#tk-sel").value; state.sel.ticket = cod;
        if (!e.target.value) { toast("Elige un responsable para asignar el ticket.", "err"); return; }
        ejecutar(e.target, () => api(`/tickets/${encodeURIComponent(cod)}/asignar`, { usuario: e.target.value }), "Ticket asignado.");
      };
      if ($("#f-aten")) $("#f-aten").onsubmit = (e) => { e.preventDefault(); const f = e.target; if (!validar(f, [["resp", (v) => v.length >= 5, "Escribe el comentario (mínimo 5 caracteres)."]])) return;
        state.sel.ticket = f.dataset.ticket;
        ejecutar(f.querySelector("button"), () => api(`/tickets/${encodeURIComponent(f.dataset.ticket)}/seguimiento`, { comentario: f.resp.value.trim(), estado: f.est.value }),
          { ABIERTO: "Ticket reabierto.", RESUELTO: "Ticket resuelto; la solución quedó registrada.", CERRADO: "Ticket cerrado." }[f.est.value] || "Seguimiento registrado."); };
    }
    if (ruta === "m5/tickets") {
      const f = $("#f-tkf");
      const aplicar = () => { state.sel.tkf = { q: f.q.value, estado: f.estado.value, prioridad: f.prioridad.value, asignado: f.asignado.value }; router(); setTimeout(() => { const q = $("#f-tkf [name=q]"); if (q && document.activeElement !== q && state.sel.tkfFoco) { q.focus(); q.setSelectionRange(q.value.length, q.value.length); } }, 0); };
      f.onsubmit = (e) => { e.preventDefault(); aplicar(); };
      f.estado.onchange = f.prioridad.onchange = f.asignado.onchange = aplicar;
      let t0; f.q.oninput = () => { clearTimeout(t0); state.sel.tkfFoco = true; t0 = setTimeout(aplicar, 300); };
    }
    if (ruta === "m5/campanias") {
      $("#cam-nueva").onclick = () => formCampania(null);
      $$("[data-sel-cam]").forEach((b) => b.onclick = () => { state.sel.campania = b.dataset.selCam; router(); });
      const k = (DB.campanias || []).find((x) => x.cod === state.sel.campania);
      if (k) {
        if ($("#cam-editar")) $("#cam-editar").onclick = () => formCampania(k);
        if ($("#cam-audiencia")) $("#cam-audiencia").onclick = () => formAudiencia(k);
        if ($("#cam-programar")) $("#cam-programar").onclick = (e) => ejecutar(e.target, () => api(`/campanias/${encodeURIComponent(k.cod)}/programar`, {}), "Campaña programada.");
        if ($("#cam-ejecutar")) $("#cam-ejecutar").onclick = async (e) => {
          const r = await confirmar({ titulo: "Ejecutar campaña", texto: `Se enviará el mensaje a ${k.envios.length} cliente(s) por ${k.canal}. En el prototipo el envío es simulado.`, boton: "Ejecutar" });
          if (r.ok) ejecutar(e.target, () => api(`/campanias/${encodeURIComponent(k.cod)}/ejecutar`, {}), (x) => `Campaña ejecutada: ${x.enviados} envío(s) registrados.`);
        };
        if ($("#cam-cancelar")) $("#cam-cancelar").onclick = async (e) => {
          const r = await confirmar({ titulo: "Cancelar campaña", texto: `La campaña ${k.nombre} no se enviará.`, boton: "Cancelar campaña", pedirMotivo: true });
          if (r.ok) ejecutar(e.target, () => api(`/campanias/${encodeURIComponent(k.cod)}/cancelar`, { motivo: r.motivo }), "Campaña cancelada.");
        };
      }
    }
    if (ruta === "m4/reembolsos") {
      $$("[data-gen-rmb]").forEach((b) => b.onclick = async () => {
        const c = DB.candidatosReembolso[+b.dataset.genRmb];
        const r = await confirmar({ titulo: "Generar reembolso", texto: `Se generará un reembolso pendiente de ${money(c.importe)} para ${c.cliente} (${c.origen === "DEVOLUCION" ? "devolución " + c.devolucion : "pedido cancelado " + c.pedido}).` });
        if (r.ok) ejecutar(b, () => api("/reembolsos", { pedido: c.pedido, origen: c.origen, devolucion: c.devolucion, importe: c.importe }), (x) => `Reembolso ${x.cod} generado. Registra el abono cuando se ejecute.`);
      });
      $$("[data-abonar]").forEach((b) => b.onclick = () => formAbono(DB.reembolsos.find((x) => x.cod === b.dataset.abonar)));
    }
    if (ruta === "m4/reportes") {
      $("#f-rep").onsubmit = async (e) => {
        e.preventDefault(); const f = e.target, b = $("#rp-gen");
        state.sel.repf = { tipo: f.tipo.value, desde: f.desde.value, hasta: f.hasta.value };
        b.disabled = true; b.innerHTML = `<span class="spinner" style="width:14px;height:14px;margin:0;border-width:2px"></span> Generando…`;
        $("#rp-out").innerHTML = `<section class="card"><div class="empty"><div class="spinner"></div>Procesando el reporte…</div></section>`;
        try { state.reporte = await api(`/reportes?tipo=${encodeURIComponent(f.tipo.value)}&desde=${f.desde.value}&hasta=${f.hasta.value}`); } catch (err) { toast(err.message, "err"); state.reporte = null; }
        router();
      };
      const r = state.reporte;
      if (r && $("#rp-csv")) {
        $("#rp-csv").onclick = () => descargar(`${r.titulo.replace(/\s+/g, "_").toLowerCase()}_${r.desde}_${r.hasta}.csv`,
          [r.columnas, ...r.filas, Array.from({ length: r.columnas.length }, (_, i) => i === 0 ? "Total" : i === r.totalCol ? r.total : "")]
            .map((row) => row.map((v) => { const s = String(v ?? ""); return /[",;\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; }).join(",")).join("\n"), "text/csv");
        $("#rp-pdf").onclick = () => window.print();
      }
    }
    if (ruta === "admin/permisos") $$("[data-guardar-rol]").forEach((b) => b.onclick = () => {
      const tr = b.closest("tr"), modulos = $$("input[type=checkbox]:checked", tr).map((x) => x.value);
      ejecutar(b, () => api("/permisos", { rol: tr.dataset.rol, modulos }), "Permisos actualizados. Se aplican en el próximo inicio de sesión de los usuarios del rol.");
    });
    if (ruta === "priv/centro") {
      const f = $("#f-aud");
      f.onsubmit = async (e) => {
        e.preventDefault(); const q = { texto: f.texto.value.trim(), modulo: f.modulo.value, usuario: f.usuario.value, desde: f.desde.value, hasta: f.hasta.value };
        state.sel.audf = q;
        try { state.auditoria = await api("/auditoria?" + new URLSearchParams(Object.entries(q).filter(([, v]) => v))); router(); } catch (err) { toast(err.message, "err"); }
      };
      if (!state.auditoria) f.requestSubmit();
      $("#au-csv").onclick = () => descargar("auditoria.csv", [["Fecha", "Usuario", "Módulo", "Acción", "Entidad", "Registro"], ...(state.auditoria || []).map((a) => [a.fecha, a.usuario, a.modulo, a.accion, a.entidad, a.id || ""])]
        .map((r) => r.map((v) => `"${String(v ?? "").replace(/"/g, '""')}"`).join(",")).join("\n"), "text/csv");
    }
    if (ruta.startsWith("ia/")) {
      if ($("#ia-recargar")) $("#ia-recargar").onclick = () => { state.ia = null; router(); };
      $$("[data-ia-ej]").forEach((b) => b.onclick = async () => {
        b.disabled = true; const t = b.textContent; b.textContent = "Procesando…";
        try { const r = await api("/ia/ejecutar", { funcion: b.dataset.iaEj }); toast(r.mensaje, "ok"); state.ia = null; await cargar(); router(); }
        catch (err) { toast(err.message, "err"); b.disabled = false; b.textContent = t; }
      });
      $$("[data-rev]").forEach((b) => b.onclick = async () => {
        const r = await confirmar({ titulo: b.dataset.dec === "ACEPTADA" ? "Aceptar resultado de IA" : "Descartar resultado de IA", texto: "La revisión queda registrada con tu usuario.", pedirMotivo: b.dataset.dec === "DESCARTADA" });
        if (!r.ok) return;
        try { await api(`/ia/resultados/${b.dataset.rev}/revisar`, { decision: b.dataset.dec, comentario: r.motivo || null }); toast("Revisión registrada.", "ok"); state.ia = null; router(); } catch (err) { toast(err.message, "err"); }
      });
      if ($("#f-chat")) {
        const log = $("#chat-log"); log.scrollTop = log.scrollHeight;
        $("#f-chat").q.focus();
        $("#f-chat").onsubmit = async (e) => {
          e.preventDefault(); const q = e.target.q.value.trim(); if (!q) return;
          state.chat = state.chat || []; state.chat.push({ yo: true, texto: q }); router();
          $("#chat-log").insertAdjacentHTML("beforeend", `<div class="msg bot"><span class="spinner" style="width:14px;height:14px;margin:0;border-width:2px;display:inline-block"></span></div>`);
          try { const r = await api("/ia/asistente", { pregunta: q }); state.chat.push({ texto: r.respuesta, fuentes: r.fuentes, datosAl: r.datosAl }); }
          catch (err) { state.chat.push({ texto: "No pude responder: " + err.message, fuentes: [] }); }
          router();
        };
      }
    }
  }

  /* ---------------- Sesión (RNF-040) ---------------- */
  function cerrarSesion(motivo) {
    api("/logout", {}).catch(() => {});
    state.user = null; state.sel = {}; location.hash = "#/login";
    if (typeof motivo === "string") setTimeout(() => toast(motivo), 50);
  }
  ["click", "keydown", "touchstart"].forEach((ev) => document.addEventListener(ev, () => { state.ultimaActividad = Date.now(); }, { passive: true }));
  setInterval(() => {
    if (!state.user) return;
    const resta = INACTIVIDAD_MS - (Date.now() - state.ultimaActividad);
    const bar = $("#session-bar");
    if (resta <= 0) cerrarSesion("La sesión se cerró por 30 minutos de inactividad.");
    else if (bar) bar.innerHTML = resta < 2 * 60 * 1000 ? `<div class="session-bar" role="alert">Tu sesión se cerrará en ${Math.ceil(resta / 1000)} s por inactividad.<button class="btn btn-outline" onclick="this.closest('.session-bar').remove()">Seguir trabajando</button></div>` : "";
  }, 1000);

  // Tecla Escape cierra el menú móvil
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && $("#sidebar.open")) $("#backdrop").click(); });

  window.addEventListener("hashchange", router);
  // Al abrir: si hay una sesión vigente (cookie), se cargan los datos; si no, se muestra el inicio de sesión
  $("#app").innerHTML = `<div class="loader"><div><div class="spinner"></div>Cargando Novatech ERP…</div></div>`;
  cargar().catch(() => { state.user = null; }).finally(router);
})();
