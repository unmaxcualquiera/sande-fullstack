using System.Data;
using Dapper;
using Microsoft.Data.SqlClient;

namespace Sande.Api;

public sealed class Catalogo(IConfiguration config)
{
    private readonly string connectionString = config.GetConnectionString("Sande")
        ?? throw new InvalidOperationException("Falta ConnectionStrings:Sande.");

    private async Task<List<T>> Leer<T>(string sql, object parametros, CancellationToken ct)
    {
        await using var db = new SqlConnection(connectionString);
        return (await db.QueryAsync<T>(new CommandDefinition(sql, parametros, cancellationToken: ct))).AsList();
    }

    public Task<List<Proveedor>> Proveedores(string q, CancellationToken ct) => Leer<Proveedor>("""
        SELECT TOP (50) id_entidad IdEntidad, Gana_rut Rut,
            COALESCE(NULLIF(LTRIM(RTRIM(abreviacion)),''),razon_social) Abreviacion, razon_social RazonSocial
        FROM dbo.entidad WHERE Tipo=1 AND gana_secuencia='001'
          AND (CHARINDEX(@q,abreviacion)>0 OR CHARINDEX(@q,razon_social)>0 OR CHARINDEX(@q,Gana_rut)>0 OR @q='')
        ORDER BY abreviacion,id_entidad
        """, new { q }, ct);

    public Task<List<MarcaDto>> Marcas(string q, int? idEntidad, CancellationToken ct) => Leer<MarcaDto>("""
        SELECT TOP (50) MAR_Codigo IdMarca, MAR_Descripcion Marca FROM dbo.marcas m
        WHERE (@q='' OR CHARINDEX(@q,MAR_Descripcion)>0)
          AND (@idEntidad IS NULL OR EXISTS (
            SELECT 1 FROM dbo.tfc_vista_maestro_productos v
            JOIN dbo.Productos p ON p.ID_Producto=v.id_producto
            WHERE v.id_entidad=@idEntidad AND p.ID_Marca=m.MAR_Codigo))
        ORDER BY MAR_Descripcion
        """, new { q, idEntidad }, ct);

    public async Task<Consulta> Consultar(Filtro filtro, CancellationToken ct)
    {
        var items = await Leer<ProductoDto>("""
            SELECT v.id_producto IdProducto, v.id_entidad IdEntidad, v.seccion Seccion, v.categoria Categoria,
                v.codigo_prod Codigo, v.code Code, v.descrip_prod Producto, v.ncli NClientes,
                v.tipo_producto Tipo, v.id_situacion Situacion, v.fib Fui, v.marca Marca,
                COALESCE(s.stocke,0)+COALESCE(s.stockt2,0)+COALESCE(s.stockt7,0)+COALESCE(s.stockl3,0) StockTotal,
                CAST(NULL AS nvarchar(15)) CodigoN
            FROM dbo.tfc_vista_maestro_productos v
            LEFT JOIN dbo.tfc_vista_maestro_productos_stock s ON s.id_producto=v.id_producto
            WHERE v.id_entidad=@IdEntidad AND (@Marca='' OR v.marca=@Marca)
              AND v.ncli>=@MinClientes AND v.tipo_producto IN @Tipos AND v.id_situacion IN @Situaciones
            ORDER BY v.id_producto,v.code
            """, filtro, ct);
        return new(items.Count, items);
    }

    public Task<List<Principal>> Principales(string q, int excluirId, CancellationToken ct) => Leer<Principal>("""
        -- La vista ya filtra la prioridad, pero no la expone. Un destino debe
        -- tener un solo vínculo principal. Mantener la regla de 02_unificar.sql.
        WITH Principales AS (
            SELECT id_producto_s FROM dbo.tfc_productos_rgb
            WHERE id_prioridad=1 GROUP BY id_producto_s
            HAVING COUNT_BIG(*)=1 AND NULLIF(LTRIM(RTRIM(MAX(codigo_prod_p))),'') IS NOT NULL
        )
        SELECT TOP (25) v.id_producto IdProducto, v.codigo_prod Codigo, v.code Code,
            v.brand Proveedor, v.descrip_prod Producto
        FROM dbo.tfc_vista_maestro_productos v
        JOIN dbo.Productos p ON p.ID_Producto=v.id_producto
        JOIN Principales r ON r.id_producto_s=v.id_producto
        WHERE ISNULL(p.activo,1)=1 AND v.id_producto<>@excluirId
          AND (CHARINDEX(@q,v.codigo_prod)>0 OR CHARINDEX(@q,v.code)>0 OR CHARINDEX(@q,v.descrip_prod)>0)
        ORDER BY CASE WHEN v.codigo_prod=@q THEN 0 WHEN v.code=@q THEN 1 ELSE 2 END,
                 v.codigo_prod,v.id_producto
        """, new { q, excluirId }, ct);

    public async Task<Resultado> Unificar(IEnumerable<Unificacion> lote, CancellationToken ct)
    {
        using var tabla = new DataTable();
        tabla.Columns.Add("idProductoOrigen", typeof(int));
        tabla.Columns.Add("idEntidadOrigen", typeof(int));
        tabla.Columns.Add("idProductoDestino", typeof(int));
        foreach (var fila in lote)
            tabla.Rows.Add(fila.IdProductoOrigen, fila.IdEntidadOrigen, fila.IdProductoDestino);
        await using var db = new SqlConnection(connectionString);
        var comando = new CommandDefinition("dbo.Sande_Unificar",
            new { Lote = tabla.AsTableValuedParameter("dbo.SandeUnificaciones") },
            commandType: CommandType.StoredProcedure, cancellationToken: ct);
        return new(await db.QuerySingleAsync<int>(comando));
    }
}
