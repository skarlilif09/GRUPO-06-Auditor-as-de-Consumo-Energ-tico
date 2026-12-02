CREATE DATABASE AuditoriaEnergetica;
GO
USE AuditoriaEnergetica;
GO
CREATE TABLE dbo.usuario (
  id_usuario INT IDENTITY(1,1) CONSTRAINT PK_usuario PRIMARY KEY CLUSTERED,
  nombre VARCHAR(120) NOT NULL,
  email VARCHAR(120) NOT NULL CONSTRAINT UQ_usuario_email UNIQUE,
  contrasena VARCHAR(255) NOT NULL,  -- se guarda solo el hash
  rol VARCHAR(40) NOT NULL CONSTRAINT CK_usuario_rol
      CHECK (rol IN ('Administrador','Responsable de auditoría','Directivo')),
  estado BIT NOT NULL DEFAULT 1
);
CREATE TABLE dbo.colegio (
  id_colegio INT IDENTITY(1,1) CONSTRAINT PK_colegio PRIMARY KEY CLUSTERED,
  nombre VARCHAR(150) NOT NULL,
  direccion VARCHAR(200) NOT NULL,
  telefono VARCHAR(20) NULL,
  nivel VARCHAR(60) NULL,
  responsable VARCHAR(120) NOT NULL,
  estado VARCHAR(20) NOT NULL DEFAULT 'Activo'
      CONSTRAINT CK_colegio_estado CHECK (estado IN ('Activo','Inactivo'))
);
CREATE TABLE dbo.area (
  id_area INT IDENTITY(1,1) CONSTRAINT PK_area PRIMARY KEY CLUSTERED,
  id_colegio INT NOT NULL CONSTRAINT FK_area_colegio REFERENCES dbo.colegio,
  nombre VARCHAR(100) NOT NULL,
  descripcion VARCHAR(MAX) NULL,
  CONSTRAINT UQ_area_nombre UNIQUE (id_colegio, nombre)
);
CREATE TABLE dbo.equipo_electrico (
  id_equipo INT IDENTITY(1,1) CONSTRAINT PK_equipo PRIMARY KEY CLUSTERED,
  id_area INT NOT NULL CONSTRAINT FK_equipo_area REFERENCES dbo.area,
  nombre VARCHAR(120) NOT NULL,
  tipo VARCHAR(60) NULL,
  potencia_w DECIMAL(10,2) NULL CONSTRAINT CK_equipo_potencia CHECK (potencia_w > 0),
  cantidad INT NULL CONSTRAINT CK_equipo_cantidad CHECK (cantidad >= 1),
  horas_uso DECIMAL(4,2) NULL CONSTRAINT CK_equipo_horas CHECK (horas_uso BETWEEN 0 AND 24),
  estado VARCHAR(20) NOT NULL DEFAULT 'Activo'
      CONSTRAINT CK_equipo_estado CHECK (estado IN ('Activo','Retirado')),
  datos_completos AS (CAST(CASE WHEN potencia_w IS NULL OR cantidad IS NULL
      OR horas_uso IS NULL THEN 0 ELSE 1 END AS BIT)) PERSISTED
);
CREATE TABLE dbo.periodo (
  id_periodo INT IDENTITY(1,1) CONSTRAINT PK_periodo PRIMARY KEY CLUSTERED,
  fecha_inicio DATE NOT NULL,
  fecha_fin DATE NOT NULL,
  descripcion VARCHAR(150) NULL,
  dias_lectivos INT NULL,
  CONSTRAINT CK_periodo_fechas CHECK (fecha_fin >= fecha_inicio),
  CONSTRAINT CK_periodo_lectivos CHECK (dias_lectivos IS NULL OR
      (dias_lectivos > 0 AND dias_lectivos <= DATEDIFF(DAY, fecha_inicio, fecha_fin) + 1))
);
CREATE TABLE dbo.auditoria (
  id_auditoria INT IDENTITY(1,1) CONSTRAINT PK_auditoria PRIMARY KEY CLUSTERED,
  id_colegio INT NOT NULL CONSTRAINT FK_auditoria_colegio REFERENCES dbo.colegio,
  id_usuario INT NOT NULL CONSTRAINT FK_auditoria_usuario REFERENCES dbo.usuario,
  id_periodo INT NOT NULL CONSTRAINT FK_auditoria_periodo REFERENCES dbo.periodo
      CONSTRAINT UQ_auditoria_periodo UNIQUE,
  observaciones VARCHAR(MAX) NULL,
  estado VARCHAR(20) NOT NULL DEFAULT 'Abierta'
      CONSTRAINT CK_auditoria_estado CHECK (estado IN ('Abierta','Cerrada'))
);
CREATE TABLE dbo.medicion (
  id_medicion INT IDENTITY(1,1) CONSTRAINT PK_medicion PRIMARY KEY CLUSTERED,
  id_auditoria INT NOT NULL CONSTRAINT FK_medicion_auditoria REFERENCES dbo.auditoria,
  id_equipo INT NULL CONSTRAINT FK_medicion_equipo REFERENCES dbo.equipo_electrico,
  fecha DATETIME2(0) NOT NULL,
  consumo DECIMAL(12,3) NOT NULL CONSTRAINT CK_medicion_consumo CHECK (consumo >= 0),
  unidad VARCHAR(10) NOT NULL DEFAULT 'kWh' CONSTRAINT CK_medicion_unidad CHECK (unidad = 'kWh'),
  tipo_fuente VARCHAR(40) NOT NULL CONSTRAINT CK_medicion_fuente
      CHECK (tipo_fuente IN ('Medidor','Recibo'))
);
CREATE TABLE dbo.consumo (
  id_consumo INT IDENTITY(1,1) CONSTRAINT PK_consumo PRIMARY KEY CLUSTERED,
  id_auditoria INT NOT NULL CONSTRAINT FK_consumo_auditoria REFERENCES dbo.auditoria,
  id_area INT NULL CONSTRAINT FK_consumo_area REFERENCES dbo.area,
  id_equipo INT NULL CONSTRAINT FK_consumo_equipo REFERENCES dbo.equipo_electrico,
  mes INT NULL CONSTRAINT CK_consumo_mes CHECK (mes BETWEEN 1 AND 12),
  anio INT NULL,
  valor_kwh DECIMAL(12,3) NOT NULL CONSTRAINT CK_consumo_valor CHECK (valor_kwh >= 0),
  desviacion_kwh DECIMAL(12,3) NULL,
  es_parcial BIT NOT NULL DEFAULT 0
);
CREATE TABLE dbo.recomendacion (
  id_recomendacion INT IDENTITY(1,1) CONSTRAINT PK_recomendacion PRIMARY KEY CLUSTERED,
  id_auditoria INT NOT NULL CONSTRAINT FK_recomendacion_auditoria REFERENCES dbo.auditoria,
  id_area INT NULL CONSTRAINT FK_recomendacion_area REFERENCES dbo.area,
  id_equipo INT NULL CONSTRAINT FK_recomendacion_equipo REFERENCES dbo.equipo_electrico,
  descripcion VARCHAR(MAX) NOT NULL,
  impacto VARCHAR(15) NOT NULL CONSTRAINT CK_recomendacion_impacto
      CHECK (impacto IN ('Alto','Medio','Bajo')),
  ahorro_estimado_kwh DECIMAL(12,3) NOT NULL CHECK (ahorro_estimado_kwh >= 0),
  costo_estimado DECIMAL(12,2) NOT NULL CHECK (costo_estimado >= 0)
);
CREATE TABLE dbo.seguimiento_recomendacion (
  id_seguimiento INT IDENTITY(1,1) CONSTRAINT PK_seguimiento PRIMARY KEY CLUSTERED,
  id_recomendacion INT NOT NULL CONSTRAINT FK_seguimiento_recomendacion
      REFERENCES dbo.recomendacion,
  id_usuario INT NOT NULL CONSTRAINT FK_seguimiento_usuario REFERENCES dbo.usuario,
  fecha_seguimiento DATE NOT NULL,
  estado VARCHAR(20) NOT NULL CONSTRAINT CK_seguimiento_estado
      CHECK (estado IN ('Pendiente','En proceso','Atendida')),
  resultado VARCHAR(MAX) NULL,
  CONSTRAINT CK_seguimiento_resultado CHECK
      (estado <> 'Atendida' OR LEN(LTRIM(ISNULL(resultado,''))) > 0)
);
CREATE TABLE dbo.reporte (
  id_reporte INT IDENTITY(1,1) CONSTRAINT PK_reporte PRIMARY KEY CLUSTERED,
  id_auditoria INT NOT NULL CONSTRAINT FK_reporte_auditoria REFERENCES dbo.auditoria,
  fecha_generacion DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  tipo VARCHAR(50) NOT NULL CHECK (tipo IN ('Consumo','Auditoría','Recomendaciones')),
  archivo_url VARCHAR(255) NOT NULL
);
GO
-- Las llaves primarias ya crean un índice CLUSTERED en cada tabla.
-- UQ_area_nombre ya indexa area(id_colegio, nombre).
CREATE NONCLUSTERED INDEX IX_equipo_area
  ON dbo.equipo_electrico (id_area) INCLUDE (potencia_w, cantidad, horas_uso, estado);
CREATE NONCLUSTERED INDEX IX_auditoria_colegio
  ON dbo.auditoria (id_colegio, id_periodo);
CREATE NONCLUSTERED INDEX IX_medicion_auditoria
  ON dbo.medicion (id_auditoria, fecha) INCLUDE (consumo, tipo_fuente, id_equipo);
CREATE NONCLUSTERED INDEX IX_consumo_auditoria
  ON dbo.consumo (id_auditoria, id_area, id_equipo) INCLUDE (valor_kwh, desviacion_kwh);
CREATE NONCLUSTERED INDEX IX_seguimiento_ultimo
  ON dbo.seguimiento_recomendacion (id_recomendacion, fecha_seguimiento DESC)
  INCLUDE (estado, id_usuario);
GO
CREATE TRIGGER dbo.trg_auditoria_proteger ON dbo.auditoria
AFTER UPDATE, DELETE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM deleted WHERE estado = 'Cerrada')
    THROW 50001, 'La auditoría está cerrada y es de solo lectura', 1;
  IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id_auditoria = i.id_auditoria
             WHERE i.id_colegio <> d.id_colegio)
    THROW 50002, 'No se puede cambiar el colegio de una auditoría', 1;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN dbo.periodo p ON p.id_periodo = i.id_periodo
             JOIN dbo.medicion m ON m.id_auditoria = i.id_auditoria
             WHERE CAST(m.fecha AS DATE) NOT BETWEEN p.fecha_inicio AND p.fecha_fin)
    THROW 50003, 'Hay mediciones fuera del periodo', 1;
END;
GO
CREATE TRIGGER dbo.trg_periodo_proteger ON dbo.periodo
AFTER UPDATE, DELETE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM deleted d JOIN dbo.auditoria a ON a.id_periodo = d.id_periodo
             WHERE a.estado = 'Cerrada')
    THROW 50001, 'La auditoría está cerrada y es de solo lectura', 1;
  IF EXISTS (SELECT 1 FROM inserted p
             JOIN dbo.auditoria a ON a.id_periodo = p.id_periodo
             JOIN dbo.medicion m ON m.id_auditoria = a.id_auditoria
             WHERE CAST(m.fecha AS DATE) NOT BETWEEN p.fecha_inicio AND p.fecha_fin)
    THROW 50003, 'Hay mediciones fuera del periodo', 1;
END;
GO
CREATE TRIGGER dbo.trg_medicion_validar ON dbo.medicion
AFTER INSERT, UPDATE, DELETE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM dbo.auditoria a
             WHERE a.estado = 'Cerrada' AND a.id_auditoria IN
               (SELECT id_auditoria FROM inserted UNION SELECT id_auditoria FROM deleted))
    THROW 50001, 'La auditoría está cerrada y es de solo lectura', 1;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN dbo.auditoria a ON a.id_auditoria = i.id_auditoria
             JOIN dbo.equipo_electrico e ON e.id_equipo = i.id_equipo
             JOIN dbo.area ar ON ar.id_area = e.id_area
             WHERE ar.id_colegio <> a.id_colegio)
    THROW 50004, 'El equipo no pertenece al colegio auditado', 1;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN dbo.auditoria a ON a.id_auditoria = i.id_auditoria
             JOIN dbo.periodo p ON p.id_periodo = a.id_periodo
             WHERE CAST(i.fecha AS DATE) NOT BETWEEN p.fecha_inicio AND p.fecha_fin)
    THROW 50003, 'La medición está fuera del periodo de la auditoría', 1;
END;
GO
CREATE TRIGGER dbo.trg_consumo_validar ON dbo.consumo
AFTER INSERT, UPDATE, DELETE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM dbo.auditoria a
             WHERE a.estado = 'Cerrada' AND a.id_auditoria IN
               (SELECT id_auditoria FROM inserted UNION SELECT id_auditoria FROM deleted))
    THROW 50001, 'La auditoría está cerrada y es de solo lectura', 1;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN dbo.auditoria a ON a.id_auditoria = i.id_auditoria
             LEFT JOIN dbo.area ar ON ar.id_area = i.id_area
             LEFT JOIN dbo.equipo_electrico e ON e.id_equipo = i.id_equipo
             LEFT JOIN dbo.area ae ON ae.id_area = e.id_area
             WHERE ar.id_colegio <> a.id_colegio OR ae.id_colegio <> a.id_colegio)
    THROW 50004, 'El área o equipo no pertenece al colegio auditado', 1;
END;
GO
CREATE TRIGGER dbo.trg_recomendacion_validar ON dbo.recomendacion
AFTER INSERT, UPDATE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN dbo.auditoria a ON a.id_auditoria = i.id_auditoria
             LEFT JOIN dbo.area ar ON ar.id_area = i.id_area
             LEFT JOIN dbo.equipo_electrico e ON e.id_equipo = i.id_equipo
             LEFT JOIN dbo.area ae ON ae.id_area = e.id_area
             WHERE ar.id_colegio <> a.id_colegio OR ae.id_colegio <> a.id_colegio
                OR (i.id_area IS NOT NULL AND e.id_area <> i.id_area))
    THROW 50004, 'El área o equipo no corresponde a la auditoría', 1;
END;
GO
CREATE TRIGGER dbo.trg_area_colegio ON dbo.area
AFTER UPDATE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.id_area = i.id_area
             WHERE i.id_colegio <> d.id_colegio)
    THROW 50005, 'Un área no puede cambiar de colegio', 1;
END;
GO
CREATE TRIGGER dbo.trg_equipo_colegio ON dbo.equipo_electrico
AFTER UPDATE AS
BEGIN
  SET NOCOUNT ON;
  IF EXISTS (SELECT 1 FROM inserted i
             JOIN deleted d ON d.id_equipo = i.id_equipo
             JOIN dbo.area nueva ON nueva.id_area = i.id_area
             JOIN dbo.area anterior ON anterior.id_area = d.id_area
             WHERE nueva.id_colegio <> anterior.id_colegio)
    THROW 50005, 'Un equipo no puede pasar a otro colegio', 1;
END;
GO
CREATE PROCEDURE dbo.sp_calcular_consumo @id_auditoria INT AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;
  DECLARE @colegio INT, @estado VARCHAR(20), @dias INT,
          @parcial BIT = 0, @estimado DECIMAL(12,3), @medido DECIMAL(12,3);
  BEGIN TRANSACTION;
  SELECT @colegio = a.id_colegio, @estado = a.estado,
         @dias = DATEDIFF(DAY, p.fecha_inicio, p.fecha_fin) + 1
  FROM dbo.auditoria a WITH (UPDLOCK)
  JOIN dbo.periodo p ON p.id_periodo = a.id_periodo
  WHERE a.id_auditoria = @id_auditoria;
  IF @colegio IS NULL THROW 50010, 'La auditoría no existe', 1;
  IF @estado = 'Cerrada' THROW 50001, 'La auditoría está cerrada y es de solo lectura', 1;

  IF EXISTS (SELECT 1 FROM dbo.equipo_electrico e
             JOIN dbo.area ar ON ar.id_area = e.id_area
             WHERE ar.id_colegio = @colegio AND e.estado = 'Activo' AND e.datos_completos = 0)
    SET @parcial = 1;

  -- Los registros mensuales manuales (con mes) se conservan.
  DELETE FROM dbo.consumo WHERE id_auditoria = @id_auditoria AND mes IS NULL;

  INSERT INTO dbo.consumo (id_auditoria, id_area, id_equipo, valor_kwh, es_parcial)
  SELECT @id_auditoria, e.id_area, e.id_equipo,
         e.potencia_w * e.cantidad * e.horas_uso * @dias / 1000.0, 0
  FROM dbo.equipo_electrico e
  JOIN dbo.area ar ON ar.id_area = e.id_area
  WHERE ar.id_colegio = @colegio AND e.estado = 'Activo' AND e.datos_completos = 1;

  INSERT INTO dbo.consumo (id_auditoria, id_area, valor_kwh, es_parcial)
  SELECT @id_auditoria, c.id_area, SUM(c.valor_kwh),
         CASE WHEN EXISTS (SELECT 1 FROM dbo.equipo_electrico e
                           WHERE e.id_area = c.id_area AND e.estado = 'Activo'
                             AND e.datos_completos = 0) THEN 1 ELSE 0 END
  FROM dbo.consumo c
  WHERE c.id_auditoria = @id_auditoria AND c.mes IS NULL AND c.id_equipo IS NOT NULL
  GROUP BY c.id_area;

  SELECT @estimado = ISNULL(SUM(valor_kwh), 0) FROM dbo.consumo
  WHERE id_auditoria = @id_auditoria AND mes IS NULL AND id_equipo IS NOT NULL;

  -- Medición general: se usa el medidor; si no hay, el recibo (no se suman ambos).
  SELECT @medido = COALESCE(
           SUM(CASE WHEN tipo_fuente = 'Medidor' THEN consumo END),
           SUM(CASE WHEN tipo_fuente = 'Recibo' THEN consumo END))
  FROM dbo.medicion
  WHERE id_auditoria = @id_auditoria AND id_equipo IS NULL;

  INSERT INTO dbo.consumo (id_auditoria, valor_kwh, desviacion_kwh, es_parcial)
  VALUES (@id_auditoria, @estimado, @medido - @estimado, @parcial);
  COMMIT TRANSACTION;

  SELECT @estimado AS estimado_kwh, @medido AS medido_kwh,
         @medido - @estimado AS desviacion_kwh,
         CASE WHEN @medido IS NULL THEN 'Sin medición general'
              WHEN @medido = 0 THEN 'No comparable (medido = 0)'
              WHEN ABS(@medido - @estimado) * 100.0 / NULLIF(@medido, 0) > 10
                   THEN 'Desvío crítico'
              ELSE 'Conciliado' END AS resultado,
         @parcial AS es_parcial;
END;
GO
CREATE PROCEDURE dbo.sp_cerrar_auditoria @id_auditoria INT AS
BEGIN
  SET NOCOUNT ON;
  UPDATE dbo.auditoria SET estado = 'Cerrada'
  WHERE id_auditoria = @id_auditoria AND estado = 'Abierta';
  IF @@ROWCOUNT = 0 THROW 50011, 'La auditoría no existe o ya está cerrada', 1;
END;
GO
CREATE PROCEDURE dbo.sp_retirar_equipo @id_equipo INT AS
BEGIN
  SET NOCOUNT ON;
  UPDATE dbo.equipo_electrico SET estado = 'Retirado' WHERE id_equipo = @id_equipo;
END;
GO
CREATE VIEW dbo.vw_recomendaciones_pendientes AS
SELECT a.id_colegio, r.id_auditoria, r.id_recomendacion, r.descripcion, r.impacto,
       ISNULL(s.estado, 'Pendiente') AS estado,
       u.nombre AS responsable, s.fecha_seguimiento
FROM dbo.recomendacion r
JOIN dbo.auditoria a ON a.id_auditoria = r.id_auditoria
OUTER APPLY (SELECT TOP (1) x.estado, x.id_usuario, x.fecha_seguimiento
             FROM dbo.seguimiento_recomendacion x
             WHERE x.id_recomendacion = r.id_recomendacion
             ORDER BY x.fecha_seguimiento DESC, x.id_seguimiento DESC) s
LEFT JOIN dbo.usuario u ON u.id_usuario = s.id_usuario
WHERE ISNULL(s.estado, 'Pendiente') <> 'Atendida';
GO
CREATE VIEW dbo.vw_resumen_auditoria AS
SELECT a.id_auditoria, a.id_colegio, p.fecha_inicio, p.fecha_fin,
       DATEDIFF(DAY, p.fecha_inicio, p.fecha_fin) + 1 AS dias_calendario,
       p.dias_lectivos,
       c.valor_kwh AS estimado_kwh,
       c.valor_kwh + c.desviacion_kwh AS medido_kwh,
       c.desviacion_kwh,
       c.desviacion_kwh * 100.0 / NULLIF(c.valor_kwh + c.desviacion_kwh, 0) AS desviacion_pct,
       (c.valor_kwh + c.desviacion_kwh) / NULLIF(p.dias_lectivos, 0) AS kwh_medido_por_dia_lectivo,
       c.valor_kwh / (DATEDIFF(DAY, p.fecha_inicio, p.fecha_fin) + 1) AS kwh_estimado_por_dia,
       c.es_parcial
FROM dbo.auditoria a
JOIN dbo.periodo p ON p.id_periodo = a.id_periodo
JOIN dbo.consumo c ON c.id_auditoria = a.id_auditoria
WHERE c.id_area IS NULL AND c.id_equipo IS NULL AND c.mes IS NULL;
GO
CREATE ROLE rol_administrador;
CREATE ROLE rol_responsable;
CREATE ROLE rol_directivo;
GO
GRANT SELECT, INSERT, UPDATE ON dbo.usuario TO rol_administrador;
GRANT SELECT, INSERT, UPDATE ON dbo.colegio TO rol_administrador;
GRANT SELECT, INSERT, UPDATE ON dbo.area TO rol_administrador;
GRANT SELECT, INSERT, UPDATE ON dbo.equipo_electrico TO rol_administrador;
GRANT SELECT ON dbo.vw_resumen_auditoria TO rol_administrador;
GRANT SELECT ON dbo.vw_recomendaciones_pendientes TO rol_administrador;
GRANT SELECT, INSERT ON dbo.reporte TO rol_administrador;

GRANT SELECT ON dbo.colegio TO rol_responsable;
GRANT SELECT ON dbo.area TO rol_responsable;
GRANT SELECT ON dbo.usuario (id_usuario, nombre) TO rol_responsable;
GRANT SELECT, INSERT, UPDATE ON dbo.equipo_electrico TO rol_responsable;
GRANT SELECT, INSERT, UPDATE ON dbo.periodo TO rol_responsable;
GRANT SELECT, INSERT, UPDATE ON dbo.auditoria TO rol_responsable;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.medicion TO rol_responsable;
GRANT SELECT, INSERT ON dbo.consumo TO rol_responsable;
GRANT SELECT, INSERT, UPDATE ON dbo.recomendacion TO rol_responsable;
GRANT SELECT, INSERT ON dbo.seguimiento_recomendacion TO rol_responsable;
GRANT SELECT, INSERT ON dbo.reporte TO rol_responsable;
GRANT SELECT ON dbo.vw_resumen_auditoria TO rol_responsable;
GRANT SELECT ON dbo.vw_recomendaciones_pendientes TO rol_responsable;
GRANT EXECUTE ON dbo.sp_calcular_consumo TO rol_responsable;
GRANT EXECUTE ON dbo.sp_cerrar_auditoria TO rol_responsable;
GRANT EXECUTE ON dbo.sp_retirar_equipo TO rol_responsable;

GRANT SELECT ON dbo.colegio TO rol_directivo;
GRANT SELECT ON dbo.vw_resumen_auditoria TO rol_directivo;
GRANT SELECT ON dbo.vw_recomendaciones_pendientes TO rol_directivo;
GRANT SELECT ON dbo.reporte TO rol_directivo;
GO
-- Cambiar cada contraseña antes de ejecutar. No publicar las reales.
CREATE LOGIN app_admin       WITH PASSWORD = 'Cambiar_Admin#2026';
CREATE LOGIN app_responsable WITH PASSWORD = 'Cambiar_Resp#2026';
CREATE LOGIN app_directivo   WITH PASSWORD = 'Cambiar_Dir#2026';
CREATE USER app_admin       FOR LOGIN app_admin;
CREATE USER app_responsable FOR LOGIN app_responsable;
CREATE USER app_directivo   FOR LOGIN app_directivo;
ALTER ROLE rol_administrador ADD MEMBER app_admin;
ALTER ROLE rol_responsable   ADD MEMBER app_responsable;
ALTER ROLE rol_directivo     ADD MEMBER app_directivo;
GO
