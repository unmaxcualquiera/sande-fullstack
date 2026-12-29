# Sande | Unificación de productos

Dos aplicaciones independientes y un esquema SQL de demostración. Angular 21 consulta una API REST de ASP.NET Core 10. Solo la API accede a SQL Server Express. Los datos son locales y sintéticos. Los identificadores del ejemplo RC506 reproducen la prueba técnica.

## Iniciar la versión entregada

Extrae el ZIP completo y abre la carpeta **Sande**. Incluye el frontend compilado y la API publicada. La vista previa requiere Node.js 24, ASP.NET Core Runtime 10 y una instancia de SQL Server Express con autenticación de Windows. No necesita los paquetes de desarrollo de Angular.

- **En un equipo nuevo**, prepara la base siguiendo [Base de datos local](#base-de-datos-local). El nombre de instancia predeterminado es `.\SQLEXPRESS03`. Si usas otra instancia, configura también la conexión de la API.
- **En una instalación anterior**, sigue [Actualizar una demo existente](#actualizar-una-demo-existente). El instalador de datos no reemplaza el procedimiento en bases ya creadas.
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
| [frontend](frontend) | Angular standalone, HttpClient, RxJS, controles de búsqueda, confirmación y revisión de lotes. |
| [backend](backend) | Solución .NET 10, Minimal APIs, Dapper y Microsoft.Data.SqlClient. |
| [database](database) | Esquema local, vista, tipo de tabla, procedimiento transaccional, datos y consulta de control. |
| [docs/openapi.json](docs/openapi.json) | Contrato OpenAPI exportado de la API en ejecución. |
| [backend/Sande.Api/Sande.http](backend/Sande.Api/Sande.http) | Ejemplos de las cinco solicitudes. El POST modifica la base. |
| [tests](tests) | Pruebas de integración y prueba opcional con Chrome. |

El ZIP incluye `Sande.bundle` con el repositorio Git local y su historial. Para revisar el código desde un clon independiente, ejecuta `git clone ./Sande.bundle ../Sande-fuentes` en la carpeta extraída. Las compilaciones y los informes de la entrega quedan fuera del historial. Los cambios en la base de datos tampoco se guardan en Git.

## Preparar otra instalación

Se probó en Windows con SQL Server Express 16, cliente sqlcmd, Windows integrado, SDK .NET 10.0.403, Node.js 24 y pnpm 11. Para compilar se requieren los SDK y para la vista previa compilada bastan los runtimes de ASP.NET Core 10 y Node.js 24. Las instrucciones parten de la raíz del repositorio.

### Base de datos local

En PowerShell ejecuta el siguiente comando con una cuenta que pueda crear la base de prueba. Ajusta el nombre de la instancia si corresponde.

```powershell
.\database\Crear-Demo.ps1 -Servidor '.\SQLEXPRESS03'
```

El instalador solo admite instancias locales con nombre. Crea una base nueva y ejecuta los archivos 01, 02 y 03 en orden. Si encuentra una instalación completa conserva los datos. Ante una base no reconocida se detiene. No ejecutes los scripts de creación sobre un catálogo existente.

Para usar la instancia `.\SQLEXPRESS`, reemplaza también el nombre de instancia en el comando anterior y configura esta variable en la misma consola desde la que ejecutarás el backend o el lanzador.

```powershell
$env:ConnectionStrings__Sande = 'Server=.\SQLEXPRESS;Database=SandeDemo;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
```

La confianza en el certificado local se limita al ejemplo. No hay contraseñas guardadas ni conexión al servidor del enunciado. Si falta sqlcmd, los tres scripts pueden ejecutarse en orden desde SSMS en una base vacía creada para la demo.

### Actualizar una demo existente

La versión corregida usa el tipo de tabla `dbo.SandeUnificaciones` instalado por el script 01. En una demo anterior basta con detener su lanzador, extraer la nueva versión y ejecutar **solo el script 02** en la base correspondiente. Adapta el servidor a tu instalación.

```powershell
sqlcmd -S '.\SQLEXPRESS03' -d SandeDemo -E -C -I -b -f 65001 -i .\database\02_unificar.sql
if ($LASTEXITCODE -ne 0) { throw 'No se pudo actualizar el procedimiento' }
.\Iniciar.cmd
```

Esta actualización conserva las agrupaciones, los proveedores y las existencias. No cambia los tipos físicos de las columnas. En la demo decimal la capacidad sigue siendo de cuatro decimales. En una base con columnas float el procedimiento ya no reduce las cantidades a esa escala.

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

Las compilaciones se incluyen en el ZIP y quedan fuera de Git. Al clonar el repositorio o cambiar el código, regenera ambos proyectos antes de volver a utilizar Iniciar.cmd.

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
```

La primera ejecución usa la réplica decimal. La opción `--pdf` inicia las pruebas con las cuatro bodegas y el precio de tipo `float` y sin la columna adicional `id_marca` en la vista maestra. Las dos ejecuciones verifican el contrato OpenAPI, las 20 combinaciones de tipo y situación, los filtros, las exclusiones y el caso RC506. También comprueban reversión completa, concurrencia, agrupaciones previas, destino sin stock, traspaso de 0,00001 en float y búsqueda de marcas sin ese alias.

La opción `--ui` agrega pruebas en Chrome de escritorio y vista móvil, selección con teclado, cancelación, guardado y actualización del total. Además verifica que Angular envía dos asignaciones en una sola solicitud y contrasta el stock de ambas en SQL Server.

## Alcance de la demostración

Se diseñó para una empresa y una relación principal por producto. Los códigos propios del proveedor se listan con prioridad 1 antes de la absorción, como en el caso del enunciado. Una relación ya secundaria no se propone como nuevo origen. El sistema impide agrupar un código consigo mismo y permite códigos distintos de un mismo proveedor.

La API admite columnas de stock decimales o float. El filtro de marcas obtiene la clave mediante `Productos.ID_Marca`. La prueba local presupone una tabla de stock escribible y una vista maestra con identificadores de producto y entidad, prioridad, estado activo y los campos de la grilla. Antes de usar otro catálogo hay que validar esas columnas, sus claves por empresa, los permisos y la política para saldos negativos. La demo está limitada al equipo local. Para exponerla a usuarios compartidos faltan autenticación, permisos por operación, auditoría y configuración del entorno de despliegue.
