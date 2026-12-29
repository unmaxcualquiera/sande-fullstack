namespace Sande.Api;

public record Proveedor(int IdEntidad, string Rut, string Abreviacion, string RazonSocial);
public record MarcaDto(int IdMarca, string Marca);
public record ProductoDto(int IdProducto, int IdEntidad, string Seccion, string Categoria,
    string Codigo, string Code, string Producto, [property: System.Text.Json.Serialization.JsonPropertyName("nClientes")] int NClientes, string Tipo,
    string Situacion, string? Fui, string Marca, decimal StockTotal, string? CodigoN);
public record Principal(int IdProducto, string Codigo, string Code, string Proveedor, string Producto);
public record Consulta(int Total, IReadOnlyList<ProductoDto> Items);
public record Unificacion(int IdProductoOrigen, int IdEntidadOrigen, int IdProductoDestino);
public record Lote(List<Unificacion?>? Unificaciones);
public record Resultado(int Procesadas);
public record Filtro(int IdEntidad, string Marca, int MinClientes, string[] Tipos, string[] Situaciones);
