# Sande | Unificación de productos

Dos aplicaciones independientes y un esquema SQL de demostración. Angular 21 consulta una API REST de ASP.NET Core 10. Solo la API accede a SQL Server Express. Los datos son locales y sintéticos. Los identificadores del ejemplo RC506 reproducen la prueba técnica.

## Probar en este equipo

La base **SandeDemo** ya está preparada en **.\\SQLEXPRESS03** con autenticación de Windows. La carpeta de entrega y el ZIP incluyen las compilaciones. Si recibiste el ZIP, extráelo completo antes de iniciar.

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

## Preparar otra instalación

Se probó en Windows con SQL Server Express 16, cliente sqlcmd, Windows integrado, SDK .NET 10.0.403, Node.js 24 y pnpm 11. Para compilar se requieren los SDK y para la vista previa compilada bastan los runtimes de ASP.NET Core 10 y Node.js 24. Las instrucciones parten de la raíz del repositorio.

### Base de datos local

En PowerShell ejecuta el siguiente comando con una cuenta que pueda crear la base de prueba. Ajusta el nombre de la instancia si corresponde.

```powershell
.\database\Crear-Demo.ps1 -Servidor '.\SQLEXPRESS03'
```

El instalador solo admite instancias locales con nombre. Crea una base nueva y ejecuta los archivos 01, 02 y 03 en orden. Si encuentra una instalación completa conserva los datos. Ante una base no reconocida se detiene. No ejecutes los scripts de creación sobre un catálogo existente.

La API usa por defecto la instancia de este equipo. Para otra instancia, configura la variable en la misma consola antes de iniciar el backend o el lanzador.

```powershell
$env:ConnectionStrings__Sande = 'Server=.\SQLEXPRESS;Database=SandeDemo;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
```

La confianza en el certificado local se limita al ejemplo. No hay contraseñas guardadas ni conexión al servidor del enunciado. Si falta sqlcmd, los tres scripts pueden ejecutarse en orden desde SSMS en una base vacía creada para la demo.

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
npm install --prefix tests --no-save --package-lock=false playwright
node tests/integracion.mjs --ui
```

Se verifican filtros y exclusiones, lote inválido, destino inactivo, autoagrupación, proveedor incorrecto, hijos históricos, suma por bodega, destino nuevo, envío doble concurrente y reversión ante un fallo inducido al final del procedimiento. La prueba de interfaz cubre búsqueda, selección por teclado, cancelación, confirmación y actualización de la grilla.

## Alcance de la demostración

Se diseñó para una empresa y una relación principal por producto. Se usa una tabla de stock escribible y cantidades decimales en la réplica. Antes de integrar un catálogo real hay que contrastar las claves por empresa, los alias de la vista, la precisión, la escritura del stock y la política para saldos negativos. La demo está limitada al equipo local. Para exponerla a usuarios compartidos faltan autenticación, permisos por operación, auditoría y configuración del entorno de despliegue.
