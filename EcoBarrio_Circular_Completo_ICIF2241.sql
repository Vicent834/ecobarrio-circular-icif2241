-- ============================================================================
-- PROYECTO: EcoBarrio Circular - Evaluacion Final ICIF2241
-- AUTORES: Vicente Sanchez · Franco Puga
-- MOTOR: Oracle Database Express Edition (XE 21c) / Oracle Live SQL
-- ESQUEMA RECOMENDADO: ecobarrio_db (Servicio XEPDB1)
-- ARQUITECTURA: V1.3 (15 Tablas | 17 FKs | 29 CHECK | 61+7 DML | 5 DQL | PL/SQL | DCL)
-- ============================================================================
-- NOTA DE APROVISIONAMIENTO (Ejecutar una sola vez como SYSTEM en XEPDB1):
--   ALTER SESSION SET CONTAINER = XEPDB1;
--   CREATE USER ecobarrio_db IDENTIFIED BY EcoBarrio2026
--     DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP QUOTA UNLIMITED ON USERS;
--   GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE,
--         CREATE TRIGGER, CREATE PROCEDURE, CREATE ROLE TO ecobarrio_db;
-- ============================================================================

-- ----------------------------------------------------------------------------
-- PARTE 1: DEFINICION DE ESTRUCTURAS (DDL)
-- ----------------------------------------------------------------------------

-- 1. TIPO_SOCIO
CREATE TABLE tipo_socio (
    id_tipo_socio NUMBER(10)    NOT NULL,
    nombre        VARCHAR2(100) NOT NULL,
    activo        NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_tipo_socio PRIMARY KEY (id_tipo_socio),
    CONSTRAINT uq_tipo_socio_nombre UNIQUE (nombre),
    CONSTRAINT ck_tipo_socio_activo CHECK (activo IN (0, 1))
);

-- 2. SOCIO
CREATE TABLE socio (
    id_socio            NUMBER(10)    NOT NULL,
    id_tipo_socio       NUMBER(10)    NOT NULL,
    rut                 VARCHAR2(15)  NOT NULL,
    nombre_razon_social VARCHAR2(150) NOT NULL,
    correo              VARCHAR2(150) NOT NULL,
    telefono            VARCHAR2(25),
    direccion           VARCHAR2(250),
    saldo_puntos        NUMBER(12,2)  DEFAULT 0 NOT NULL,
    activo              NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_socio PRIMARY KEY (id_socio),
    CONSTRAINT fk_socio_tipo_socio FOREIGN KEY (id_tipo_socio) REFERENCES tipo_socio (id_tipo_socio),
    CONSTRAINT uq_socio_rut UNIQUE (rut),
    CONSTRAINT uq_socio_correo UNIQUE (correo),
    CONSTRAINT ck_socio_saldo CHECK (saldo_puntos >= 0),
    CONSTRAINT ck_socio_activo CHECK (activo IN (0, 1))
);

-- 3. MONITOR
CREATE TABLE monitor (
    id_monitor NUMBER(10)    NOT NULL,
    nombre     VARCHAR2(150) NOT NULL,
    activo     NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_monitor PRIMARY KEY (id_monitor),
    CONSTRAINT ck_monitor_activo CHECK (activo IN (0, 1))
);

-- 4. TIPO_CENTRO
CREATE TABLE tipo_centro (
    id_tipo_centro NUMBER(10)    NOT NULL,
    nombre         VARCHAR2(100) NOT NULL,
    nivel          NUMBER(1)     NOT NULL,
    activo         NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_tipo_centro PRIMARY KEY (id_tipo_centro),
    CONSTRAINT uq_tipo_centro_nombre UNIQUE (nombre),
    CONSTRAINT ck_tipo_centro_nivel CHECK (nivel IN (1, 2, 3)),
    CONSTRAINT ck_tipo_centro_activo CHECK (activo IN (0, 1))
);

-- 5. CENTRO_ACOPIO (Jerarquia autorreferencial de 3 niveles)
CREATE TABLE centro_acopio (
    id_centro          NUMBER(10)    NOT NULL,
    id_tipo_centro     NUMBER(10)    NOT NULL,
    id_centro_superior NUMBER(10)    NULL,
    nombre             VARCHAR2(150) NOT NULL,
    direccion          VARCHAR2(250) NOT NULL,
    activo             NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_centro_acopio PRIMARY KEY (id_centro),
    CONSTRAINT fk_centro_tipo_centro FOREIGN KEY (id_tipo_centro) REFERENCES tipo_centro (id_tipo_centro),
    CONSTRAINT fk_centro_superior FOREIGN KEY (id_centro_superior) REFERENCES centro_acopio (id_centro),
    CONSTRAINT ck_centro_acopio_activo CHECK (activo IN (0, 1))
);

-- 6. CATEGORIA_MATERIAL
CREATE TABLE categoria_material (
    id_categoria NUMBER(10)    NOT NULL,
    nombre       VARCHAR2(100) NOT NULL,
    activo       NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_categoria_material PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categoria_nombre UNIQUE (nombre),
    CONSTRAINT ck_categoria_activo CHECK (activo IN (0, 1))
);

-- 7. MATERIAL (Almacenamiento semiestructurado JSON en CLOB)
CREATE TABLE material (
    id_material   NUMBER(10)    NOT NULL,
    id_categoria  NUMBER(10)    NOT NULL,
    nombre        VARCHAR2(150) NOT NULL,
    puntos_kg     NUMBER(10,2)  NOT NULL,
    precio_ref_kg NUMBER(10,2)  NOT NULL,
    ficha_tecnica CLOB          NOT NULL,
    activo        NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_material PRIMARY KEY (id_material),
    CONSTRAINT fk_material_categoria FOREIGN KEY (id_categoria) REFERENCES categoria_material (id_categoria),
    CONSTRAINT uq_material_nombre UNIQUE (nombre),
    CONSTRAINT ck_material_puntos CHECK (puntos_kg > 0),
    CONSTRAINT ck_material_precio CHECK (precio_ref_kg >= 0),
    CONSTRAINT ck_material_json CHECK (ficha_tecnica IS JSON),
    CONSTRAINT ck_material_activo CHECK (activo IN (0, 1))
);

-- 8. CAMPANIA_EMERGENCIA
CREATE TABLE campania_emergencia (
    id_campania   NUMBER(10)    NOT NULL,
    nombre        VARCHAR2(150) NOT NULL,
    motivo        VARCHAR2(300) NOT NULL,
    fecha_inicio  DATE          NOT NULL,
    fecha_fin     DATE          NOT NULL,
    factor_puntos NUMBER(5,2)   DEFAULT 1.00 NOT NULL,
    activo        NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_campania_emergencia PRIMARY KEY (id_campania),
    CONSTRAINT ck_campania_fechas CHECK (fecha_fin >= fecha_inicio),
    CONSTRAINT ck_campania_factor CHECK (factor_puntos >= 1.00),
    CONSTRAINT ck_campania_activo CHECK (activo IN (0, 1))
);

-- 9. ENTREGA
CREATE TABLE entrega (
    id_entrega    NUMBER(10) NOT NULL,
    id_socio      NUMBER(10) NOT NULL,
    id_monitor    NUMBER(10) NOT NULL,
    id_centro     NUMBER(10) NOT NULL,
    id_campania   NUMBER(10) NULL,
    fecha_entrega TIMESTAMP  DEFAULT CURRENT_TIMESTAMP NOT NULL,
    activo        NUMBER(1)  DEFAULT 1 NOT NULL,
    CONSTRAINT pk_entrega PRIMARY KEY (id_entrega),
    CONSTRAINT fk_entrega_socio FOREIGN KEY (id_socio) REFERENCES socio (id_socio),
    CONSTRAINT fk_entrega_monitor FOREIGN KEY (id_monitor) REFERENCES monitor (id_monitor),
    CONSTRAINT fk_entrega_centro FOREIGN KEY (id_centro) REFERENCES centro_acopio (id_centro),
    CONSTRAINT fk_entrega_campania FOREIGN KEY (id_campania) REFERENCES campania_emergencia (id_campania),
    CONSTRAINT ck_entrega_activo CHECK (activo IN (0, 1))
);

-- 10. DETALLE_ENTREGA
CREATE TABLE detalle_entrega (
    id_detalle_entrega NUMBER(10)   NOT NULL,
    id_entrega         NUMBER(10)   NOT NULL,
    id_material        NUMBER(10)   NOT NULL,
    peso_kg            NUMBER(10,2) NOT NULL,
    activo             NUMBER(1)    DEFAULT 1 NOT NULL,
    CONSTRAINT pk_detalle_entrega PRIMARY KEY (id_detalle_entrega),
    CONSTRAINT fk_det_entrega_entrega FOREIGN KEY (id_entrega) REFERENCES entrega (id_entrega),
    CONSTRAINT fk_det_entrega_material FOREIGN KEY (id_material) REFERENCES material (id_material),
    CONSTRAINT ck_det_entrega_peso CHECK (peso_kg > 0),
    CONSTRAINT ck_det_entrega_activo CHECK (activo IN (0, 1))
);

-- 11. MOVIMIENTO_PUNTOS (Libro mayor contable autorreferencial)
CREATE TABLE movimiento_puntos (
    id_movimiento        NUMBER(10)    NOT NULL,
    id_detalle_entrega   NUMBER(10)    NOT NULL,
    id_movimiento_origen NUMBER(10)    NULL,
    tipo_movimiento      VARCHAR2(20)  NOT NULL,
    puntos_kg_aplicados  NUMBER(10,2)  NOT NULL,
    puntos_calculados    NUMBER(12,2)  NOT NULL,
    fecha_acreditacion   TIMESTAMP     DEFAULT CURRENT_TIMESTAMP NOT NULL,
    observacion          VARCHAR2(250),
    activo               NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_movimiento_puntos PRIMARY KEY (id_movimiento),
    CONSTRAINT fk_mov_puntos_detalle FOREIGN KEY (id_detalle_entrega) REFERENCES detalle_entrega (id_detalle_entrega),
    CONSTRAINT fk_mov_puntos_origen FOREIGN KEY (id_movimiento_origen) REFERENCES movimiento_puntos (id_movimiento),
    CONSTRAINT ck_mov_puntos_tipo CHECK (tipo_movimiento IN ('ACREDITACION', 'AJUSTE', 'REVERSA')),
    CONSTRAINT ck_mov_puntos_kg_aplic CHECK (puntos_kg_aplicados > 0),
    CONSTRAINT ck_mov_puntos_activo CHECK (activo IN (0, 1))
);

-- 12. AUDITORIA_ENTREGA
CREATE TABLE auditoria_entrega (
    id_auditoria      NUMBER(10)   NOT NULL,
    id_entrega        NUMBER(10)   NOT NULL,
    fecha_alerta      TIMESTAMP    DEFAULT CURRENT_TIMESTAMP NOT NULL,
    peso_detectado_kg NUMBER(10,2) NOT NULL,
    estado            VARCHAR2(20) DEFAULT 'PENDIENTE' NOT NULL,
    activo            NUMBER(1)    DEFAULT 1 NOT NULL,
    CONSTRAINT pk_auditoria_entrega PRIMARY KEY (id_auditoria),
    CONSTRAINT fk_auditoria_entrega FOREIGN KEY (id_entrega) REFERENCES entrega (id_entrega),
    CONSTRAINT ck_auditoria_peso CHECK (peso_detectado_kg > 50),
    CONSTRAINT ck_auditoria_estado CHECK (estado IN ('PENDIENTE', 'APROBADA', 'RECHAZADA')),
    CONSTRAINT ck_auditoria_activo CHECK (activo IN (0, 1))
);

-- 13. PLANTA_RECICLADORA
CREATE TABLE planta_recicladora (
    id_planta NUMBER(10)    NOT NULL,
    nombre    VARCHAR2(150) NOT NULL,
    direccion VARCHAR2(250) NOT NULL,
    activo    NUMBER(1)     DEFAULT 1 NOT NULL,
    CONSTRAINT pk_planta_recicladora PRIMARY KEY (id_planta),
    CONSTRAINT ck_planta_activo CHECK (activo IN (0, 1))
);

-- 14. ORDEN_DESPACHO
CREATE TABLE orden_despacho (
    id_orden     NUMBER(10) NOT NULL,
    id_planta    NUMBER(10) NOT NULL,
    id_centro    NUMBER(10) NOT NULL,
    fecha_retiro TIMESTAMP  DEFAULT CURRENT_TIMESTAMP NOT NULL,
    activo       NUMBER(1)  DEFAULT 1 NOT NULL,
    CONSTRAINT pk_orden_despacho PRIMARY KEY (id_orden),
    CONSTRAINT fk_orden_desp_planta FOREIGN KEY (id_planta) REFERENCES planta_recicladora (id_planta),
    CONSTRAINT fk_orden_desp_centro FOREIGN KEY (id_centro) REFERENCES centro_acopio (id_centro),
    CONSTRAINT ck_orden_desp_activo CHECK (activo IN (0, 1))
);

-- 15. DETALLE_DESPACHO
CREATE TABLE detalle_despacho (
    id_detalle_despacho NUMBER(10)   NOT NULL,
    id_orden            NUMBER(10)   NOT NULL,
    id_material         NUMBER(10)   NOT NULL,
    peso_kg             NUMBER(10,2) NOT NULL,
    precio_kg           NUMBER(10,2) NOT NULL,
    activo              NUMBER(1)    DEFAULT 1 NOT NULL,
    CONSTRAINT pk_detalle_despacho PRIMARY KEY (id_detalle_despacho),
    CONSTRAINT fk_det_desp_orden FOREIGN KEY (id_orden) REFERENCES orden_despacho (id_orden),
    CONSTRAINT fk_det_desp_material FOREIGN KEY (id_material) REFERENCES material (id_material),
    CONSTRAINT ck_det_desp_peso CHECK (peso_kg > 0),
    CONSTRAINT ck_det_desp_precio CHECK (precio_kg > 0),
    CONSTRAINT ck_det_desp_activo CHECK (activo IN (0, 1))
);

-- ----------------------------------------------------------------------------
-- PARTE 2: POBLACION CONTROLADA DE DATOS (DML - 61 REGISTROS)
-- ----------------------------------------------------------------------------

-- 1. TIPO_SOCIO (3 filas)
INSERT INTO tipo_socio (id_tipo_socio, nombre, activo) VALUES (1, 'Vecino Particular', 1);
INSERT INTO tipo_socio (id_tipo_socio, nombre, activo) VALUES (2, 'Junta de Vecinos', 1);
INSERT INTO tipo_socio (id_tipo_socio, nombre, activo) VALUES (3, 'Comercio Local', 1);

-- 2. SOCIO (5 filas)
INSERT INTO socio (id_socio, id_tipo_socio, rut, nombre_razon_social, correo, telefono, direccion, saldo_puntos, activo)
VALUES (1, 1, '16.482.910-3', 'Camila Rojas Soto', 'camila.rojas@correo.cl', '+56981234501', 'Av. Concha y Toro 1420, Puente Alto', 355.00, 1);

INSERT INTO socio (id_socio, id_tipo_socio, rut, nombre_razon_social, correo, telefono, direccion, saldo_puntos, activo)
VALUES (2, 1, '18.234.567-8', 'Matías González Pérez', 'matias.gonzalez@correo.cl', '+56981234502', 'Calle Eyzaguirre 540, Puente Alto', 270.00, 1);

INSERT INTO socio (id_socio, id_tipo_socio, rut, nombre_razon_social, correo, telefono, direccion, saldo_puntos, activo)
VALUES (3, 2, '65.120.340-9', 'Junta de Vecinos Villa El Sol', 'jjvv.elsol@correo.cl', '+56981234503', 'Pasaje Los Aromos 210, Puente Alto', 526.00, 1);

INSERT INTO socio (id_socio, id_tipo_socio, rut, nombre_razon_social, correo, telefono, direccion, saldo_puntos, activo)
VALUES (4, 3, '76.543.210-K', 'Minimarket Don Pedro SpA', 'contacto@minimarketdonpedro.cl', '+56981234504', 'Av. Gabriela Oriente 3100, Puente Alto', 700.00, 1);

INSERT INTO socio (id_socio, id_tipo_socio, rut, nombre_razon_social, correo, telefono, direccion, saldo_puntos, activo)
VALUES (5, 1, '14.987.654-2', 'Elena Muñoz Vargas', 'elena.munoz@correo.cl', '+56981234505', 'Calle Balmaceda 890, Puente Alto', 0.00, 0);

-- 3. MONITOR (3 filas)
INSERT INTO monitor (id_monitor, nombre, activo) VALUES (1, 'Diego Fernández Silva', 1);
INSERT INTO monitor (id_monitor, nombre, activo) VALUES (2, 'Valeria Castro Morales', 1);
INSERT INTO monitor (id_monitor, nombre, activo) VALUES (3, 'Sebastián Araya Díaz', 1);

-- 4. TIPO_CENTRO (3 filas)
INSERT INTO tipo_centro (id_tipo_centro, nombre, nivel, activo) VALUES (1, 'Sede Central', 1, 1);
INSERT INTO tipo_centro (id_tipo_centro, nombre, nivel, activo) VALUES (2, 'Centro Zonal', 2, 1);
INSERT INTO tipo_centro (id_tipo_centro, nombre, nivel, activo) VALUES (3, 'Punto Limpio', 3, 1);

-- 5. CENTRO_ACOPIO (5 filas)
INSERT INTO centro_acopio (id_centro, id_tipo_centro, id_centro_superior, nombre, direccion, activo)
VALUES (1, 1, NULL, 'Sede Central EcoBarrio Sur', 'Av. Vicuña Mackenna 4800, Puente Alto', 1);

INSERT INTO centro_acopio (id_centro, id_tipo_centro, id_centro_superior, nombre, direccion, activo)
VALUES (2, 2, 1, 'Centro Zonal Las Vizcachas', 'Camino El Volcán 06500, Puente Alto', 1);

INSERT INTO centro_acopio (id_centro, id_tipo_centro, id_centro_superior, nombre, direccion, activo)
VALUES (3, 2, 1, 'Centro Zonal Bajos de Mena', 'Av. Juanita 1250, Puente Alto', 1);

INSERT INTO centro_acopio (id_centro, id_tipo_centro, id_centro_superior, nombre, direccion, activo)
VALUES (4, 3, 2, 'Punto Limpio Plaza Puente Alto', 'Manuel Rodríguez 150, Puente Alto', 1);

INSERT INTO centro_acopio (id_centro, id_tipo_centro, id_centro_superior, nombre, direccion, activo)
VALUES (5, 3, 3, 'Punto Limpio Parque El Sol', 'Av. Eyzaguirre 2410, Puente Alto', 1);

-- 6. CATEGORIA_MATERIAL (4 filas)
INSERT INTO categoria_material (id_categoria, nombre, activo) VALUES (1, 'Plásticos', 1);
INSERT INTO categoria_material (id_categoria, nombre, activo) VALUES (2, 'Papel y Cartón', 1);
INSERT INTO categoria_material (id_categoria, nombre, activo) VALUES (3, 'Vidrio', 1);
INSERT INTO categoria_material (id_categoria, nombre, activo) VALUES (4, 'Metales', 1);

-- 7. MATERIAL (5 filas con JSON)
INSERT INTO material (id_material, id_categoria, nombre, puntos_kg, precio_ref_kg, ficha_tecnica, activo)
VALUES (1, 1, 'Botella PET Transparente', 15.00, 320.00,
        '{"codigo_resina":"PET-1","limpieza_requerida":true,"humedad_max_pct":5,"compactable":true}', 1);

INSERT INTO material (id_material, id_categoria, nombre, puntos_kg, precio_ref_kg, ficha_tecnica, activo)
VALUES (2, 1, 'Polietileno Alta Densidad HDPE', 18.00, 410.00,
        '{"codigo_resina":"HDPE-2","limpieza_requerida":true,"humedad_max_pct":5,"compactable":true}', 1);

INSERT INTO material (id_material, id_categoria, nombre, puntos_kg, precio_ref_kg, ficha_tecnica, activo)
VALUES (3, 2, 'Cartón Corrugado Limpio', 10.00, 180.00,
        '{"codigo_resina":"PAP-20","limpieza_requerida":true,"humedad_max_pct":12,"compactable":true}', 1);

INSERT INTO material (id_material, id_categoria, nombre, puntos_kg, precio_ref_kg, ficha_tecnica, activo)
VALUES (4, 3, 'Vidrio Envase Transparente', 8.00, 120.00,
        '{"codigo_resina":"GL-70","limpieza_requerida":true,"humedad_max_pct":3,"compactable":false}', 1);

INSERT INTO material (id_material, id_categoria, nombre, puntos_kg, precio_ref_kg, ficha_tecnica, activo)
VALUES (5, 4, 'Latas de Aluminio', 25.00, 950.00,
        '{"codigo_resina":"ALU-41","limpieza_requerida":false,"humedad_max_pct":2,"compactable":true}', 1);

-- 8. CAMPANIA_EMERGENCIA (2 filas)
INSERT INTO campania_emergencia (id_campania, nombre, motivo, fecha_inicio, fecha_fin, factor_puntos, activo)
VALUES (1, 'Operativo Post-Temporal Primavera', 'Recolección extraordinaria de cartón y plásticos tras sistema frontal',
        TO_DATE('2026-11-01', 'YYYY-MM-DD'), TO_DATE('2026-11-15', 'YYYY-MM-DD'), 1.50, 1);

INSERT INTO campania_emergencia (id_campania, nombre, motivo, fecha_inicio, fecha_fin, factor_puntos, activo)
VALUES (2, 'Semana Barrial Cero Aluminio', 'Incentivo doble por recuperación de latas de aluminio en puntos limpios',
        TO_DATE('2026-11-16', 'YYYY-MM-DD'), TO_DATE('2026-11-30', 'YYYY-MM-DD'), 2.00, 1);

-- 9. ENTREGA (5 filas)
INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
VALUES (1, 1, 1, 4, NULL, TO_TIMESTAMP('2026-11-05 10:15:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
VALUES (2, 2, 2, 5, 1, TO_TIMESTAMP('2026-11-10 15:30:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
VALUES (3, 3, 1, 2, NULL, TO_TIMESTAMP('2026-11-12 11:00:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
VALUES (4, 4, 3, 4, 2, TO_TIMESTAMP('2026-11-20 17:05:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
VALUES (5, 1, 2, 5, NULL, TO_TIMESTAMP('2026-11-25 09:40:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

-- 10. DETALLE_ENTREGA (7 filas)
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (1, 1, 1, 12.00, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (2, 1, 3, 8.50, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (3, 2, 2, 10.00, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (4, 3, 3, 35.00, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (5, 3, 4, 22.00, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (6, 4, 5, 14.00, 1);
INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo) VALUES (7, 5, 1, 6.00, 1);

-- 11. MOVIMIENTO_PUNTOS (8 filas)
INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (1, 1, NULL, 'ACREDITACION', 15.00, 180.00, TO_TIMESTAMP('2026-11-05 10:20:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación estándar PET entrega #1', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (2, 2, NULL, 'ACREDITACION', 10.00, 85.00, TO_TIMESTAMP('2026-11-05 10:20:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación estándar Cartón entrega #1', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (3, 3, NULL, 'ACREDITACION', 27.00, 270.00, TO_TIMESTAMP('2026-11-10 15:35:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación HDPE con campaña x1.50', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (4, 4, NULL, 'ACREDITACION', 10.00, 350.00, TO_TIMESTAMP('2026-11-12 11:05:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación Cartón entrega masiva #3', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (5, 5, NULL, 'ACREDITACION', 8.00, 176.00, TO_TIMESTAMP('2026-11-12 11:05:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación Vidrio entrega masiva #3', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (6, 6, NULL, 'ACREDITACION', 50.00, 700.00, TO_TIMESTAMP('2026-11-20 17:10:00', 'YYYY-MM-DD HH24:MI:SS'), 'Acreditación Aluminio con campaña x2.00', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (7, 7, NULL, 'ACREDITACION', 15.00, 150.00, TO_TIMESTAMP('2026-11-25 09:45:00', 'YYYY-MM-DD HH24:MI:SS'), 'Registro inicial digitado por 10 kg', 1);

INSERT INTO movimiento_puntos (id_movimiento, id_detalle_entrega, id_movimiento_origen, tipo_movimiento, puntos_kg_aplicados, puntos_calculados, fecha_acreditacion, observacion, activo)
VALUES (8, 7, 7, 'AJUSTE', 15.00, -60.00, TO_TIMESTAMP('2026-11-25 10:00:00', 'YYYY-MM-DD HH24:MI:SS'), 'Ajuste por corrección de pesaje real a 6 kg (-4 kg)', 1);

-- 12. AUDITORIA_ENTREGA (1 fila)
INSERT INTO auditoria_entrega (id_auditoria, id_entrega, fecha_alerta, peso_detectado_kg, estado, activo)
VALUES (1, 3, TO_TIMESTAMP('2026-11-12 11:06:00', 'YYYY-MM-DD HH24:MI:SS'), 57.00, 'APROBADA', 1);

-- 13. PLANTA_RECICLADORA (3 filas)
INSERT INTO planta_recicladora (id_planta, nombre, direccion, activo)
VALUES (1, 'Planta Recuperadora Andina S.A.', 'Av. Santa Rosa 9850, La Pintana', 1);

INSERT INTO planta_recicladora (id_planta, nombre, direccion, activo)
VALUES (2, 'Cristalerías y Envases del Sur Ltda.', 'Camino Lonquén 11400, Maipú', 1);

INSERT INTO planta_recicladora (id_planta, nombre, direccion, activo)
VALUES (3, 'Fundición Metales Verdes SpA', 'Av. Américo Vespucio 01200, Quilicura', 1);

-- 14. ORDEN_DESPACHO (3 filas)
INSERT INTO orden_despacho (id_orden, id_planta, id_centro, fecha_retiro, activo)
VALUES (1, 1, 1, TO_TIMESTAMP('2026-11-15 08:30:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO orden_despacho (id_orden, id_planta, id_centro, fecha_retiro, activo)
VALUES (2, 2, 2, TO_TIMESTAMP('2026-11-18 14:00:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

INSERT INTO orden_despacho (id_orden, id_planta, id_centro, fecha_retiro, activo)
VALUES (3, 3, 1, TO_TIMESTAMP('2026-11-26 11:20:00', 'YYYY-MM-DD HH24:MI:SS'), 1);

-- 15. DETALLE_DESPACHO (4 filas)
INSERT INTO detalle_despacho (id_detalle_despacho, id_orden, id_material, peso_kg, precio_kg, activo)
VALUES (1, 1, 1, 120.00, 330.00, 1);

INSERT INTO detalle_despacho (id_detalle_despacho, id_orden, id_material, peso_kg, precio_kg, activo)
VALUES (2, 1, 3, 250.00, 185.00, 1);

INSERT INTO detalle_despacho (id_detalle_despacho, id_orden, id_material, peso_kg, precio_kg, activo)
VALUES (3, 2, 4, 180.00, 125.00, 1);

INSERT INTO detalle_despacho (id_detalle_despacho, id_orden, id_material, peso_kg, precio_kg, activo)
VALUES (4, 3, 5, 85.00, 980.00, 1);

COMMIT;

-- ----------------------------------------------------------------------------
-- PARTE 3: CONSULTAS ANALITICAS AVANZADAS (DQL)
-- ----------------------------------------------------------------------------

-- Consulta 1: Jerarquia operativa recursiva de 3 niveles (START WITH / CONNECT BY)
SELECT
    LPAD(' ', (LEVEL - 1) * 4, ' ') || c.nombre AS jerarquia_centro,
    tc.nombre AS tipo_centro,
    tc.nivel,
    SYS_CONNECT_BY_PATH(c.nombre, ' -> ') AS ruta_operativa
FROM centro_acopio c
JOIN tipo_centro tc ON c.id_tipo_centro = tc.id_tipo_centro
WHERE c.activo = 1
START WITH c.id_centro_superior IS NULL
CONNECT BY PRIOR c.id_centro = c.id_centro_superior
ORDER SIBLINGS BY c.nombre;

-- Consulta 2: Explotacion semiestructurada JSON_VALUE de materiales compactables
SELECT
    cm.nombre AS categoria,
    m.nombre AS material,
    m.puntos_kg,
    m.precio_ref_kg,
    JSON_VALUE(m.ficha_tecnica, '$.codigo_resina') AS codigo_resina,
    TO_NUMBER(JSON_VALUE(m.ficha_tecnica, '$.humedad_max_pct')) AS humedad_max_pct,
    CASE JSON_VALUE(m.ficha_tecnica, '$.compactable')
        WHEN 'true' THEN 'Sí'
        ELSE 'No'
    END AS es_compactable
FROM material m
JOIN categoria_material cm ON m.id_categoria = cm.id_categoria
WHERE m.activo = 1
  AND JSON_VALUE(m.ficha_tecnica, '$.compactable') = 'true'
ORDER BY m.puntos_kg DESC;

-- Consulta 3: Conciliacion contable de saldos vs. movimientos (5 tablas)
SELECT
    s.rut,
    s.nombre_razon_social AS socio,
    ts.nombre AS tipo_socio,
    s.saldo_puntos AS saldo_en_ficha,
    NVL(SUM(mp.puntos_calculados), 0) AS saldo_calculado_movimientos,
    (s.saldo_puntos - NVL(SUM(mp.puntos_calculados), 0)) AS diferencia_auditoria
FROM socio s
JOIN tipo_socio ts ON s.id_tipo_socio = ts.id_tipo_socio
LEFT JOIN entrega e ON s.id_socio = e.id_socio AND e.activo = 1
LEFT JOIN detalle_entrega de ON e.id_entrega = de.id_entrega AND de.activo = 1
LEFT JOIN movimiento_puntos mp ON de.id_detalle_entrega = mp.id_detalle_entrega AND mp.activo = 1
WHERE s.activo = 1
GROUP BY s.rut, s.nombre_razon_social, ts.nombre, s.saldo_puntos
ORDER BY s.saldo_puntos DESC;

-- Consulta 4: Trazabilidad integral (7 tablas), campanias y alertas > 50 kg
SELECT
    e.id_entrega,
    TO_CHAR(e.fecha_entrega, 'YYYY-MM-DD HH24:MI') AS fecha_hora,
    s.nombre_razon_social AS socio,
    ca.nombre AS centro_recepcion,
    m.nombre AS monitor_responsable,
    NVL(ce.nombre, 'Recepción Estándar') AS campania,
    NVL(ce.factor_puntos, 1.00) AS factor_aplicado,
    SUM(de.peso_kg) AS peso_total_kg,
    NVL(ae.estado, 'SIN ALERTA') AS estado_auditoria
FROM entrega e
JOIN socio s ON e.id_socio = s.id_socio
JOIN centro_acopio ca ON e.id_centro = ca.id_centro
JOIN monitor m ON e.id_monitor = m.id_monitor
JOIN detalle_entrega de ON e.id_entrega = de.id_entrega
LEFT JOIN campania_emergencia ce ON e.id_campania = ce.id_campania
LEFT JOIN auditoria_entrega ae ON e.id_entrega = ae.id_entrega
WHERE e.activo = 1
GROUP BY e.id_entrega, e.fecha_entrega, s.nombre_razon_social, ca.nombre,
         m.nombre, ce.nombre, ce.factor_puntos, ae.estado
ORDER BY e.id_entrega;

-- Consulta 5: Ingresos comerciales por despacho hacia plantas recicladoras
SELECT
    pr.nombre AS planta_recicladora,
    ca.nombre AS centro_despacho,
    mat.nombre AS material_vendido,
    SUM(dd.peso_kg) AS total_kg_despachados,
    ROUND(AVG(dd.precio_kg), 2) AS precio_promedio_kg,
    SUM(dd.peso_kg * dd.precio_kg) AS ingreso_total_clp
FROM orden_despacho od
JOIN planta_recicladora pr ON od.id_planta = pr.id_planta
JOIN centro_acopio ca ON od.id_centro = ca.id_centro
JOIN detalle_despacho dd ON od.id_orden = dd.id_orden
JOIN material mat ON dd.id_material = mat.id_material
WHERE od.activo = 1
  AND dd.activo = 1
GROUP BY pr.nombre, ca.nombre, mat.nombre
ORDER BY ingreso_total_clp DESC;

-- ----------------------------------------------------------------------------
-- PARTE 4: AUTOMATIZACION TRANSACCIONAL PL/SQL (SECUENCIAS, TRIGGERS, SP)
-- ----------------------------------------------------------------------------

CREATE SEQUENCE seq_entrega START WITH 6 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_detalle_entrega START WITH 8 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_movimiento_puntos START WITH 9 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_auditoria_entrega START WITH 2 INCREMENT BY 1 NOCACHE;

CREATE OR REPLACE TRIGGER trg_acreditar_puntos_entrega
AFTER INSERT ON detalle_entrega
FOR EACH ROW
WHEN (NEW.activo = 1)
DECLARE
    v_id_socio          entrega.id_socio%TYPE;
    v_id_campania       entrega.id_campania%TYPE;
    v_fecha_entrega     entrega.fecha_entrega%TYPE;
    v_puntos_base       material.puntos_kg%TYPE;
    v_nombre_material   material.nombre%TYPE;
    v_factor            campania_emergencia.factor_puntos%TYPE := 1.00;
    v_puntos_aplicados  NUMBER(10,2);
    v_puntos_totales    NUMBER(12,2);
BEGIN
    SELECT puntos_kg, nombre
      INTO v_puntos_base, v_nombre_material
      FROM material
     WHERE id_material = :NEW.id_material;

    SELECT id_socio, id_campania, fecha_entrega
      INTO v_id_socio, v_id_campania, v_fecha_entrega
      FROM entrega
     WHERE id_entrega = :NEW.id_entrega;

    IF v_id_campania IS NOT NULL THEN
        SELECT NVL(MAX(factor_puntos), 1.00)
          INTO v_factor
          FROM campania_emergencia
         WHERE id_campania = v_id_campania
           AND activo = 1
           AND TRUNC(v_fecha_entrega) BETWEEN fecha_inicio AND fecha_fin;
    END IF;

    v_puntos_aplicados := ROUND(v_puntos_base * v_factor, 2);
    v_puntos_totales   := ROUND(:NEW.peso_kg * v_puntos_aplicados, 2);

    INSERT INTO movimiento_puntos (
        id_movimiento, id_detalle_entrega, id_movimiento_origen,
        tipo_movimiento, puntos_kg_aplicados, puntos_calculados,
        fecha_acreditacion, observacion, activo
    ) VALUES (
        seq_movimiento_puntos.NEXTVAL, :NEW.id_detalle_entrega, NULL,
        'ACREDITACION', v_puntos_aplicados, v_puntos_totales,
        CURRENT_TIMESTAMP,
        'Acreditación automática (' || v_nombre_material || ', factor x' || TO_CHAR(v_factor, 'FM90.00') || ')',
        1
    );

    UPDATE socio
       SET saldo_puntos = saldo_puntos + v_puntos_totales
     WHERE id_socio = v_id_socio;
END trg_acreditar_puntos_entrega;
/

CREATE OR REPLACE TRIGGER trg_auditoria_peso_entrega
FOR INSERT OR UPDATE OF peso_kg, activo ON detalle_entrega
COMPOUND TRIGGER
    TYPE t_entrega_ids IS TABLE OF entrega.id_entrega%TYPE INDEX BY PLS_INTEGER;
    v_ids t_entrega_ids;
    v_idx PLS_INTEGER := 0;

    AFTER EACH ROW IS
    BEGIN
        v_idx := v_idx + 1;
        v_ids(v_idx) := :NEW.id_entrega;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_peso_total NUMBER(10,2);
        v_existe     NUMBER;
    BEGIN
        FOR i IN 1 .. v_idx LOOP
            SELECT NVL(SUM(peso_kg), 0)
              INTO v_peso_total
              FROM detalle_entrega
             WHERE id_entrega = v_ids(i)
               AND activo = 1;

            IF v_peso_total > 50 THEN
                SELECT COUNT(*)
                  INTO v_existe
                  FROM auditoria_entrega
                 WHERE id_entrega = v_ids(i)
                   AND activo = 1;

                IF v_existe = 0 THEN
                    INSERT INTO auditoria_entrega (
                        id_auditoria, id_entrega, fecha_alerta,
                        peso_detectado_kg, estado, activo
                    ) VALUES (
                        seq_auditoria_entrega.NEXTVAL, v_ids(i), CURRENT_TIMESTAMP,
                        v_peso_total, 'PENDIENTE', 1
                    );
                ELSE
                    UPDATE auditoria_entrega
                       SET peso_detectado_kg = v_peso_total,
                           fecha_alerta = CURRENT_TIMESTAMP
                     WHERE id_entrega = v_ids(i)
                       AND activo = 1;
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_auditoria_peso_entrega;
/

CREATE OR REPLACE PROCEDURE sp_registrar_entrega_material (
    p_id_socio      IN entrega.id_socio%TYPE,
    p_id_monitor    IN entrega.id_monitor%TYPE,
    p_id_centro     IN entrega.id_centro%TYPE,
    p_id_campania   IN entrega.id_campania%TYPE DEFAULT NULL,
    p_id_material   IN detalle_entrega.id_material%TYPE,
    p_peso_kg       IN detalle_entrega.peso_kg%TYPE,
    p_fecha_entrega IN entrega.fecha_entrega%TYPE DEFAULT CURRENT_TIMESTAMP
) AS
    v_val_socio     NUMBER;
    v_val_monitor   NUMBER;
    v_val_centro    NUMBER;
    v_val_material  NUMBER;
    v_val_campania  NUMBER;
    v_id_entrega    entrega.id_entrega%TYPE;
BEGIN
    IF p_peso_kg IS NULL OR p_peso_kg <= 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'El peso entregado debe ser mayor a 0 kg.');
    END IF;

    SELECT COUNT(*) INTO v_val_socio FROM socio WHERE id_socio = p_id_socio AND activo = 1;
    IF v_val_socio = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'El socio indicado no existe o se encuentra inactivo.');
    END IF;

    SELECT COUNT(*) INTO v_val_monitor FROM monitor WHERE id_monitor = p_id_monitor AND activo = 1;
    IF v_val_monitor = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'El monitor indicado no existe o está inactivo.');
    END IF;

    SELECT COUNT(*) INTO v_val_centro FROM centro_acopio WHERE id_centro = p_id_centro AND activo = 1;
    IF v_val_centro = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'El centro de acopio no existe o está inactivo.');
    END IF;

    SELECT COUNT(*) INTO v_val_material FROM material WHERE id_material = p_id_material AND activo = 1;
    IF v_val_material = 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'El material seleccionado no existe o está inactivo.');
    END IF;

    IF p_id_campania IS NOT NULL THEN
        SELECT COUNT(*) INTO v_val_campania
          FROM campania_emergencia
         WHERE id_campania = p_id_campania
           AND activo = 1
           AND TRUNC(p_fecha_entrega) BETWEEN fecha_inicio AND fecha_fin;
        IF v_val_campania = 0 THEN
            RAISE_APPLICATION_ERROR(-20006, 'La campaña de emergencia no está vigente para la fecha de entrega.');
        END IF;
    END IF;

    v_id_entrega := seq_entrega.NEXTVAL;

    INSERT INTO entrega (id_entrega, id_socio, id_monitor, id_centro, id_campania, fecha_entrega, activo)
    VALUES (v_id_entrega, p_id_socio, p_id_monitor, p_id_centro, p_id_campania, p_fecha_entrega, 1);

    INSERT INTO detalle_entrega (id_detalle_entrega, id_entrega, id_material, peso_kg, activo)
    VALUES (seq_detalle_entrega.NEXTVAL, v_id_entrega, p_id_material, p_peso_kg, 1);

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_registrar_entrega_material;
/

-- Pruebas de ejecucion PL/SQL
BEGIN
    sp_registrar_entrega_material(2, 1, 4, 2, 5, 4.00, TO_TIMESTAMP('2026-11-28 11:30:00', 'YYYY-MM-DD HH24:MI:SS'));
    sp_registrar_entrega_material(4, 2, 2, NULL, 3, 62.00, TO_TIMESTAMP('2026-11-29 16:00:00', 'YYYY-MM-DD HH24:MI:SS'));
END;
/

-- ----------------------------------------------------------------------------
-- PARTE 5: CONTROL DE ACCESO Y ROLES DE SEGURIDAD (DCL - 60 PRIVILEGIOS)
-- ----------------------------------------------------------------------------

CREATE ROLE rol_ecobarrio_admin;
CREATE ROLE rol_ecobarrio_monitor;
CREATE ROLE rol_ecobarrio_auditor;

GRANT SELECT, INSERT, UPDATE, DELETE ON tipo_socio TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON socio TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON monitor TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON tipo_centro TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON centro_acopio TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON categoria_material TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON material TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON campania_emergencia TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON planta_recicladora TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON orden_despacho TO rol_ecobarrio_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON detalle_despacho TO rol_ecobarrio_admin;
GRANT EXECUTE ON sp_registrar_entrega_material TO rol_ecobarrio_admin;

GRANT SELECT ON socio TO rol_ecobarrio_monitor;
GRANT SELECT ON centro_acopio TO rol_ecobarrio_monitor;
GRANT SELECT ON material TO rol_ecobarrio_monitor;
GRANT SELECT ON campania_emergencia TO rol_ecobarrio_monitor;
GRANT SELECT, INSERT ON entrega TO rol_ecobarrio_monitor;
GRANT SELECT, INSERT ON detalle_entrega TO rol_ecobarrio_monitor;
GRANT EXECUTE ON sp_registrar_entrega_material TO rol_ecobarrio_monitor;

GRANT SELECT ON socio TO rol_ecobarrio_auditor;
GRANT SELECT ON entrega TO rol_ecobarrio_auditor;
GRANT SELECT ON detalle_entrega TO rol_ecobarrio_auditor;
GRANT SELECT ON movimiento_puntos TO rol_ecobarrio_auditor;
GRANT SELECT, UPDATE (estado) ON auditoria_entrega TO rol_ecobarrio_auditor;
