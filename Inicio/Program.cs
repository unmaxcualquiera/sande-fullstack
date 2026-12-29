using System.Diagnostics;
using System.Net.NetworkInformation;
using System.Text.Json;
using System.Text.RegularExpressions;

const int apiPort = 5082, webPort = 4202;
string apiUrl = $"http://127.0.0.1:{apiPort}";
string webUrl = $"http://127.0.0.1:{webPort}";
var raiz = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", ".."));
var apiDir = Path.Combine(raiz, "backend", "Sande.Api");
var frontend = Path.Combine(raiz, "frontend");
var servidor = Environment.GetEnvironmentVariable("SANDE_SERVIDOR") ?? @".\SQLEXPRESS03";
if (!Regex.IsMatch(servidor, @"\A\.\\[a-zA-Z0-9_]+\z"))
{
    Console.Error.WriteLine(@"SANDE_SERVIDOR debe indicar una instancia local, por ejemplo .\SQLEXPRESS.");
    return 1;
}
using var cancelar = new CancellationTokenSource();
Console.CancelKeyPress += (_, e) => { e.Cancel = true; cancelar.Cancel(); };
using var http = new HttpClient(new HttpClientHandler { UseProxy = false }) { Timeout = TimeSpan.FromSeconds(6) };
using var grupo = new ProcesosLocales();
Process Lanzar(string exe, string args, string carpeta, bool api = false)
{
    var inicio = new ProcessStartInfo(exe, args) { WorkingDirectory = carpeta, UseShellExecute = false };
    foreach (var clave in new[] { "MSBuildSDKsPath", "MSBUILD_EXE_PATH", "MSBuildExtensionsPath", "MSBuildToolsPath", "DOTNET_HOST_PATH" })
        inicio.Environment.Remove(clave);
    if (api) {
        inicio.Environment["ASPNETCORE_ENVIRONMENT"] = "Development";
        inicio.Environment["ConnectionStrings__Sande"] =
            $"Server={servidor};Database=SandeDemo;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;Connect Timeout=5;Application Name=SandeVisualStudio2022";
        inicio.Environment["Logging__LogLevel__Default"] = "Warning";
    }
    return grupo.Iniciar(inicio);
}

async Task Esperar(Process proceso, string url, int segundos)
{
    var reloj = Stopwatch.StartNew();
    while (reloj.Elapsed.TotalSeconds < segundos)
    {
        cancelar.Token.ThrowIfCancellationRequested();
        if (proceso.HasExited) throw new InvalidOperationException($"El proceso de {url} terminó con código {proceso.ExitCode}.");
        try {
            using var r = await http.GetAsync(url,cancelar.Token);
            if (r.IsSuccessStatusCode) return;
            if ((int)r.StatusCode == 503) throw new InvalidOperationException($"Revisa la instancia {servidor} y la base SandeDemo.");
        }
        catch (HttpRequestException) { }
        catch (TaskCanceledException) when (!cancelar.IsCancellationRequested) { }
        await Task.Delay(500, cancelar.Token);
    }
    throw new TimeoutException($"Tiempo agotado esperando {url}.");
}

try {
    if (IPGlobalProperties.GetIPGlobalProperties().GetActiveTcpListeners().Any(x => x.Port is apiPort or webPort))
        throw new InvalidOperationException("Ya está ocupado el puerto 4202 o el 5082. Cierra la sesión anterior antes de iniciar otra.");
    Console.WriteLine("Sande | Visual Studio 2022\nCompilando Sande.Api con el SDK de .NET 10...");
    var compilacion = Lanzar("dotnet.exe", "build Sande.Api.csproj -c Debug --nologo -p:RestoreLockedMode=true -p:UseSharedCompilation=false --verbosity quiet", apiDir);
    await compilacion.WaitForExitAsync(cancelar.Token);
    if (compilacion.ExitCode != 0) throw new InvalidOperationException("No se pudo compilar la API. Consulta el error anterior.");
    var api = Lanzar(Path.Combine(apiDir,"bin","Debug","net10.0","Sande.Api.exe"), $"--urls {apiUrl}", apiDir, true);
    await Esperar(api, apiUrl + "/api/proveedores?q=OTERO", 40);
    Console.WriteLine($"API .NET 10 y SQL Server disponibles. {apiUrl}/openapi/v1.json");
    var web = Lanzar("cmd.exe", "/d /c angular-vs.cmd serve", frontend);
    await Esperar(web, webUrl + "/", 240);
    using var datos = JsonDocument.Parse(await http.GetStringAsync(webUrl + "/api/productos/consulta?idEntidad=10983&marca=ENERPAC",cancelar.Token));
    Console.WriteLine($"Angular y proxy disponibles. {datos.RootElement.GetProperty("total").GetInt32()} productos. {webUrl}");
    Console.WriteLine("Detén la sesión con Mayús+F5 o Ctrl+C.");
    if (!args.Contains("--sin-navegador"))
        Process.Start(new ProcessStartInfo(webUrl + "/") { UseShellExecute = true });
    var terminado = await Task.WhenAny(api.WaitForExitAsync(cancelar.Token),web.WaitForExitAsync(cancelar.Token));
    await terminado;
    if(!cancelar.IsCancellationRequested) throw new InvalidOperationException("Uno de los servicios se cerró.");
    return 0;
} catch (OperationCanceledException) when (cancelar.IsCancellationRequested) { return 0; }
catch (Exception error) { Console.Error.WriteLine(error.Message); return 1; }
