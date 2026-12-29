[CmdletBinding()]
param(
    [ValidatePattern('^\.\\[a-zA-Z0-9_]+$')][string]$Servidor = '.\SQLEXPRESS03',
    [ValidatePattern('^Sande(Demo|Prueba_[0-9a-fA-F]{32})$')][string]$Base = 'SandeDemo'
)
$ErrorActionPreference = 'Stop'
$opciones = @('-S', $Servidor, '-E', '-C', '-I', '-l', '8', '-b', '-f', '65001')
$existe = & sqlcmd @opciones -d master -h -1 -W -Q "SET NOCOUNT ON; SELECT IIF(DB_ID(N'$Base') IS NULL,0,1)"
if ($LASTEXITCODE -ne 0) { throw "No se pudo consultar $Servidor. Revisa el servicio y sqlcmd." }
if (("$existe").Trim() -eq '1') {
    & sqlcmd @opciones -d $Base -Q "IF OBJECT_ID(N'dbo.Sande_Unificar',N'P') IS NULL OR NOT EXISTS (SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'SandeDemoLista') THROW 50000, 'La base ya existe y no es una demo completa. No se modifico.', 1;"
    if ($LASTEXITCODE -ne 0) { throw "Revisa la base existente. No se sobrescribe." }
    Write-Host "$Servidor / $Base ya esta preparada. Se conservan todos los datos."
    return
}
& sqlcmd @opciones -d master -Q "CREATE DATABASE [$Base]"
if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear la base.' }
foreach ($archivo in '01_modelo.sql','02_unificar.sql','03_datos.sql') {
    & sqlcmd @opciones -d $Base -i (Join-Path $PSScriptRoot $archivo)
    if ($LASTEXITCODE -ne 0) { throw "Fallo $archivo en la nueva base $Base. Revisa el mensaje de SQL." }
}
Write-Host "Demo preparada en $Servidor / $Base."
