-- ERP Novatech · Prototipo: preparación para los bloques finales (solo aditivo)

-- 1. Permisos de acceso por módulo en la BD (RF-117), equivalentes a los que usaba el prototipo
INSERT INTO seguridad.permisos (cod_permiso, modulo, accion, descripcion) VALUES
 ('PER-M1', 'm1', 'Acceder al módulo', 'Pedidos y Ventas'), ('PER-M2', 'm2', 'Acceder al módulo', 'Inventario y Almacén'),
 ('PER-M3', 'm3', 'Acceder al módulo', 'Abastecimiento y Proveedores'), ('PER-M4', 'm4', 'Acceder al módulo', 'Finanzas y Pagos'),
 ('PER-M5', 'm5', 'Acceder al módulo', 'Clientes y CRM'), ('PER-ADM', 'admin', 'Acceder al módulo', 'Administración'),
 ('PER-PRIV', 'priv', 'Acceder al módulo', 'Privacidad y auditoría'), ('PER-IA', 'ia', 'Acceder al módulo', 'Inteligencia artificial')
ON CONFLICT DO NOTHING;
INSERT INTO seguridad.rol_permisos (cod_rol, cod_permiso)
SELECT r.cod_rol, p.cod_permiso FROM (VALUES
 ('ROL-ADM', 'PER-M1'), ('ROL-ADM', 'PER-M2'), ('ROL-ADM', 'PER-M3'), ('ROL-ADM', 'PER-M4'), ('ROL-ADM', 'PER-M5'), ('ROL-ADM', 'PER-ADM'), ('ROL-ADM', 'PER-PRIV'), ('ROL-ADM', 'PER-IA'),
 ('ROL-GER', 'PER-M1'), ('ROL-GER', 'PER-M2'), ('ROL-GER', 'PER-M3'), ('ROL-GER', 'PER-M4'), ('ROL-GER', 'PER-M5'), ('ROL-GER', 'PER-PRIV'), ('ROL-GER', 'PER-IA'),
 ('ROL-VEN', 'PER-M1'), ('ROL-VEN', 'PER-M5'), ('ROL-VEN', 'PER-IA'),
 ('ROL-ALM', 'PER-M2'), ('ROL-ALM', 'PER-M3'), ('ROL-ALM', 'PER-IA'),
 ('ROL-COM', 'PER-M3'), ('ROL-COM', 'PER-M2'), ('ROL-COM', 'PER-IA'),
 ('ROL-FIN', 'PER-M4'), ('ROL-FIN', 'PER-M1'), ('ROL-FIN', 'PER-IA'),
 ('ROL-CRM', 'PER-M5'), ('ROL-CRM', 'PER-PRIV'), ('ROL-CRM', 'PER-IA')
) v(rol, per) JOIN seguridad.roles r ON r.cod_rol = v.rol JOIN seguridad.permisos p ON p.cod_permiso = v.per
ON CONFLICT DO NOTHING;

-- 2. Esquema de IA: histórico de demostración y bitácora de resultados (RNF-064)
CREATE SCHEMA IF NOT EXISTS ia;
COMMENT ON SCHEMA ia IS 'Funciones de IA del prototipo: datos históricos de demostración y registro de resultados.';
CREATE TABLE IF NOT EXISTS ia.ventas_historicas (
  semana DATE NOT NULL, cod_producto VARCHAR(20) NOT NULL REFERENCES inventario.productos (cod_producto),
  cantidad INTEGER NOT NULL CHECK (cantidad >= 0), PRIMARY KEY (semana, cod_producto));
COMMENT ON TABLE ia.ventas_historicas IS 'Histórico semanal de unidades vendidas (DEMOSTRACIÓN) para entrenar los pronósticos base.';
CREATE TABLE IF NOT EXISTS ia.flujo_historico (
  semana DATE PRIMARY KEY, ingresos NUMERIC(12,2) NOT NULL, egresos NUMERIC(12,2) NOT NULL);
COMMENT ON TABLE ia.flujo_historico IS 'Histórico semanal de ingresos y egresos (DEMOSTRACIÓN) para el pronóstico financiero.';
CREATE TABLE IF NOT EXISTS ia.resultados (
  cod_resultado BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY, fecha TIMESTAMP NOT NULL DEFAULT now(),
  funcion VARCHAR(60) NOT NULL, modelo VARCHAR(40) NOT NULL, version VARCHAR(20) NOT NULL,
  entrada JSONB, salida JSONB, cod_usuario VARCHAR(20) REFERENCES seguridad.usuarios (cod_usuario),
  revision VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE' CHECK (revision IN ('PENDIENTE', 'ACEPTADA', 'DESCARTADA', 'INFORMATIVA')),
  comentario_revision TEXT, revisado_por VARCHAR(20) REFERENCES seguridad.usuarios (cod_usuario));
COMMENT ON TABLE ia.resultados IS 'Registro de cada resultado de IA con modelo, versión, datos de entrada y revisión humana (RNF-063, RNF-064).';

-- 16 semanas de ventas por producto: tendencia + estacionalidad + variación determinista
INSERT INTO ia.ventas_historicas (semana, cod_producto, cantidad)
SELECT (date_trunc('week', current_date) - (w || ' weeks')::interval)::date, p.cod,
       greatest(0, round(p.base * (1 + p.tend * (16 - w) / 16.0) * (1 + 0.25 * sin((16 - w) * 0.9 + p.fase)) + 2 * cos(w * 1.7 + p.fase)))::int
FROM generate_series(1, 16) w,
     (VALUES ('PRD-001', 24, 0.35, 0.3), ('PRD-002', 55, 0.10, 1.1), ('PRD-003', 11, 0.60, 2.0), ('PRD-004', 9, 0.20, 0.7), ('PRD-005', 4, -0.30, 1.5)) p(cod, base, tend, fase)
ON CONFLICT DO NOTHING;
INSERT INTO ia.flujo_historico (semana, ingresos, egresos)
SELECT (date_trunc('week', current_date) - (w || ' weeks')::interval)::date,
       round((9800 + 2600 * (16 - w) / 16.0 + 1400 * sin(w * 0.8))::numeric, 2),
       round((7600 + 1500 * (16 - w) / 16.0 + 1700 * cos(w * 0.6) + CASE WHEN w = 3 THEN 6900 ELSE 0 END)::numeric, 2)
FROM generate_series(1, 16) w
ON CONFLICT DO NOTHING;

-- 3. Permisos del rol de la API
GRANT USAGE ON SCHEMA ia TO erp_api;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA ia TO erp_api;
GRANT DELETE ON ventas.detalle_pedido, ventas.pedido_cupon, ventas.pedido_promocion, crm.campania_producto, crm.envios_campania, seguridad.rol_permisos, compras.lineas_compra TO erp_api;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA seguridad, ventas, inventario, compras, finanzas, crm TO erp_api;
