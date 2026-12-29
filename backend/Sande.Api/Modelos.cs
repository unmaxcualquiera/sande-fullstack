namespace Sande.Api;

public record Proveedor(int IdEntidad, string Rut, string Abreviacion, string RazonSocial);
public record MarcaDto(int IdMarca, string Marca);
// El lector de SQL puede devolver StockTotal como Double (float) o Decimal.
// El mapeo por propiedad permite a Dapper convertir sin exigir un constructor idéntico.
public sealed record ProductoDto
{
    public required int IdProducto { get; init; }
    public required int IdEntidad { get; init; }
    public required string Seccion { get; init; }
    public required string Categoria { get; init; }
    public required string Codigo { get; init; }
    public required string Code { get; init; }
    public required string Producto { get; init; }
    [System.Text.Json.Serialization.JsonPropertyName("nClientes")]
    public required int NClientes { get; init; }
    public required string Tipo { get; init; }
    public required string Situacion { get; init; }
    public required string? Fui { get; init; }
    public required string Marca { get; init; }
    public required decimal StockTotal { get; init; }
    public required string? CodigoN { get; init; }
}
public record Principal(int IdProducto, string Codigo, string Code, string Proveedor, string Producto);
public record Consulta(int Total, IReadOnlyList<ProductoDto> Items);
public record Unificacion(int IdProductoOrigen, int IdEntidadOrigen, int IdProductoDestino);
public record Lote(List<Unificacion?>? Unificaciones);
public record Resultado(int Procesadas);
public record Filtro(int IdEntidad, string Marca, int MinClientes, string[] Tipos, string[] Situaciones);
