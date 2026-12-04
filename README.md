# EcoBarrio Circular — Sistema de Gestión de Economía Circular (V1.3)

Proyecto aplicado de Base de Datos Relacional desarrollado para la asignatura **ICIF2241 — Base de Datos** (Segundo Semestre 2026). Implementa el modelamiento normalizado (3FN/FNBC), restricciones declarativas, consultas analíticas avanzadas, automatización transaccional PL/SQL y control de acceso por roles (DCL) sobre **Oracle Database Express Edition (XE)** para la cooperativa comunitaria *EcoBarrio Circular* (Puente Alto, Región Metropolitana).

## Integrantes y Contexto Académico

| Campo | Detalle |
| :--- | :--- |
| **Estudiantes** | Vicente Sánchez · Franco Puga |
| **Asignatura** | ICIF2241 — Base de Datos |
| **Docente Responsable** | Sebastián Cabezas |
| **Motor de Base de Datos** | Oracle Database 21c Express Edition (XE) / Oracle Live SQL |
| **Esquema / Servicio** | `ecobarrio_db` sobre `XEPDB1` (Conexión: `EcoBarrio_Circular`) |

---

## Arquitectura Técnica del Modelo (V1.3)

* **15 Tablas en Tercera Forma Normal (3FN):** Estructuradas en 4 módulos funcionales (*Actores y Red Territorial*, *Catálogo Técnico y Campañas*, *Recepción, Libro Mayor y Auditoría*, y *Comercialización Industrial*).
* **17 Llaves Foráneas (FK):** 14 obligatorias (`NOT NULL`) y 3 opcionales por semántica de negocio (`centro_acopio.id_centro_superior`, `entrega.id_campania` y `movimiento_puntos.id_movimiento_origen`), incluyendo jerarquía territorial autorreferencial de 3 niveles (`Sede Central -> Centro Zonal -> Punto Limpio`).
* **29 Restricciones `CHECK` Explícitas:** Validación de dominios, saldos no negativos (`saldo_puntos >= 0`), umbrales de auditoría (`peso_detectado_kg > 50`), factores multiplicadores (`factor_puntos >= 1.00`), borrado lógico estandarizado (`activo IN (0, 1)`) y estructura semiestructurada (`ficha_tecnica IS JSON`).
* **68 Registros Verificados:** 61 registros base cargados en orden topológico + 7 registros generados automáticamente por las pruebas transaccionales PL/SQL.
* **5 Consultas Analíticas (DQL):** Jerarquía recursiva (`START WITH / CONNECT BY`), extracción JSON (`JSON_VALUE`), conciliación contable de libro mayor, trazabilidad de entregas y campañas sobre 7 tablas, y valorización de ingresos comerciales por despacho.
* **Automatización PL/SQL:**
  * `trg_acreditar_puntos_entrega`: Trigger `AFTER INSERT` que calcula puntos según material y campaña vigente, registra el asiento inmutable en `movimiento_puntos` y actualiza `socio.saldo_puntos`.
  * `trg_auditoria_peso_entrega`: `COMPOUND TRIGGER` de dos fases (`AFTER EACH ROW` + `AFTER STATEMENT`) que evita el error `ORA-04091` (tabla mutante) y genera alertas automáticas en `auditoria_entrega` cuando una entrega supera los `50 kg`.
  * `sp_registrar_entrega_material`: Procedimiento almacenado transaccional con validaciones de negocio (`RAISE_APPLICATION_ERROR`) y control `COMMIT / ROLLBACK`.
* **Seguridad DCL (60 Privilegios en 3 Roles):** Segregación de funciones entre `rol_ecobarrio_admin`, `rol_ecobarrio_monitor` y `rol_ecobarrio_auditor` (incluyendo privilegio granular a nivel de columna `UPDATE (estado) ON auditoria_entrega`).

---

## Guía Rápida de Despliegue y Ejecución

### Opción A: Oracle Database XE (SQL Developer)

1. Conectarse como usuario `SYSTEM` sobre el servicio `XEPDB1` y aprovisionar el esquema dedicado:
   ```sql
   ALTER SESSION SET CONTAINER = XEPDB1;

   CREATE USER ecobarrio_db IDENTIFIED BY EcoBarrio2026
   DEFAULT TABLESPACE USERS
   TEMPORARY TABLESPACE TEMP
   QUOTA UNLIMITED ON USERS;

   GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE,
         CREATE TRIGGER, CREATE PROCEDURE, CREATE ROLE TO ecobarrio_db;
