-- Contrato: una llamada por lote. El servidor vuelve a comprobar los ID bajo bloqueo.
SET QUOTED_IDENTIFIER ON;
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

        -- Materializar antes de insertar hijos, pues dejarán de verse en el maestro.
        SELECT l.idProductoOrigen AS origen,l.idEntidadOrigen AS entidad,
               l.idProductoDestino AS destino, d.codigo_prod_p AS codeDestino
        INTO #Cambios
        FROM @Lote l
        JOIN dbo.tfc_productos_rgb o WITH(UPDLOCK,HOLDLOCK)
            ON o.id_producto_s=l.idProductoOrigen AND o.id_entidad=l.idEntidadOrigen AND o.id_prioridad=1
        JOIN dbo.entidad e WITH(HOLDLOCK)
            ON e.id_entidad=o.id_entidad AND e.Tipo=1 AND e.gana_secuencia='001'
        JOIN dbo.tfc_productos_rgb d WITH(UPDLOCK,HOLDLOCK)
            ON d.id_producto_s=l.idProductoDestino AND d.id_prioridad=1
        JOIN dbo.Productos p WITH(UPDLOCK,HOLDLOCK) ON p.ID_Producto=d.id_producto_s AND p.activo=1
        JOIN dbo.Productos po WITH(UPDLOCK,HOLDLOCK) ON po.ID_Producto=o.id_producto_s
        WHERE po.Codigo_Prod<>p.Codigo_Prod
          AND NOT EXISTS (SELECT 1 FROM dbo.TFC_Productos_Agrupados_RGB a WITH(UPDLOCK,HOLDLOCK)
                          WHERE a.id_producto IN(l.idProductoOrigen,l.idProductoDestino));
        IF @@ROWCOUNT<>@n THROW 51001, 'Revisa el proveedor de origen y el destino principal activo. Algún código cambió o ya fue unificado.', 1;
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
          FROM dbo.tfc_productos_rgb r JOIN #Cambios c ON r.id_producto_s=c.origen AND r.id_entidad=c.entidad;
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
