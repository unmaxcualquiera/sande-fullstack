-- Datos sintéticos. Los ID del ejemplo RC506 reproducen el enunciado.
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;
INSERT dbo.entidad VALUES
 (10983,'00000001-1','001',N'Distribuciones Otero Demo',N'D-OTERO D',1),
 (12000,'00000002-2','001',N'Enerpac Demo',N'ENERPAC',1),
 (12001,'00000003-3','001',N'Suministros del Sur Demo',N'SUR INDUSTRIAL',1),
 (12002,'00000004-4','001',N'Herramientas Demo',N'BOSCH',1),
 (12003,'00000005-5','002',N'Otra sucursal',N'SUCURSAL',1),
 (12004,'00000006-6','001',N'Cliente de muestra',N'CLIENTE',2);
INSERT dbo.marcas VALUES (10,N'ENERPAC'),(11,N'BOSCH'),(12,N'RIDGID');
INSERT dbo.grupoproductos VALUES (1,NULL,N'Industrial',1);
INSERT dbo.secciones VALUES (1,1,N'Hidráulica',1,1),(2,1,N'Herramientas',2,1);
INSERT dbo.categoria VALUES
 (1,1,N'Cilindros',1,1),(1,2,N'Bombas',2,1),(1,3,N'Accesorios',3,1),
 (2,1,N'Taladros',1,1),(2,2,N'Llaves',2,1);
INSERT dbo.Productos (ID_Producto,Codigo_Prod,Descrip_Prod,ID_Sec,ID_Cat,ID_Marca,ID_Situacion,n_clientes,fui,activo,tipo_producto) VALUES
 (675212,'RC506-O',N'Cilindro de simple acción 50 t · 6,25"',1,1,10,'I',1,'2609',1,'P'),
 (675213,'RC1010-O',N'Cilindro de simple acción 10 t · 10"',1,1,10,'A',8,'2611',1,'P'),
 (675214,'P392-O',N'Bomba manual de dos etapas',1,2,10,'C',4,'2610',1,'G'),
 (675215,'HC7206-O',N'Manguera hidráulica de 1,8 m',1,3,10,'D',2,'2608',1,'R'),
 (675216,'GA45-O',N'Adaptador para manómetro',1,3,10,'#',0,'2512',1,'S'),
 (675217,'RC104-O',N'Cilindro de simple acción 10 t · 4"',1,1,10,'A',11,'2612',1,'P'),
 (675218,'GSB13-O',N'Taladro percutor de 13 mm',2,1,11,'A',3,'2607',1,'G'),
 (675219,'RC506-S',N'Cilindro de simple acción 50 t · 6,25"',1,1,10,'I',6,'2601',1,'P'),
 (675220,'R14-S',N'Llave para tubos de 14"',2,2,12,'A',9,'2603',1,'R'),
 (675221,'RC506-ANT',N'Código histórico ya absorbido',1,1,10,'I',0,'2304',1,'P'),
 (2142,'RC506',N'Cilindro de simple acción 50 t · 6,25"',1,1,10,'A',27,'2612',1,'P'),
 (2143,'RC1010',N'Cilindro de simple acción 10 t · 10"',1,1,10,'A',22,'2612',1,'P'),
 (2144,'P392',N'Bomba manual de dos etapas',1,2,10,'A',13,'2608',1,'G'),
 (2145,'HC7206',N'Manguera hidráulica de 1,8 m',1,3,10,'A',17,'2608',1,'R'),
 (2146,'GA45',N'Adaptador para manómetro',1,3,10,'A',3,'2607',1,'S'),
 (2147,'RC104',N'Cilindro de simple acción 10 t · 4"',1,1,10,'A',38,'2609',1,'P'),
 (2148,'GSB13',N'Taladro percutor de 13 mm',2,1,11,'A',10,'2609',1,'G'),
 (2149,'RC506-BAJA',N'Producto inactivo',1,1,10,'I',0,'2111',0,'P');
INSERT dbo.tfc_productos_rgb(id_entidad,codigo_prod_p,descrip_prod_p,id_producto_a,id_producto_s,id_prioridad,precio)
SELECT CASE WHEN ID_Producto=2148 THEN 12002 WHEN ID_Producto<3000 THEN 12000
            WHEN ID_Producto IN(675219,675220) THEN 12001 ELSE 10983 END,
       CASE WHEN ID_Producto=2142 THEN 'RC-506' WHEN ID_Producto=2143 THEN 'RC-1010'
            ELSE RTRIM(Codigo_Prod) END, Descrip_Prod,ID_Producto,ID_Producto,1,
       CASE WHEN ID_Producto=675212 THEN 125000 WHEN ID_Producto=2142 THEN 94000 ELSE 32000 END
FROM dbo.Productos;
INSERT dbo.TFC_Productos_Agrupados_RGB VALUES (675221,675212,GETDATE());
INSERT dbo.TFC_Productos_Agrupados_Finales_RGB VALUES (675221,675212,GETDATE());
INSERT dbo.tfc_vista_maestro_productos_stock VALUES
 (675212,3,1,0,0),(2142,0,0,2,0),(675213,0,2,1,4),(675214,1,0,2,0),
 (675215,6,3,0,2),(675216,0,0,0,0),(675217,4,0,2,0),(675218,2,1,0,0),
 (675219,1,0,3,2),(675220,3,0,2,1),(2144,1,2,0,0),(2145,2,0,0,1),(2147,1,0,0,0);
EXEC sys.sp_addextendedproperty @name=N'SandeDemoLista',@value=1;
COMMIT;
