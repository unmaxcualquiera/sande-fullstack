:ON ERROR EXIT
-- Ejecutar desde el directorio database en modo SQLCMD con la base ya seleccionada.
-- Solo instala el tipo de tabla y el procedimiento. No carga la demo.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_ID()<=4 THROW 51000, 'Selecciona una base de catálogo de usuario.', 1;

-- Compilar las proyecciones antes de instalar para detectar objetos o campos ausentes.
SELECT TOP (0) id_entidad,Gana_rut,gana_secuencia,razon_social,abreviacion,Tipo FROM dbo.entidad;
SELECT TOP (0) MAR_Codigo,MAR_Descripcion FROM dbo.marcas;
SELECT TOP (0) ID_Producto,Codigo_Prod,ID_Marca,activo FROM dbo.Productos;
SELECT TOP (0) id_producto_s,id_entidad,id_prioridad,id_producto_a,codigo_prod_p FROM dbo.tfc_productos_rgb;
SELECT TOP (0) id_producto,id_producto_madre,fecha_modificacion FROM dbo.TFC_Productos_Agrupados_RGB;
SELECT TOP (0) id_producto,id_producto_madre,fecha_modificacion FROM dbo.TFC_Productos_Agrupados_Finales_RGB;
SELECT TOP (0) id_producto,stocke,stockt2,stockt7,stockl3 FROM dbo.tfc_vista_maestro_productos_stock;
SELECT TOP (0) id_producto,id_entidad,seccion,categoria,codigo_prod,code,descrip_prod,ncli,
               tipo_producto,id_situacion,fib,marca,brand FROM dbo.tfc_vista_maestro_productos;
GO
BEGIN TRAN;
GO
:r 02_unificar.sql
GO
IF OBJECT_ID(N'dbo.Sande_Unificar',N'P') IS NULL OR TYPE_ID(N'dbo.SandeUnificaciones') IS NULL
    THROW 51000,'La instalación del módulo quedó incompleta.',1;
COMMIT;
PRINT N'Módulo Sande instalado. Se conservaron los datos del catálogo.';
GO
