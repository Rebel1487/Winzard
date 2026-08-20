<#
.SYNOPSIS
    Ejecuta todas las pruebas de Winzard y devuelve un resumen.

.DESCRIPTION
    Complemento de Verificar_Proyecto.ps1, no sustituto:

        Verificar_Proyecto.ps1  mira el proyecto SIN ejecutarlo
                                (codificacion, sumas, traducciones, sintaxis)

        Ejecutar_Pruebas.ps1    EJECUTA las funciones de verdad y comprueba
                                que hacen lo que dicen

    Hacia falta porque el verificador llego a decir "28 de 28 correctos"
    mientras nueve avisos de la aplicacion estaban solo en español: esas
    cadenas quedaban fuera de lo que sabia mirar. El numero medía al
    verificador, no al producto.

    NINGUNA prueba de esta carpeta ejecuta winget, instala nada, toca el
    registro ni carga WPI_Moderno.ps1 entero. Extraen la funcion real del
    fichero y la prueban en aislamiento. Son seguras en cualquier equipo.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\Ejecutar_Pruebas.ps1
#>
[CmdletBinding()]
param(
    # Ejecuta solo las pruebas cuyo nombre contenga este texto.
    [string]$Filtro = ''
)

$raiz = Split-Path -Parent $PSCommandPath
$ficheros = Get-ChildItem -Path $raiz -Filter 't_*.ps1' -File | Sort-Object Name
if ($Filtro) { $ficheros = $ficheros | Where-Object { $_.Name -like "*$Filtro*" } }

if (@($ficheros).Count -eq 0) {
    Write-Host 'No se encontro ninguna prueba que ejecutar.' -ForegroundColor Red
    exit 1
}

Write-Host ''
Write-Host ('  PRUEBAS DE WINZARD  -  {0} fichero(s)' -f @($ficheros).Count) -ForegroundColor Cyan
Write-Host ('  ' + ('=' * 62)) -ForegroundColor DarkCyan

$resultados = @()
foreach ($f in $ficheros) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $f.FullName
    $codigo = $LASTEXITCODE
    $resultados += [pscustomobject]@{ Prueba = $f.BaseName; Ok = ($codigo -eq 0) }
    Write-Host ('  ' + ('-' * 62)) -ForegroundColor DarkGray
}

Write-Host ''
Write-Host '  RESUMEN' -ForegroundColor Cyan
Write-Host ('  ' + ('=' * 62)) -ForegroundColor DarkCyan
foreach ($r in $resultados) {
    $marca = if ($r.Ok) { 'OK  ' } else { 'FALLA' }
    $color = if ($r.Ok) { 'Green' } else { 'Red' }
    Write-Host ('   [{0}] {1}' -f $marca, $r.Prueba) -ForegroundColor $color
}

$fallan = @($resultados | Where-Object { -not $_.Ok }).Count
Write-Host ''
if ($fallan -eq 0) {
    Write-Host ('  TODO CORRECTO: {0} de {0} pruebas pasan.' -f @($resultados).Count) -ForegroundColor Green
    exit 0
}
Write-Host ('  {0} prueba(s) FALLAN de {1}. Corrigelas antes de distribuir.' -f $fallan, @($resultados).Count) -ForegroundColor Red
exit 1
