# Sande | Unificación de productos

Angular 21 consulta una API REST de ASP.NET Core 10. Solo la API accede a SQL Server. La entrega incluye una demo para SQL Server Express con datos sintéticos y una instalación independiente del módulo para un catálogo compatible. Los identificadores de RC506 reproducen la prueba técnica.

## Ejecutar el frontend y el backend con F5 en Visual Studio 2022

Abre [Sande.sln](Sande.sln) en Visual Studio 2022, elige **Sande.Inicio** como proyecto de inicio y pulsa **F5**. Una sola sesión inicia la API de .NET 10 y el servidor de desarrollo de Angular 21. El navegador se abre cuando ambos responden y la API puede consultar SQL Server.

### Preparación inicial en Windows x64

- Visual Studio 2022 con **Desarrollo de ASP.NET y web** y las herramientas de JavaScript y TypeScript. La versión probada es 17.13.
- SDK de .NET 9 (9.0.2xx o una banda posterior de .NET 9 compatible con tu Visual Studio) y runtime de .NET 8 para el lanzador. La API requiere el **SDK de .NET 10**.
- Node.js 24 y pnpm 11 disponibles en `PATH`. Reinicia Visual Studio si los acabas de instalar.
- SQL Server Express con autenticación de Windows y `sqlcmd` para crear la base de demostración.

Clona el proyecto desde PowerShell. Si descargaste el ZIP de GitHub, descomprímelo y abre PowerShell en la carpeta que contiene `Sande.sln`.

```powershell
git clone https://github.com/unmaxcualquiera/sande-fullstack.git
Set-Location sande-fullstack
```

Si aún no tienes la base local `SandeDemo`, créala una vez con una cuenta que tenga permiso para crear bases de datos.

```powershell
.\database\Crear-Demo.ps1 -Servidor '.\SQLEXPRESS03'
```

Si tu instancia se llama `.\SQLEXPRESS`, usa ese nombre en el comando y configura `SANDE_SERVIDOR` en el [perfil del lanzador](VisualStudio2022.md#otra-instancia-de-sql-server-express). F5 utiliza la demo existente y conserva sus datos.

### Iniciar y detener los dos proyectos

1. Abre **Sande.sln** desde la raíz en Visual Studio 2022 y espera a que se restauren los paquetes. Selecciona la configuración **Debug**.
2. En el Explorador de soluciones, haz clic derecho en **Sande.Inicio** y selecciona **Establecer como proyecto de inicio**. Basta con hacerlo una vez.
3. Pulsa **F5**. El lanzador compila la API con el SDK de .NET 10, comprueba SQL Server e inicia Angular. En el primer arranque instala las dependencias con pnpm si faltan. La consola muestra el progreso.
4. Comprueba que aparezcan **D-OTERO D** y **ENERPAC** en la grilla. Una demo nueva muestra seis productos. Si ya se unificó RC506-O con RC506, muestra cinco.
5. Pulsa **Mayús+F5** para detener ambos servicios. Angular recarga los cambios del frontend. Para recompilar el backend, detén la sesión y pulsa **F5** otra vez.

| Servicio con F5 | Dirección local |
| --- | --- |
| Angular | [http://127.0.0.1:4202/](http://127.0.0.1:4202/) |
| API .NET 10 | [Contrato OpenAPI](http://127.0.0.1:5082/openapi/v1.json) · [Consulta de proveedores](http://127.0.0.1:5082/api/proveedores?q=OTERO) |

**Depuración.** Visual Studio 2022 conecta el depurador a `Sande.Inicio` (.NET 8). La API se ejecuta en un proceso independiente de .NET 10. Para usar puntos de interrupción directamente en el backend, abre [backend/Sande.slnx](backend/Sande.slnx) en Visual Studio 2026. La [guía de Visual Studio 2022](VisualStudio2022.md) explica cómo comprobar el proxy y resolver problemas de arranque.

## Ejecutar desde GitHub

Para usar **PowerShell sin Visual Studio**, prepara el código y la base como se indica arriba. Esta modalidad requiere el SDK de .NET 10, Node.js 24 y pnpm 11. Desde la raíz, compila la API y Angular e inicia la vista previa en los puertos **5080** y **4200**.

```powershell
Set-Location backend
dotnet restore Sande.slnx --locked-mode
dotnet publish Sande.Api -c Release --no-restore -o ../demo/api
Set-Location ../frontend
pnpm install --frozen-lockfile
pnpm build
Set-Location ..
.\Iniciar.cmd
```

Abre [el formulario](http://127.0.0.1:4200/) y [el contrato OpenAPI](http://127.0.0.1:5080/openapi/v1.json). Para trabajar en desarrollo, puedes iniciar el [backend](#backend-por-separado) y el [frontend](#frontend-por-separado) en dos consolas.

En una demo nueva, busca **RC506** en la columna **Código N** de **RC506-O**, selecciona ENERPAC y confirma el guardado. El contador baja de seis a cinco y el destino acumula seis unidades. Para comprobar el flujo sin cambiar la demo, consulta [Ejecutar las pruebas](#ejecutar-las-pruebas).

## Iniciar desde el paquete precompilado opcional

Esta opción se aplica únicamente al paquete precompilado distribuido por separado. Extrae el paquete y abre la carpeta **Sande**. La vista previa requiere Node.js 24, ASP.NET Core Runtime 10 y una instancia de SQL Server Express con autenticación de Windows.

- **En un equipo nuevo**, prepara la base siguiendo [Base de datos local](#base-de-datos-local). El nombre de instancia predeterminado es `.\SQLEXPRESS03`. Si usas otra instancia, configura también la conexión de la API.
- **En una instalación anterior**, sigue [Actualizar una demo existente](#actualizar-una-demo-existente). El instalador de datos conserva el procedimiento de las bases ya creadas.
- **En una copia de un catálogo existente**, sigue [Instalar el módulo sin cargar la demo](#instalar-el-módulo-sin-cargar-la-demo).
- **Si ya tienes la versión corregida**, continúa con la prueba. Una base donde se confirmó el caso RC506 mostrará cinco filas en lugar de seis.

1. Ejecuta **Iniciar.cmd** desde la carpeta Sande. Mantén la consola abierta. Cuando diga que está listo, abre [la pantalla de productos](http://127.0.0.1:4200/). El lanzador usa Node.js y el runtime de ASP.NET Core 10. Si Node no está en PATH, busca el runtime local de Codex en Windows.
2. La consulta inicial usa **D-OTERO D** y **ENERPAC**. Verás seis filas en la base recién creada.
3. En **RC506-O** escribe **RC506** en Código N y selecciona la opción **ENERPAC**. El código del proveedor es **RC-506**. Revisa el proveedor, el código y las cuatro unidades. Puedes cancelar sin escribir en la base.
4. Pulsa **Guardar** y luego **Confirmar y guardar**. El cambio es persistente. La lista pasa de seis a cinco filas. El producto 2142 acumula 3 unidades en E, 1 en T2, 2 en T7 y 0 en L3. El producto 675212 queda a cero. Usa [la consulta de control](database/04_verificar.sql) si quieres ver las tablas.
5. En la consola del lanzador pulsa **Ctrl+C** para detener ambos procesos. No hace falta mantener abierto SQL Server Management Studio.

Para un segundo ejemplo usa RC1010-O y RC1010. El destino comienza sin fila de existencias. Para repetir el primer caso sin modificar la demo usa las pruebas aisladas descritas más abajo. No se reinician tus datos al abrir la aplicación.

## Contenido

| Ubicación | Función |
| --- | --- |
| [Sande.sln](Sande.sln) y [Inicio](Inicio) | Solución de Visual Studio 2022 y lanzador de los dos servicios con F5. |
| [frontend](frontend) | Angular standalone, HttpClient, RxJS, controles de búsqueda, confirmación y revisión de lotes. |
| [backend](backend) | Solución .NET 10, Minimal APIs, Dapper y Microsoft.Data.SqlClient. |
| [database](database) | Esquema local, vista, instalador independiente, tipo de tabla, procedimiento transaccional, datos y consulta de control. |
| [docs/openapi.json](docs/openapi.json) | Contrato OpenAPI exportado de la API en ejecución. |
| [backend/Sande.Api/Sande.http](backend/Sande.Api/Sande.http) | Ejemplos de las cinco solicitudes con F5. Para la ejecución por consola cambia el puerto de 5082 a 5080. El POST modifica la base. |
| [tests](tests) | Pruebas de integración y prueba opcional con Chrome. |

El paquete precompilado incluye `Sande.bundle` con el historial hasta la revisión compilada. Las compilaciones y los informes de la entrega quedan fuera del historial. Los cambios en la base de datos tampoco se guardan en Git.

## Preparar otra instalación

Se probó en Windows con SQL Server Express 16, cliente sqlcmd, Windows integrado, SDK .NET 10.0.403, Node.js 24 y pnpm 11. Para compilar se requieren los SDK y para la vista previa compilada bastan los runtimes de ASP.NET Core 10 y Node.js 24. Las instrucciones parten de la raíz del repositorio.

### Base de datos local

En PowerShell ejecuta el siguiente comando con una cuenta que pueda crear la base de prueba. Ajusta el nombre de la instancia si corresponde.

```powershell
.\database\Crear-Demo.ps1 -Servidor '.\SQLEXPRESS03'
```

El instalador solo admite instancias locales con nombre. Crea una base nueva y ejecuta los archivos 01, 02 y 03 en orden. Si encuentra una instalación completa conserva los datos. Ante una base no reconocida se detiene. No ejecutes los scripts de creación sobre un catálogo existente.

Para usar la instancia `.\SQLEXPRESS`, reemplaza el nombre de instancia en el comando anterior. Si usas F5, configura [la instancia del lanzador](VisualStudio2022.md#otra-instancia-de-sql-server-express). Para iniciar la API por consola o con `Iniciar.cmd`, configura esta variable en la misma consola.

```powershell
$env:ConnectionStrings__Sande = 'Server=.\SQLEXPRESS;Database=SandeDemo;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
```

La confianza en el certificado local se limita al ejemplo. No hay contraseñas guardadas ni conexión al servidor del enunciado. Si falta sqlcmd, los tres scripts pueden ejecutarse en orden desde SSMS en una base vacía creada para la demo.

### Actualizar una demo existente

Detén el lanzador, extrae la versión actualizada y ejecuta el instalador desde la carpeta `database`. Adapta el nombre de instancia si corresponde.

```powershell
Set-Location database
sqlcmd -S '.\SQLEXPRESS03' -d SandeDemo -E -C -I -b -f 65001 -i .\Instalar-Modulo.sql
if ($LASTEXITCODE -ne 0) { throw 'No se pudo actualizar el procedimiento' }
Set-Location ..
.\Iniciar.cmd
```

Esta actualización conserva las agrupaciones, los proveedores y las existencias. No cambia los tipos físicos de las columnas. En la demo decimal la capacidad sigue siendo de cuatro decimales. En una base con columnas float el procedimiento ya no reduce las cantidades a esa escala.

### Instalar el módulo sin cargar la demo

En una copia local del catálogo, sustituye `CatalogoPrueba` por la base de destino que ya contiene los datos. **No ejecutes 01_modelo.sql ni 03_datos.sql sobre un catálogo existente.** Desde la raíz del repositorio, usa la autenticación de Windows y un usuario con permiso para definir el módulo.

```powershell
Set-Location database
sqlcmd -S '.\SQLEXPRESS03' -d CatalogoPrueba -E -C -I -b -f 65001 -i .\Instalar-Modulo.sql
if ($LASTEXITCODE -ne 0) { throw 'El catálogo o el contrato de lote son incompatibles. Revisa el mensaje SQL.' }
Set-Location ..
$env:ConnectionStrings__Sande = 'Server=.\SQLEXPRESS03;Database=CatalogoPrueba;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
.\Iniciar.cmd
```

El instalador requiere modo SQLCMD y el directorio de trabajo `database` para incluir `02_unificar.sql`. Comprueba los campos necesarios con `SELECT TOP (0)` y abre una transacción. Crea `dbo.SandeUnificaciones` si falta, verifica sus tres enteros en orden y crea o actualiza `dbo.Sande_Unificar`. Si existe un tipo incompatible, la instalación se interrumpe sin sustituirlo. Puede repetirse sin recargar los datos. El guardado requiere ambos objetos instalados, permiso de ejecución y permisos de uso del tipo de tabla. La cuenta de la API debe poder consultar las tablas y la vista.

La aplicación no instala objetos al arrancar ni lleva credenciales remotas. Los ejemplos de confianza en el certificado se limitan a Express local. En un entorno compartido, configura la conexión fuera del repositorio y utiliza un certificado validado. Si RC506-O ya se agrupó, queda oculto en la vista. El guardado desde la interfaz modifica la base seleccionada.

### Backend por separado

```powershell
Set-Location backend
dotnet restore Sande.slnx --locked-mode
dotnet build Sande.slnx -c Release --no-restore
dotnet run --project Sande.Api -c Release --no-build
```

El SDK está fijado a la familia 10 en backend/global.json. La API escucha en [localhost, puerto 5080](http://localhost:5080/openapi/v1.json). La ruta del contrato es `/openapi/v1.json`. Una consulta de lectura sencilla es [buscar Otero](http://localhost:5080/api/proveedores?q=OTERO).

### Frontend por separado

En otra consola, desde la raíz del repositorio, ejecuta los comandos siguientes.

```powershell
Set-Location frontend
pnpm install --frozen-lockfile
pnpm start
```

Abre [Angular en el puerto 4200](http://localhost:4200/). El proxy de desarrollo reenvía `/api/**` a 127.0.0.1 en el puerto 5080. Si cambias el puerto de la API, ajusta también frontend/proxy.conf.json. Detén el lanzador antes de usar el modo de desarrollo para liberar ambos puertos.

### Regenerar la vista previa a partir del código

Las compilaciones se incluyen en el paquete precompilado y quedan fuera de Git. Al clonar el repositorio o cambiar el código, regenera ambos proyectos antes de volver a utilizar Iniciar.cmd.

```powershell
Set-Location backend
dotnet restore Sande.slnx --locked-mode
dotnet publish Sande.Api -c Release --no-restore -o ../demo/api
Set-Location ../frontend
pnpm install --frozen-lockfile
pnpm build
Set-Location ..
.\Iniciar.cmd
```

## Contrato y reglas

| Método y ruta | Comportamiento |
| --- | --- |
| GET /api/proveedores | Busca por q en abreviación, razón social o RUT. Solo entidades de tipo 1 y secuencia 001. |
| GET /api/marcas | Busca por q. idEntidad es opcional y restringe a las marcas visibles del proveedor. |
| GET /api/productos/consulta | Requiere idEntidad. Admite marca, minClientes inclusivo, tipos G,P,R,S y situaciones #,A,C,D,I separadas por comas. En la URL codifica # como %23. Devuelve total e items. |
| GET /api/productos/principales/buscar | Requiere q y excluirId. Busca activos de prioridad 1. La coincidencia exacta del código interno se ordena primero. |
| POST /api/productos/unificar | Recibe unificaciones con idProductoOrigen, idEntidadOrigen e idProductoDestino. Responde con procesadas. Una sola transacción cubre todo el lote. |

Los desplegables de proveedor y marca devuelven hasta 50 coincidencias y el de destinos hasta 25. La consulta principal devuelve todas las filas filtradas. La columna Código muestra el identificador interno legible y Code muestra el código del proveedor. El buscador conserva el ID seleccionado y lo invalida cuando cambia el texto. El diálogo permite cancelar antes de confirmar.

La API devuelve 400 para datos o lotes inválidos, 409 si el catálogo cambió o el vínculo es incompatible y 503 ante un error SQL no previsto. En un fallo de conexión después de guardar, vuelve a consultar antes de repetir la operación. El cliente no reintenta escrituras automáticamente.

La vista local muestra una fila por código propio con proveedor principal y excluye hijos. En el ejemplo, el proveedor que se volverá secundario aún tiene prioridad 1 en su artículo de origen. El procedimiento conserva su precio, cambia su prioridad a 2 y dirige ambos ID al producto principal. El historial directo y la madre final se almacenan por separado. Los destinos que reciben varios orígenes acumulan las cantidades de todos ellos por bodega. Se rechazan orígenes repetidos y cadenas dentro del mismo lote para evitar ambigüedades.

### Compatibilidad con el catálogo de la prueba

- **Código N.** La búsqueda y el procedimiento exigen un destino visible en la vista maestra, con un solo principal en `tfc_productos_rgb` y código de proveedor informado. La vista puede omitir `activo`, `id_prioridad` e `id_marca`.
- **Actividad.** Se consideran elegibles `Productos.activo = 1` y `NULL`. Se descarta `0`. Esta interpretación de `NULL` permite recuperar el destino RC506 observado en el catálogo de referencia. Es un supuesto que debe confirmar el responsable del catálogo. El mismo criterio se aplica en `Catalogo.cs` y `02_unificar.sql`.
- **Identidad.** El cliente envía la entidad visible de secuencia 001. El servidor exige que la vista muestre ese origen y comprueba que el RUT corresponda al proveedor principal físico. Si la compra pertenece a otra sucursal, actualiza exclusivamente el vínculo físico y conserva su entidad, precio y fecha de precio. Una relación ambigua provoca HTTP 409 y revierte el lote.
- **Filtros y saldos.** Se usan el tipo y la situación calculados por la vista. Las bodegas admiten valores decimales o float. Los saldos nulos cuentan como cero. La clave de marca se obtiene desde `Productos.ID_Marca`.

## Ejecutar las pruebas

Las pruebas requieren Node.js 24, sqlcmd, acceso integrado a la instancia y permisos para crear y eliminar **su propia base temporal**. Cada ejecución crea SandePrueba_ más un identificador aleatorio y la retira al terminar. La API de prueba usa el puerto 15080 y el frontend de prueba el 14200. La prueba privilegia la compilación Release del proyecto si existe y en su defecto usa demo/api.

```powershell
node tests/integracion.mjs
```

En otra instancia establece antes `$env:SANDE_SERVIDOR = '.\SQLEXPRESS'`. Para verificar también la pantalla, con Google Chrome instalado y el frontend compilado, puedes instalar Playwright en tests y ejecutar la variante completa.

```powershell
npm install --prefix tests --no-save --package-lock=false playwright@1.62.1
node tests/integracion.mjs --ui
node tests/integracion.mjs --ui --pdf
node tests/integracion.mjs --ui --real
```

| Perfil local | Diferencias que comprueba |
| --- | --- |
| Predeterminado | Demo con existencias decimales, actividad explícita y clave de principal única. |
| `--pdf` | Existencias y precio float, vista sin el campo adicional id_marca. |
| `--real` | Catálogo sintético con existencias float anulables, activo nulo o cero, vista sin activo ni prioridad, entidades por sucursal y principales ambiguos. Incluye una instalación desde cero y una reinstalación del módulo sobre datos existentes. |

Las tres variantes usan únicamente una instancia local y datos de prueba. Comprueban el contrato OpenAPI, las 20 combinaciones de tipo y situación, los filtros, las exclusiones, el caso RC506, la reversión completa, la concurrencia, las agrupaciones previas, un destino sin stock y el traspaso de 0,00001 en float.

La opción `--ui` agrega pruebas en Chrome de escritorio y vista móvil, selección con teclado, cancelación, guardado y actualización del total. Además verifica que Angular envía dos asignaciones en una sola solicitud y contrasta el stock de ambas en SQL Server.

## Alcance de la demostración

Se diseñó para una empresa y una relación principal por producto. Los códigos propios del proveedor se listan con prioridad 1 antes de la absorción, como en el caso del enunciado. Una relación ya secundaria no se propone como nuevo origen. El sistema impide agrupar un código consigo mismo y permite códigos distintos de un mismo proveedor.

La prueba reproduce localmente las diferencias de esquema observadas. No certifica permisos ni escrituras en un servidor remoto. Requiere una tabla de stock escribible y claves únicas por producto en stock y agrupaciones. Antes de usar otro catálogo hay que validar sus claves por empresa, los permisos y la política para saldos negativos. La demo está limitada al equipo local. Para exponerla a usuarios compartidos faltan autenticación, permisos por operación, auditoría y configuración del entorno de despliegue.
