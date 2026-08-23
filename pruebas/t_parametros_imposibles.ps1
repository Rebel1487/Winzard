# =====================================================================
#  Combinaciones de parametros que PowerShell rechaza al ejecutarlas
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Los cmdlets de PowerShell agrupan sus parametros en "juegos", y hay
#  combinaciones que no existen en ninguno. Al ejecutarlas no se lanza el
#  cmdlet: se lanza un error de enlace de parametros.
#
#  EL CASO REAL QUE LA ORIGINO (23/08/2026, v1.4.0 recien publicada)
#  Al corregir las rutas con corchetes se cambio -Path por -LiteralPath en
#  doce sitios. En uno quedo asi:
#
#      Split-Path -LiteralPath $Path -Parent
#
#  Que PowerShell 5.1 rechaza: -Parent vive en el juego de -Path, no en el
#  de -LiteralPath. Y encima sobraba, porque devolver la carpeta padre es
#  lo que Split-Path hace por defecto.
#
#  Efecto: al abrir un manual salia un error en rojo en la consola y el
#  boton "Abrir la carpeta de manuales" se quedaba sin saber que abrir.
#  Lo encontro el usuario a los diez minutos de descargar la version.
#
#  POR QUE NO LO CAZO NADA
#  No es un error de sintaxis, asi que la comprobacion de parseo lo daba
#  por bueno. Y no es una cadena de texto, asi que el verificador no lo
#  miraba. Solo aparece EJECUTANDO esa linea, y ninguna prueba abria esa
#  ventana.
#
#  COMO SE COMPRUEBA
#  Se recorre el codigo entero, se localiza cada llamada a un cmdlet real
#  de PowerShell y se mira si existe algun juego de parametros que
#  contenga TODOS los que usa. Si no existe ninguno, esa llamada fallara
#  siempre que se ejecute.
#
#  No hace falta ejecutar el programa: la informacion la da el propio
#  PowerShell con Get-Command.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Combinaciones de parametros que PowerShell rechazaria ===' -ForegroundColor Cyan

# Parametros comunes: no pertenecen a ningun juego concreto, valen en todos.
$comunes = @(
    'Verbose', 'Debug', 'ErrorAction', 'WarningAction', 'InformationAction',
    'ErrorVariable', 'WarningVariable', 'InformationVariable', 'OutVariable',
    'OutBuffer', 'PipelineVariable', 'WhatIf', 'Confirm'
)

function Get-CombinacionesImposibles {
    <#
      Devuelve las llamadas a cmdlet cuyo conjunto de parametros con nombre
      no encaja en ningun juego de parametros del cmdlet.
    #>
    param([Parameter(Mandatory)][string]$Ruta)

    $errores = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Ruta, [ref]$null, [ref]$errores)

    $llamadas = $ast.FindAll({
        param($n) $n -is [System.Management.Automation.Language.CommandAst]
    }, $true)

    $cache = @{}
    $malas = New-Object System.Collections.Generic.List[object]
    $revisadas = 0

    foreach ($c in $llamadas) {
        $nombre = $null
        try { $nombre = $c.GetCommandName() } catch { }
        if (-not $nombre) { continue }

        # Solo cmdlets del propio PowerShell. Las funciones del programa no
        # se miran: sus juegos de parametros son cosa suya.
        if (-not $cache.ContainsKey($nombre)) {
            $cmd = $null
            try { $cmd = Get-Command -Name $nombre -CommandType Cmdlet -ErrorAction Stop } catch { }
            $cache[$nombre] = $cmd
        }
        $cmd = $cache[$nombre]
        if (-not $cmd) { continue }

        $usados = New-Object System.Collections.Generic.List[string]
        $haySplat = $false
        foreach ($el in $c.CommandElements) {
            if ($el -is [System.Management.Automation.Language.CommandParameterAst]) {
                $usados.Add($el.ParameterName)
            } elseif ($el -is [System.Management.Automation.Language.VariableExpressionAst] -and $el.Splatted) {
                $haySplat = $true
            }
        }
        # Con splatting los parametros se deciden en ejecucion: no se puede
        # saber aqui, y suponerlo daria falsos positivos.
        if ($haySplat) { continue }

        $propios = @($usados | Where-Object { $comunes -notcontains $_ })
        if ($propios.Count -lt 2) { continue }   # con uno solo no hay conflicto posible

        $revisadas++

        # Resolver abreviaturas y alias: -Liter es -LiteralPath.
        $todos = $cmd.Parameters.Keys
        $resueltos = New-Object System.Collections.Generic.List[string]
        $dudoso = $false
        foreach ($p in $propios) {
            $exacto = @($todos | Where-Object { $_ -eq $p })
            if ($exacto.Count -eq 1) { $resueltos.Add($exacto[0]); continue }
            $prefijo = @($todos | Where-Object { $_ -like ($p + '*') })
            if ($prefijo.Count -eq 1) { $resueltos.Add($prefijo[0]); continue }
            $alias = @($cmd.Parameters.GetEnumerator() | Where-Object { $_.Value.Aliases -contains $p })
            if ($alias.Count -eq 1) { $resueltos.Add($alias[0].Key); continue }
            # Ni exacto, ni prefijo unico, ni alias: puede ser un parametro
            # dinamico. No se acusa sin estar seguro.
            $dudoso = $true
        }
        if ($dudoso) { continue }

        $encaja = $false
        foreach ($juego in $cmd.ParameterSets) {
            $delJuego = @($juego.Parameters | ForEach-Object { $_.Name })
            $fuera = @($resueltos | Where-Object { $delJuego -notcontains $_ })
            if ($fuera.Count -eq 0) { $encaja = $true; break }
        }

        if (-not $encaja) {
            $malas.Add([pscustomobject]@{
                Linea  = $c.Extent.StartLineNumber
                Cmdlet = $nombre
                Params = ($resueltos -join ', ')
                Texto  = ($c.Extent.Text -replace '\s+', ' ')
            })
        }
    }

    return [pscustomobject]@{ Revisadas = $revisadas; Malas = $malas }
}

# --- 1: el programa principal ---
$r = Get-CombinacionesImposibles -Ruta $script:FicheroWpi
foreach ($m in $r.Malas) {
    Write-Host ('         linea {0}: {1} ({2})' -f $m.Linea, $m.Cmdlet, $m.Params) -ForegroundColor Yellow
    $t = $m.Texto; if ($t.Length -gt 100) { $t = $t.Substring(0, 100) + '...' }
    Write-Host ('            ' + $t) -ForegroundColor DarkGray
}
Probar 'WPI_Moderno.ps1 sin combinaciones imposibles' '0' $r.Malas.Count

# Si el recorrido no encuentra llamadas que revisar, la prueba no esta
# midiendo nada y no debe pasar por las buenas.
Probar 'y se han revisado llamadas de verdad' 'True' ($r.Revisadas -ge 50)

# --- 2: el resto de guiones que se distribuyen ---
$raiz = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$otros = @(
    'Verificar_ISO.ps1'
    'Verificar_Proyecto.ps1'
    'Generar_Hashes.ps1'
    (Join-Path 'Suite_Reparacion_ES' (Join-Path 'src' 'suite_helper.ps1'))
    (Join-Path 'Suite_Reparacion_EN' (Join-Path 'src' 'suite_helper.ps1'))
)
foreach ($rel in $otros) {
    $ruta = Join-Path $raiz $rel
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) {
        Probar ('falta el fichero: ' + $rel) 'presente' 'AUSENTE'
        continue
    }
    $x = Get-CombinacionesImposibles -Ruta $ruta
    foreach ($m in $x.Malas) {
        Write-Host ('         linea {0}: {1} ({2})' -f $m.Linea, $m.Cmdlet, $m.Params) -ForegroundColor Yellow
    }
    Probar ((Split-Path -Leaf $rel) + ' sin combinaciones imposibles') '0' $x.Malas.Count
}

# --- 3: la prueba sabe reconocer el fallo que la origino ---
# Sin esto, la prueba podria estar rota y pasar siempre. Se comprueba
# contra el caso exacto de la v1.4.0.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('wpi_param_' + [Guid]::NewGuid().ToString('N') + '.ps1')
try {
    Set-Content -LiteralPath $tmp -Value '$x = Split-Path -LiteralPath $p -Parent' -Encoding ASCII
    $c = Get-CombinacionesImposibles -Ruta $tmp
    Probar 'detecta el caso real de la v1.4.0' '1' $c.Malas.Count

    # Y la forma correcta no debe delatarse como fallo.
    Set-Content -LiteralPath $tmp -Value '$x = Split-Path -LiteralPath $p' -Encoding ASCII
    $c2 = Get-CombinacionesImposibles -Ruta $tmp
    Probar 'y no acusa a la forma correcta' '0' $c2.Malas.Count
} finally {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Combinaciones de parametros')
