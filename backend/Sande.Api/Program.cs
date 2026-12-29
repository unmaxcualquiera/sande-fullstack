using Microsoft.Data.SqlClient;
using Sande.Api;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddScoped<Catalogo>();
builder.Services.AddProblemDetails();
builder.Services.AddOpenApi(options => options.AddDocumentTransformer((doc, _, _) =>
{
    doc.Info.Title = "Sande | Unificación de productos";
    doc.Info.Description = "Catálogo local. Los filtros de tipo y situación se separan con comas.";
    return Task.CompletedTask;
}));
var app = builder.Build();
app.UseExceptionHandler();
app.UseStatusCodePages();
app.Use(async (ctx, next) =>
{
    try { await next(); }
    catch (SqlException ex) when (!ctx.Response.HasStarted)
    {
        var status = ex.Number switch
        {
            51000 => 400, 51001 or 1205 or 2601 or 2627 => 409,
            _ => 503
        };
        if (status == 503) app.Logger.LogError(ex, "Error al consultar SQL Server.");
        var mensaje = ex.Number is 51000 or 51001 ? ex.Message :
            status == 409 ? "El catálogo cambió durante el guardado. Vuelve a consultar." :
            "No se pudo completar la operación. Comprueba SQL Server y consulta el listado antes de reintentar.";
        await Results.Problem(statusCode: status, title: "Operación no completada", detail: mensaje).ExecuteAsync(ctx);
    }
});
app.MapOpenApi();
var api = app.MapGroup("/api").ProducesProblem(400).ProducesProblem(503);

api.MapGet("/proveedores", async (Catalogo db, CancellationToken ct, string? q) =>
    await db.Proveedores(q?.Trim() ?? "", ct))
    .WithName("Proveedores").WithSummary("Busca hasta 50 proveedores por nombre, abreviación o RUT.");

api.MapGet("/marcas", async (Catalogo db, CancellationToken ct, string? q, int? idEntidad) =>
{
    if (idEntidad is <= 0) return Error("El proveedor debe ser un identificador positivo.");
    return Results.Ok(await db.Marcas(q?.Trim() ?? "", idEntidad, ct));
}).Produces<List<MarcaDto>>().WithName("Marcas").WithSummary("Filtra marcas por nombre y, opcionalmente, por proveedor.");

api.MapGet("/productos/consulta", async (Catalogo db, CancellationToken ct,
    int idEntidad, string? marca, int? minClientes, string? tipos, string? situaciones) =>
{
    if (idEntidad <= 0 || minClientes is < 0) return Error("Revisa el proveedor y el mínimo de clientes.");
    var t = Valores(tipos, "G,P,R,S");
    var s = Valores(situaciones, "#,A,C,D,I");
    if (t is null || s is null) return Error("Tipos válidos G,P,R,S. Situaciones válidas #,A,C,D,I.");
    var filtro = new Filtro(idEntidad, marca?.Trim() ?? "", minClientes ?? 0, t, s);
    return Results.Ok(await db.Consultar(filtro, ct));
}).Produces<Consulta>().WithName("ConsultarProductos").WithSummary("Consulta el total y las filas del proveedor.")
  .WithDescription("El mínimo es inclusivo. Omite una lista para incluir todos sus valores. En la URL usa %23 para #.");

api.MapGet("/productos/principales/buscar", async (Catalogo db, CancellationToken ct, string q, int excluirId) =>
{
    if (string.IsNullOrWhiteSpace(q) || excluirId<=0) return Error("Indica un texto y el producto de origen.");
    return Results.Ok(await db.Principales(q.Trim(), excluirId, ct));
}).Produces<List<Principal>>().WithName("Principales").WithSummary("Busca hasta 25 destinos principales activos distintos del origen.");

api.MapPost("/productos/unificar", async (Catalogo db, CancellationToken ct, Lote body) =>
{
    if (body.Unificaciones is not { Count: > 0 } filas ||
        filas.Any(x => x is null || x.IdProductoOrigen<=0 || x.IdEntidadOrigen<=0 || x.IdProductoDestino<=0))
        return Error("Incluye una o más filas con identificadores positivos.");
    var lote = filas.OfType<Unificacion>().ToList();
    var origenes = lote.Select(x => x.IdProductoOrigen).ToHashSet();
    if (origenes.Count!=lote.Count) return Error("Hay productos de origen repetidos.");
    if (lote.Any(x => origenes.Contains(x.IdProductoDestino)))
        return Error("Un destino no puede ser su propio origen ni otro origen del lote.");
    return Results.Ok(await db.Unificar(lote, ct));
}).Produces<Resultado>().ProducesProblem(409).WithName("Unificar")
  .WithSummary("Unifica todas las filas en una transacción y devuelve la cantidad procesada.")
  .WithDescription("Un conflicto de proveedor, destino o código absorbido devuelve 409 y revierte el lote completo.");

app.Run();

static IResult Error(string detalle) => Results.Problem(statusCode: 400, title: "Datos inválidos", detail: detalle);

static string[]? Valores(string? entrada, string opciones)
{
    var permitidos = opciones.Split(',');
    if (entrada is null) return permitidos;
    var valores = entrada.ToUpperInvariant().Split(',', StringSplitOptions.TrimEntries).Distinct().ToArray();
    return valores.All(permitidos.Contains) ? valores : null;
}
