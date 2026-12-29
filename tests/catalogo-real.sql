-- Variante sintética exclusiva de tests/integracion.mjs --real.
-- Debe ejecutarse en una base de prueba nueva, antes de instalar el módulo.
SET XACT_ABORT ON;
IF DB_NAME() NOT LIKE N'SandePrueba[_]%' OR LEN(DB_NAME())<>44 OR
   TYPE_ID(N'dbo.SandeUnificaciones') IS NOT NULL OR
   NOT EXISTS (SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'SandeDemoLista')
    THROW 51000,'Se requiere una base temporal de integración sin módulo instalado.',1;
GO
DROP INDEX UX_Principal ON dbo.tfc_productos_rgb;
ALTER TABLE dbo.tfc_productos_rgb ALTER COLUMN codigo_prod_p char(20) NULL;
ALTER TABLE dbo.tfc_productos_rgb ALTER COLUMN precio float NULL;
ALTER TABLE dbo.Productos ALTER COLUMN activo int NULL;
ALTER TABLE dbo.Productos ADD situacion_vista varchar(5) NULL;
ALTER TABLE dbo.entidad ALTER COLUMN abreviacion varchar(100) NULL;
ALTER TABLE dbo.tfc_vista_maestro_productos_stock ALTER COLUMN stocke float NULL;
ALTER TABLE dbo.tfc_vista_maestro_productos_stock ALTER COLUMN stockt2 float NULL;
ALTER TABLE dbo.tfc_vista_maestro_productos_stock ALTER COLUMN stockt7 float NULL;
ALTER TABLE dbo.tfc_vista_maestro_productos_stock ALTER COLUMN stockl3 float NULL;
GO
UPDATE dbo.Productos SET activo=NULL WHERE activo=1;
UPDATE dbo.marcas SET MAR_Descripcion='ANTERIOR' WHERE MAR_Codigo=10;
INSERT dbo.marcas(MAR_Codigo,MAR_Descripcion) VALUES (86,'ENERPAC');
UPDATE dbo.Productos SET ID_Marca=86 WHERE ID_Marca=10;
DELETE FROM dbo.marcas WHERE MAR_Codigo=10;
UPDATE dbo.Productos SET situacion_vista=ID_Situacion, ID_Situacion='S',
    id_clase=CASE tipo_producto WHEN 'P' THEN '1' WHEN 'R' THEN '2' WHEN 'S' THEN '3' ELSE '4' END;
UPDATE dbo.Productos SET tipo_producto='0';
ALTER TABLE dbo.Productos ALTER COLUMN tipo_producto int NOT NULL;
UPDATE dbo.entidad SET Gana_rut='00000001-1' WHERE id_entidad=12003;
UPDATE dbo.entidad SET abreviacion=NULL WHERE id_entidad=12001;
UPDATE dbo.tfc_productos_rgb SET id_entidad=12003 WHERE id_producto_s=675213;
UPDATE dbo.tfc_vista_maestro_productos_stock SET stockt7=NULL,stockl3=NULL WHERE id_producto=675212;
UPDATE dbo.tfc_vista_maestro_productos_stock SET stocke=NULL,stockt2=NULL WHERE id_producto=2142;
GO
-- La prioridad se filtra dentro de la vista. La entidad mostrada es la
-- cabecera del mismo RUT, aunque la compra corresponda a otra sucursal.
ALTER VIEW dbo.tfc_vista_maestro_productos AS
SELECT DISTINCT p.ID_Producto AS id_producto, e.id_entidad, s.sec_descripcion AS seccion,
    c.des AS categoria, RTRIM(p.Codigo_Prod) AS codigo_prod, RTRIM(ISNULL(r.codigo_prod_p,'')) AS code,
    p.Descrip_Prod AS descrip_prod, p.n_clientes AS ncli,
    CASE p.id_clase WHEN '1' THEN 'P' WHEN '2' THEN 'R' WHEN '3' THEN 'S' WHEN '4' THEN 'G'
        ELSE ISNULL(p.id_clase,'P') END AS tipo_producto,
    p.situacion_vista AS id_situacion, p.fui AS fib, m.MAR_Descripcion AS marca,
    ISNULL(e.abreviacion,'') AS brand, m.MAR_Codigo AS id_marca,
    ISNULL(st.stocke,0) AS stocke, ISNULL(st.stockt2,0) AS stockt2,
    ISNULL(st.stockt7,0) AS stockt7, ISNULL(st.stockl3,0) AS stockl3
FROM dbo.Productos p
JOIN dbo.secciones s ON s.sec_codigo=p.ID_Sec
JOIN dbo.categoria c ON c.sec=p.ID_Sec AND c.cat=p.ID_Cat
JOIN dbo.marcas m ON m.MAR_Codigo=p.ID_Marca
JOIN dbo.tfc_productos_rgb r ON r.id_producto_s=p.ID_Producto AND r.id_prioridad=1
JOIN dbo.entidad suc ON suc.id_entidad=r.id_entidad
JOIN dbo.entidad e ON e.Gana_rut=suc.Gana_rut AND e.gana_secuencia='001'
LEFT JOIN dbo.tfc_vista_maestro_productos_stock st ON st.id_producto=p.ID_Producto
WHERE p.ID_Situacion IN ('S','T','D','C') AND p.Descrip_Prod IS NOT NULL AND p.ID_Marca IS NOT NULL
  AND p.Codigo_Prod NOT LIKE 'CT-%' AND p.Codigo_Prod NOT LIKE '*%'
  AND NOT EXISTS (SELECT 1 FROM dbo.TFC_Productos_Agrupados_RGB a WHERE a.id_producto=p.ID_Producto);
GO
