-- Esquema mínimo de demostración. Ejecutar en una base NUEVA mediante Crear-Demo.ps1.
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
BEGIN TRAN;
CREATE TABLE dbo.entidad (
    id_entidad int PRIMARY KEY, Gana_rut varchar(10) NOT NULL,
    gana_secuencia char(3) NOT NULL, razon_social nvarchar(200) NOT NULL,
    abreviacion nvarchar(100) NOT NULL, Tipo int NOT NULL
);
CREATE TABLE dbo.marcas (MAR_Codigo int PRIMARY KEY, MAR_Descripcion nvarchar(30) NOT NULL UNIQUE);
CREATE TABLE dbo.grupoproductos (
    codigo_grupo int PRIMARY KEY, id_entidad int NULL, Descripcion_grupo nvarchar(30), activo int NOT NULL
);
CREATE TABLE dbo.secciones (
    sec_codigo int PRIMARY KEY, codigo_grupo int REFERENCES dbo.grupoproductos,
    sec_descripcion nvarchar(50) NOT NULL, sec_prioridad int, activo int NOT NULL
);
CREATE TABLE dbo.categoria (
    sec int REFERENCES dbo.secciones, cat int, des nvarchar(100) NOT NULL,
    sec_prioridad int, activo int NOT NULL, PRIMARY KEY(sec,cat)
);
CREATE TABLE dbo.Productos (
    ID_Producto int PRIMARY KEY, Codigo_Prod char(15) NOT NULL UNIQUE,
    Descrip_Prod nvarchar(400) NOT NULL, ID_Sec int NOT NULL, ID_Cat int NOT NULL,
    ID_Marca int NOT NULL REFERENCES dbo.marcas, ID_Situacion char(1) NOT NULL,
    Flag int DEFAULT 0, id_clase varchar(15), n_clientes int NOT NULL, fui varchar(6),
    activo int NOT NULL, tipo_producto char(1) NOT NULL,
    FOREIGN KEY(ID_Sec,ID_Cat) REFERENCES dbo.categoria(sec,cat)
);
CREATE TABLE dbo.tfc_productos_rgb (
    id_rgb int IDENTITY PRIMARY KEY, id_empresa int NOT NULL DEFAULT 1,
    id_entidad int NOT NULL REFERENCES dbo.entidad, codigo_prod_p char(20) NOT NULL,
    descrip_prod_p nvarchar(500), id_producto_a int NOT NULL REFERENCES dbo.Productos,
    id_producto_s int NOT NULL REFERENCES dbo.Productos, id_prioridad int NOT NULL,
    precio decimal(18,2) NOT NULL, f_mod_precio datetime NOT NULL DEFAULT GETDATE()
);
CREATE UNIQUE INDEX UX_Principal ON dbo.tfc_productos_rgb(id_producto_s) WHERE id_prioridad=1;
CREATE INDEX IX_ProveedorProducto ON dbo.tfc_productos_rgb(id_entidad,id_producto_s);
CREATE TABLE dbo.TFC_Productos_Agrupados_RGB (
    id_producto int PRIMARY KEY REFERENCES dbo.Productos,
    id_producto_madre int NOT NULL REFERENCES dbo.Productos, fecha_modificacion datetime NOT NULL,
    CHECK(id_producto <> id_producto_madre)
);
CREATE TABLE dbo.TFC_Productos_Agrupados_Finales_RGB (
    id_producto int PRIMARY KEY REFERENCES dbo.Productos,
    id_producto_madre int NOT NULL REFERENCES dbo.Productos, fecha_modificacion datetime NOT NULL,
    CHECK(id_producto <> id_producto_madre)
);
CREATE INDEX IX_MadreFinal ON dbo.TFC_Productos_Agrupados_Finales_RGB(id_producto_madre);
-- El enunciado trata este objeto como tabla escribible. Se usan cantidades exactas en la demo.
CREATE TABLE dbo.tfc_vista_maestro_productos_stock (
    id_producto int PRIMARY KEY REFERENCES dbo.Productos,
    stocke decimal(19,4) NOT NULL, stockt2 decimal(19,4) NOT NULL,
    stockt7 decimal(19,4) NOT NULL, stockl3 decimal(19,4) NOT NULL
);
GO
-- Una fila por código propio del proveedor. Los vínculos secundarios no son nuevos duplicados.
CREATE VIEW dbo.tfc_vista_maestro_productos AS
SELECT p.ID_Producto AS id_producto, r.id_entidad, s.sec_descripcion AS seccion,
       c.des AS categoria, RTRIM(p.Codigo_Prod) AS codigo_prod, RTRIM(r.codigo_prod_p) AS code,
       p.Descrip_Prod AS descrip_prod, p.n_clientes AS ncli, p.tipo_producto,
       p.ID_Situacion AS id_situacion, p.fui AS fib, m.MAR_Descripcion AS marca,
       e.abreviacion AS brand, r.id_prioridad, p.activo, m.MAR_Codigo AS id_marca
FROM dbo.Productos p
JOIN dbo.secciones s ON s.sec_codigo=p.ID_Sec
JOIN dbo.categoria c ON c.sec=p.ID_Sec AND c.cat=p.ID_Cat
JOIN dbo.marcas m ON m.MAR_Codigo=p.ID_Marca
JOIN dbo.tfc_productos_rgb r ON r.id_producto_s=p.ID_Producto AND r.id_prioridad=1
JOIN dbo.entidad e ON e.id_entidad=r.id_entidad
WHERE NOT EXISTS (SELECT 1 FROM dbo.TFC_Productos_Agrupados_RGB a WHERE a.id_producto=p.ID_Producto);
GO
CREATE TYPE dbo.SandeUnificaciones AS TABLE (
    idProductoOrigen int NOT NULL, idEntidadOrigen int NOT NULL, idProductoDestino int NOT NULL
);
GO
COMMIT;
