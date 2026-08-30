# =====================================================================
#  Utilidades comunes de las pruebas de Winzard
# ---------------------------------------------------------------------
#  REGLA DE ORO DE ESTA CARPETA
#  Ninguna prueba puede ejecutar winget, tocar el registro, instalar
#  nada ni cargar WPI_Moderno.ps1 entero. Se extrae LA FUNCION REAL del
#  fichero y se prueba en aislamiento.
#
#  Por que se extrae en vez de copiar:
#  durante el desarrollo, copiar una funcion a mano al banco de pruebas
#  dio resultados FALSOS tres veces en un dia. La copia se quedaba vieja
#  o mal transcrita y las pruebas median otra cosa. Extraer del fichero
#  real garantiza que se prueba lo que de verdad se ejecuta.
# =====================================================================

$script:PruebasRaiz  = Split-Path -Parent $PSCommandPath
$script:ProyectoRaiz = Split-Path -Parent $script:PruebasRaiz
$script:FicheroWpi   = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'

function Get-FuncionReal {
    <#
    .SYNOPSIS
      Extrae una funcion de WPI_Moderno.ps1 por su nombre, usando el
      arbol sintactico (AST) y no expresiones regulares.

    .DESCRIPTION
      Se usa AST a proposito. Un intento anterior con una expresion
      regular no codiciosa corto la funcion en la primera llave de
      cierre -- que pertenecia a una funcion ANIDADA -- y devolvio media
      funcion. Las pruebas pasaron a medir algo que no existia.

      El AST conoce la estructura real del codigo y no se equivoca con
      llaves anidadas, cadenas que contienen llaves ni comentarios.
    #>
    param(
        [Parameter(Mandatory)][string]$Nombre,
        [string]$Ruta = $script:FicheroWpi
    )
    if (-not (Test-Path -LiteralPath $Ruta)) { throw "No se encuentra $Ruta" }

    $errs = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Ruta, [ref]$null, [ref]$errs)
    if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

    $f = $ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $Nombre
    }, $true) | Select-Object -First 1

    if (-not $f) { throw "No se encontro la funcion '$Nombre' en $Ruta" }
    return $f.Extent.Text
}

function Get-CodigoFunciones {
    <#
    .SYNOPSIS
      Devuelve el CODIGO de una o varias funciones, listo para definir.

    .NOTES
      Devuelve texto en vez de definir las funciones el mismo a proposito.
      Una funcion de PowerShell tiene su propio ambito: lo que defina ahi
      dentro no llega a quien la llama. La prueba tiene que hacer:

          . ([scriptblock]::Create((Get-CodigoFunciones 'MiFuncion')))

      El punto delante ejecuta el bloque en el ambito de la prueba, y asi
      la funcion queda disponible.
    #>
    param(
        [Parameter(Mandatory)][string[]]$Nombre,
        [string]$Ruta = $script:FicheroWpi
    )
    $partes = foreach ($n in $Nombre) { Get-FuncionReal -Nombre $n -Ruta $Ruta }
    return ($partes -join "`n`n")
}

# ---------------------------------------------------------------------
#  Marcador de resultados
# ---------------------------------------------------------------------
$script:Casos = @()

function Probar {
    <# Registra un caso. Se compara SIEMPRE con lo esperado, nunca "a ojo". #>
    param(
        [Parameter(Mandatory)][string]$Caso,
        [Parameter(Mandatory)]$Esperado,
        [Parameter(Mandatory)]$Obtenido
    )
    $ok = ([string]$Esperado -eq [string]$Obtenido)
    $script:Casos += [pscustomobject]@{ Caso = $Caso; Esperado = $Esperado; Obtenido = $Obtenido; Ok = $ok }
    $marca = if ($ok) { '  ok  ' } else { ' FALLA' }
    $color = if ($ok) { 'DarkGray' } else { 'Red' }
    Write-Host ('  [{0}] {1,-48} esperado={2,-22} obtenido={3}' -f $marca, $Caso, "'$Esperado'", "'$Obtenido'") -ForegroundColor $color
}

function Resumen {
    <# Devuelve 0 si todo pasa, 1 si algo falla. Es el codigo de salida. #>
    param([string]$Titulo, [int]$Esperados = 0)
    $ok  = @($script:Casos | Where-Object { $_.Ok }).Count
    $mal = @($script:Casos | Where-Object { -not $_.Ok }).Count
    Write-Host ''
    # CERO CASOS ES UN FALLO, NO UN EXITO.
    # Si una prueba revienta antes de comprobar nada, "0 de 0 correctos"
    # se leeria como que todo va bien. Ese es exactamente el falso OK
    # contra el que va este proyecto.
    if (@($script:Casos).Count -eq 0) {
        Write-Host ('  {0}: NO SE EJECUTO NINGUN CASO (la prueba fallo antes de empezar)' -f $Titulo) -ForegroundColor Red
        return 1
    }
    # (v1.4.3) CASOS A MEDIAS TAMBIEN SON UN FALLO.
    #
    # Ya se protegia el "cero casos", pero no el caso intermedio: si una
    # bateria revienta en mitad -- una expresion mal escrita, un argumento
    # nulo -- los casos que SI llegaron a ejecutarse salian verdes y el
    # resumen decia "10 de 10 correctos" habiendo escrito doce.
    #
    # Se descubrio el 30/08/2026 escribiendo una prueba nueva: dos
    # comprobaciones petaron y la bateria dio verde igual. Es el mismo
    # falso OK de siempre, esta vez dentro del propio arnes.
    #
    # Quien llame pone cuantos casos escribio. Si se ejecutaron menos, rojo.
    if ($Esperados -gt 0 -and @($script:Casos).Count -lt $Esperados) {
        Write-Host ('  {0}: SOLO SE EJECUTARON {1} DE {2} CASOS (la prueba se rompio por el camino)' -f $Titulo, @($script:Casos).Count, $Esperados) -ForegroundColor Red
        return 1
    }
    if ($mal -eq 0) {
        Write-Host ('  {0}: {1} de {1} correctos' -f $Titulo, $ok) -ForegroundColor Green
        return 0
    }
    Write-Host ('  {0}: {1} correctos, {2} FALLIDOS' -f $Titulo, $ok, $mal) -ForegroundColor Red
    return 1
}
