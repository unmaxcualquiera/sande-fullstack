-- Contrato compartido por la demo y la instalación sobre un catálogo existente.
-- Para instalaciones existentes usar Instalar-Modulo.sql en modo SQLCMD.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
IF TYPE_ID(N'dbo.SandeUnificaciones') IS NULL
    EXEC(N'CREATE TYPE dbo.SandeUnificaciones AS TABLE (
        idProductoOrigen int NOT NULL, idEntidadOrigen int NOT NULL, idProductoDestino int NOT NULL
    )');
ELSE IF NOT EXISTS (
    SELECT 1 FROM sys.table_types t JOIN sys.columns c ON c.object_id=t.type_table_object_id
    WHERE t.user_type_id=TYPE_ID(N'dbo.SandeUnificaciones')
    GROUP BY t.user_type_id
    HAVING COUNT(*)=3 AND SUM(CASE WHEN c.user_type_id=TYPE_ID(N'int') AND c.is_nullable=0
        AND c.is_identity=0 AND c.is_computed=0 AND c.name=CASE c.column_id
            WHEN 1 THEN N'idProductoOrigen' WHEN 2 THEN N'idEntidadOrigen' WHEN 3 THEN N'idProductoDestino'
        END THEN 1 ELSE 0 END)=3
)
    THROW 51000, 'El tipo dbo.SandeUnificaciones ya existe con un contrato incompatible. Se conserva.', 1;
GO
CREATE OR ALTER PROCEDURE dbo.Sande_Unificar @Lote dbo.SandeUnificaciones READONLY
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @n int=(SELECT COUNT(*) FROM @Lote);
    IF @n=0 OR EXISTS (SELECT 1 FROM @Lote WHERE idProductoOrigen<=0 OR idEntidadOrigen<=0
                       OR idProductoDestino<=0 OR idProductoOrigen=idProductoDestino)
        THROW 51000, 'El lote está vacío o contiene identificadores inválidos o iguales.', 1;
    IF EXISTS (SELECT 1 FROM @Lote GROUP BY idProductoOrigen HAVING COUNT(*)>1)
        THROW 51000, 'Un origen se repite en el lote.', 1;
    IF EXISTS (SELECT 1 FROM @Lote a JOIN @Lote b ON a.idProductoDestino=b.idProductoOrigen)
        THROW 51000, 'Un destino no puede ser origen en el mismo lote.', 1;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @bloqueo int;
        EXEC @bloqueo=sys.sp_getapplock @Resource='Sande.Unificar', @LockMode='Exclusive',
             @LockOwner='Transaction', @LockTimeout=8000;
        IF @bloqueo<0 THROW 51001, 'Hay otra unificación en curso. Actualiza la consulta.', 1;

        -- El catálogo externo no impone una clave única para la prioridad 1.
        -- Resolver cada ID una sola vez antes de unirlo al lote. Un principal
        -- duplicado nunca debe compensar la ausencia de otro en el recuento.
        SELECT r.id_producto_s, MIN(r.id_entidad) AS id_entidad, MAX(r.codigo_prod_p) AS codigo_prod_p
        INTO #Principales
        FROM dbo.tfc_productos_rgb r WITH(UPDLOCK,HOLDLOCK)
        JOIN (SELECT idProductoOrigen AS id FROM @Lote UNION SELECT idProductoDestino FROM @Lote) ids
            ON ids.id=r.id_producto_s
        WHERE r.id_prioridad=1
        GROUP BY r.id_producto_s
        HAVING COUNT_BIG(*)=1;

        -- La vista muestra la secuencia 001 del RUT. El vínculo de compra
        -- puede pertenecer a otra sucursal. Conservar su id_entidad físico.
        SELECT l.idProductoOrigen AS origen,o.id_entidad AS entidad,
               l.idProductoDestino AS destino, d.codigo_prod_p AS codeDestino
        INTO #Cambios
        FROM @Lote l
        JOIN #Principales o ON o.id_producto_s=l.idProductoOrigen
        JOIN dbo.entidad suc WITH(HOLDLOCK) ON suc.id_entidad=o.id_entidad
        JOIN dbo.entidad e WITH(HOLDLOCK)
            ON e.id_entidad=l.idEntidadOrigen AND e.Gana_rut=suc.Gana_rut
           AND e.Tipo=1 AND e.gana_secuencia='001'
        JOIN #Principales d ON d.id_producto_s=l.idProductoDestino
        JOIN dbo.Productos p WITH(UPDLOCK,HOLDLOCK) ON p.ID_Producto=d.id_producto_s AND ISNULL(p.activo,1)=1
        JOIN dbo.Productos po WITH(UPDLOCK,HOLDLOCK) ON po.ID_Producto=o.id_producto_s
        WHERE po.Codigo_Prod<>p.Codigo_Prod
          AND NULLIF(LTRIM(RTRIM(d.codigo_prod_p)),'') IS NOT NULL
          AND EXISTS (SELECT 1 FROM dbo.tfc_vista_maestro_productos v WITH(HOLDLOCK)
                      WHERE v.id_producto=l.idProductoOrigen AND v.id_entidad=e.id_entidad)
          AND EXISTS (SELECT 1 FROM dbo.tfc_vista_maestro_productos v WITH(HOLDLOCK)
                      WHERE v.id_producto=l.idProductoDestino)
          AND NOT EXISTS (SELECT 1 FROM dbo.TFC_Productos_Agrupados_RGB a WITH(UPDLOCK,HOLDLOCK)
                          WHERE a.id_producto IN(l.idProductoOrigen,l.idProductoDestino));
        IF @@ROWCOUNT<>@n THROW 51001, 'Revisa el proveedor y el destino. Cada código debe estar visible y tener un proveedor principal único. El destino debe estar activo.', 1;
        IF EXISTS (SELECT 1 FROM #Cambios c JOIN dbo.tfc_productos_rgb r WITH(UPDLOCK,HOLDLOCK)
                   ON c.origen=r.id_producto_s AND c.entidad=r.id_entidad
                   GROUP BY c.origen HAVING COUNT(*)<>1)
            THROW 51001, 'La relación entre origen y proveedor no es única.', 1;

        DECLARE @fecha datetime=GETDATE();
        -- 1. Relación directa.
        INSERT dbo.TFC_Productos_Agrupados_RGB(id_producto,id_producto_madre,fecha_modificacion)
            SELECT origen,destino,@fecha FROM #Cambios;
        -- 2. Conservar la cadena histórica directa y aplanar la relación final de los hijos.
        UPDATE f SET id_producto_madre=c.destino,fecha_modificacion=@fecha
          FROM dbo.TFC_Productos_Agrupados_Finales_RGB f JOIN #Cambios c ON f.id_producto_madre=c.origen;
        UPDATE f SET id_producto_madre=c.destino,fecha_modificacion=@fecha
          FROM dbo.TFC_Productos_Agrupados_Finales_RGB f JOIN #Cambios c ON f.id_producto=c.origen;
        INSERT dbo.TFC_Productos_Agrupados_Finales_RGB(id_producto,id_producto_madre,fecha_modificacion)
            SELECT origen,destino,@fecha FROM #Cambios c
            WHERE NOT EXISTS(SELECT 1 FROM dbo.TFC_Productos_Agrupados_Finales_RGB f WITH(UPDLOCK,HOLDLOCK)
                             WHERE f.id_producto=c.origen);
        -- 3. Conservar proveedor, precio y fecha de precio originales.
        UPDATE r SET id_prioridad=2,codigo_prod_p=c.codeDestino,id_producto_a=c.destino,id_producto_s=c.destino
          FROM dbo.tfc_productos_rgb r JOIN #Cambios c ON r.id_producto_s=c.origen AND r.id_entidad=c.entidad
          WHERE r.id_prioridad=1;
        IF @@ROWCOUNT<>@n THROW 51001, 'Cambió la relación de proveedor. Actualiza la consulta.', 1;
        -- 4. Sumar por destino antes del UPDATE: dos orígenes pueden tener la misma madre.
        SELECT c.origen,c.destino,ISNULL(s.stocke,0) AS stocke,ISNULL(s.stockt2,0) AS stockt2,
               ISNULL(s.stockt7,0) AS stockt7,ISNULL(s.stockl3,0) AS stockl3
          INTO #Movimiento
          FROM #Cambios c JOIN dbo.tfc_vista_maestro_productos_stock s WITH(UPDLOCK,HOLDLOCK)
            ON s.id_producto=c.origen
          WHERE s.stocke>0 OR s.stockt2>0 OR s.stockt7>0 OR s.stockl3>0;
        INSERT dbo.tfc_vista_maestro_productos_stock(id_producto,stocke,stockt2,stockt7,stockl3)
            SELECT DISTINCT m.destino,0,0,0,0 FROM #Movimiento m
            WHERE NOT EXISTS(SELECT 1 FROM dbo.tfc_vista_maestro_productos_stock s WITH(UPDLOCK,HOLDLOCK)
                             WHERE s.id_producto=m.destino);
        -- Heredar el tipo de cada bodega. No limitar la suma a cuatro decimales
        -- si el catálogo usa float, ni perder escala al añadir SUM(decimal) al saldo.
        SELECT TOP (0) destino,stocke,stockt2,stockt7,stockl3 INTO #Totales FROM #Movimiento;
        INSERT #Totales(destino,stocke,stockt2,stockt7,stockl3)
            SELECT destino,SUM(stocke),SUM(stockt2),SUM(stockt7),SUM(stockl3)
            FROM #Movimiento GROUP BY destino;
        UPDATE s SET stocke=ISNULL(s.stocke,0)+t.stocke, stockt2=ISNULL(s.stockt2,0)+t.stockt2,
                     stockt7=ISNULL(s.stockt7,0)+t.stockt7, stockl3=ISNULL(s.stockl3,0)+t.stockl3
          FROM dbo.tfc_vista_maestro_productos_stock s JOIN #Totales t ON s.id_producto=t.destino;
        UPDATE s SET stocke=0,stockt2=0,stockt7=0,stockl3=0
          FROM dbo.tfc_vista_maestro_productos_stock s JOIN #Movimiento m ON s.id_producto=m.origen;
        COMMIT;
        SELECT @n AS procesadas;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
