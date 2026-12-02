USE AuditoriaEnergetica;
GO
-- Ejecutar SOLO en una base de pruebas recién creada y vacía.
SET NOCOUNT ON;
INSERT INTO dbo.usuario (nombre,email,contrasena,rol)
VALUES ('Prueba','prueba@demo.local','hash','Responsable de auditoría');
INSERT INTO dbo.colegio (nombre,direccion,responsable)
VALUES ('Colegio de prueba','Sin dirección','Prueba');
DECLARE @i INT = 1;
WHILE @i <= 100
BEGIN
  INSERT INTO dbo.periodo (fecha_inicio,fecha_fin) VALUES ('2026-01-01','2026-06-30');
  INSERT INTO dbo.auditoria (id_colegio,id_usuario,id_periodo)
  VALUES (1,1,SCOPE_IDENTITY());
  SET @i += 1;
END;
;WITH n AS (
  SELECT TOP (100000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS k
  FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT INTO dbo.medicion (id_auditoria,fecha,consumo,tipo_fuente)
SELECT (k % 100) + 1, DATEADD(DAY, k % 180, '2026-01-01'), k % 500, 'Medidor' FROM n;
GO
SET STATISTICS IO ON; SET STATISTICS TIME ON;
GO
DROP INDEX IX_medicion_auditoria ON dbo.medicion;
GO
-- ANTES del índice no agrupado
SELECT fecha, consumo FROM dbo.medicion WHERE id_auditoria = 50 ORDER BY fecha;
GO
CREATE NONCLUSTERED INDEX IX_medicion_auditoria
  ON dbo.medicion (id_auditoria, fecha) INCLUDE (consumo, tipo_fuente, id_equipo);
GO
-- DESPUÉS del índice no agrupado
SELECT fecha, consumo FROM dbo.medicion WHERE id_auditoria = 50 ORDER BY fecha;
-- Índice agrupado: búsqueda por llave primaria
SELECT * FROM dbo.medicion WHERE id_medicion = 50000;
GO
