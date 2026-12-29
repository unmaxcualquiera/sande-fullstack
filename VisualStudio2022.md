# Sande en Visual Studio 2022

## Abrir y ejecutar

Si es la primera ejecución, revisa los [requisitos y la preparación de SandeDemo](README.md#preparación-inicial-en-windows-x64).

1. Abre [Sande.sln](Sande.sln) en Visual Studio 2022 y espera a que termine la restauración.
2. Comprueba que el destino de inicio sea **Sande.Inicio**. Si aparece otro, haz clic derecho en el proyecto y elige **Establecer como proyecto de inicio**.
3. Pulsa **F5**. El lanzador compila la API, comprueba la conexión a SQL Server, inicia Angular y abre [la pantalla de productos](http://127.0.0.1:4202/). El primer arranque puede tardar mientras se instalan las dependencias.
4. Pulsa **Mayús+F5** para cerrar ambos servicios. Vuelve a pulsar **F5** después de editar el backend. Angular recarga los cambios del frontend durante la ejecución.

## Comprobar el funcionamiento

La grilla consulta el proveedor **D-OTERO D** y la marca **ENERPAC**. Una demo nueva muestra seis productos. Si ya unificaste RC506-O con RC506, quedarán cinco. Para probar el buscador escribe **RC1010** en **Código N** de la fila **RC1010-O**. Al elegirlo, el destino muestra **RC-1010** y se habilita **Guardar**. Quita la selección con la cruz para dejar la base intacta.

Los [ejemplos HTTP](backend/Sande.Api/Sande.http) y el [contrato OpenAPI](http://127.0.0.1:5082/openapi/v1.json) apuntan a la API local. El POST y la confirmación de guardado en la interfaz modifican la demo. Para comprobar las escrituras con una base desechable, consulta [Ejecutar las pruebas](README.md#ejecutar-las-pruebas).

## Otra instancia de SQL Server Express

El valor predeterminado es `.\SQLEXPRESS03`. Si tu instancia local se llama `.\SQLEXPRESS`, sigue estos pasos.

1. Si aún no existe la demo, ejecuta `.\database\Crear-Demo.ps1 -Servidor '.\SQLEXPRESS'` desde la raíz.
2. En las propiedades de **Sande.Inicio**, abre **Depurar** y el editor de perfiles de inicio. En **Variables de entorno** agrega `SANDE_SERVIDOR` con el valor `.\SQLEXPRESS`.
3. Guarda el perfil e inicia una sesión nueva con **F5**. El lanzador admite instancias locales con nombre y usa autenticación de Windows para acceder a `SandeDemo`. Mantén el perfil local fuera de Git.

## Diagnóstico de arranque

| Síntoma | Comprobación |
| --- | --- |
| Error de SDK al abrir la solución | Ejecuta `dotnet --list-sdks` y `dotnet --list-runtimes`. En el equipo de prueba, `dotnet --version` devuelve 9.0.203 en la raíz y 10.0.403 dentro de `backend`. El lanzador necesita el runtime .NET 8 x64. |
| Solo se inicia Angular | Selecciona **Sande.Inicio** como proyecto de inicio. **Sande.Angular** por sí solo ejecuta el frontend. |
| La primera restauración falla | Comprueba el acceso a NuGet y al registro de paquetes de Node. Desde `frontend`, ejecuta `pnpm install --frozen-lockfile` para ver el error completo. |
| Puerto ocupado | Libera los puertos 4202 y 5082. Si existe una sesión anterior, detenla desde su ventana con **Mayús+F5**. |
| Error de conexión SQL | Comprueba el servicio de SQL Server Express, el nombre de la instancia, los permisos de tu usuario de Windows y la existencia de la base `SandeDemo`. |
| La API responde pero la grilla no carga | Compara [la consulta directa](http://127.0.0.1:5082/api/proveedores?q=OTERO) con [la misma consulta por Angular](http://127.0.0.1:4202/api/proveedores?q=OTERO). Deben devolver el mismo JSON. Revisa [proxy.vs.json](frontend/proxy.vs.json). |

## Depuración

[Visual Studio 2022 no admite compilar proyectos que apuntan a .NET 10 con su MSBuild integrado](https://learn.microsoft.com/en-us/dotnet/core/porting/versioning-sdk-msbuild-vs). F5 conecta el depurador a Sande.Inicio (.NET 8). Este proyecto ejecuta el SDK de .NET 10 desde la carpeta del backend y arranca la API como proceso independiente. El código C# de la API aparece vinculado para consulta y edición. Para depurar directamente ese código con puntos de interrupción, abre [backend/Sande.slnx](backend/Sande.slnx) en Visual Studio 2026.

Para compilar únicamente la API desde PowerShell, ejecuta estos comandos desde la carpeta de esta guía.

~~~powershell
Set-Location backend
dotnet build Sande.slnx -c Release
~~~

Para probar el arranque conjunto sin abrir el navegador, ejecuta `dotnet run --project Inicio -- --sin-navegador` desde la raíz. Espera el mensaje de que Angular y el proxy están disponibles. Pulsa **Ctrl+C** al terminar.
