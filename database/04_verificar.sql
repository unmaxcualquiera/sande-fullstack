-- Consultas de solo lectura para el ejemplo principal.
USE [SandeDemo];
GO
SELECT id_producto,stocke,stockt2,stockt7,stockl3,stocke+stockt2+stockt7+stockl3 AS total
FROM dbo.tfc_vista_maestro_productos_stock WHERE id_producto IN (675212,2142);
SELECT id_entidad,codigo_prod_p,id_producto_a,id_producto_s,id_prioridad,precio
FROM dbo.tfc_productos_rgb WHERE id_producto_s IN (675212,2142);
SELECT * FROM dbo.TFC_Productos_Agrupados_RGB WHERE id_producto IN (675212,675221);
SELECT * FROM dbo.TFC_Productos_Agrupados_Finales_RGB WHERE id_producto IN (675212,675221);
SELECT COUNT(*) AS visibles FROM dbo.tfc_vista_maestro_productos
WHERE id_entidad=10983 AND marca='ENERPAC';
