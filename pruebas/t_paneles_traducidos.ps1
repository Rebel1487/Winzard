# =====================================================================
#  Ningun panel de la ventana se queda en castellano
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Los rotulos de la ventana se escriben en castellano a proposito y se
#  traducen despues, recorriendo el arbol con Translate-Tree. Es un
#  sistema comodo, pero tiene DOS puntos ciegos, y los dos dejan
#  pantallas enteras en castellano sin que nadie se entere:
#
#    1) UN ROTULO SIN CLAVE EN EL DICCIONARIO.
#       Translate-Tree busca el texto en el diccionario. Si no esta, lo
#       deja tal cual y no se queja. El boton sigue diciendo 'Marcar
#       todo' en una ventana inglesa.
#
#    2) UN PANEL QUE SE CONSTRUYE Y NO SE TRADUCE.
#       Los paneles se montan a mano cuando se visitan por primera vez.
#       Cada Build-*UI tiene que ir seguido de su Translate-Tree. Si
#       alguien anade un panel nuevo y se olvida de esa linea, ese panel
#       -- entero -- se queda en castellano.
#
#  POR QUE HACIA FALTA
#  Ninguna de las 43 pruebas miraba esto. Se comprobo a mano durante una
#  auditoria: hoy los dos puntos estan limpios. Esta prueba existe para
#  que SIGAN estandolo, que en este proyecto ya han vuelto tres fallos
#  arreglados y los tres por lo mismo -- nadie escribio la prueba.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Ningun panel se queda en castellano ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
# Sin comentarios: un ejemplo dentro de un comentario no es un rotulo.
$sc  = [regex]::Replace($src, '(?s)<#.*?#>', '')
$sc  = [regex]::Replace($sc, '(?m)(?<!`)#.*$', '')

# ---------------------------------------------------------------------
#  1) Todo rotulo castellano tiene su clave en el diccionario
# ---------------------------------------------------------------------
$claves = @{}
foreach ($m in [regex]::Matches($src, "\`$script:TrMap\['((?:[^']|'')+)'\]")) {
    $claves[$m.Groups[1].Value.Replace("''", "'")] = $true
}
Probar 'el diccionario tiene claves que mirar' 'True' ($claves.Count -gt 1000)

# Palabras que delatan que un texto es castellano. No vale con mirar si
# lleva tildes: en este proyecto se escribe sin ellas.
$es = 'el|la|los|las|del|una|unos|unas|que|para|con|por|se|su|sus|abrir|cerrar|buscar|' +
      'aplicar|guardar|crear|quitar|volver|siguiente|atras|aceptar|cancelar|ajustes?|' +
      'carpeta|equipo|todo|todos|todas|ahora|manuales|registros|mi|mis|desde|sin|marcar|' +
      'ver|tomar|comparar|verificar|exportar|importar|restaurar|recargar|confirmar|' +
      'instalad\w*|desinstalad\w*|seleccionad\w*|recomendad\w*'

function Get-RotulosSinClave {
    <# Devuelve los rotulos castellanos que el diccionario no sabria traducir. #>
    param([string]$Codigo, [hashtable]$Claves)
    $sin = @()
    foreach ($prop in @('Content', 'Text', 'Header', 'Title', 'ToolTip')) {
        foreach ($m in [regex]::Matches($Codigo, ('\.' + $prop + "\s*=\s*'((?:[^']|''){4,})'"))) {
            $t = $m.Groups[1].Value.Replace("''", "'")
            if ($t -notmatch ('(?i)\b(' + $es + ')\b')) { continue }
            if ($Claves.ContainsKey($t)) { continue }
            $sin += ('{0} = {1}' -f $prop, $t)
        }
    }
    return @($sin | Sort-Object -Unique)
}

$sinClave = @(Get-RotulosSinClave -Codigo $sc -Claves $claves)
foreach ($t in $sinClave) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ningun rotulo de la ventana sin clave en el diccionario' '0' $sinClave.Count

# CONTROL: el barrido tiene que cazar uno puesto a proposito.
# Sin esto, el '0' de arriba podria significar "no encontre nada porque
# no se buscar", que es el fallo que persigue este proyecto entero.
$cebo = "`$b.Content = 'Aplicar los ajustes recomendados'"
Probar 'y cazaria un rotulo nuevo sin traduccion' '1' `
    (@(Get-RotulosSinClave -Codigo $cebo -Claves $claves).Count)
# Y no acusa a uno que SI esta en el diccionario.
$unaClave = @($claves.Keys | Where-Object { $_ -match ('(?i)\b(' + $es + ')\b') -and $_.Length -gt 6 })[0]
Probar 'y no acusa a un rotulo que si esta traducido' '0' `
    (@(Get-RotulosSinClave -Codigo ("`$b.Content = '" + $unaClave.Replace("'", "''") + "'") -Claves $claves).Count)

# ---------------------------------------------------------------------
#  2) Todo panel que se construye, se traduce
# ---------------------------------------------------------------------
# Se mira la llamada Y LAS TRES LINEAS SIGUIENTES: en varios sitios la
# traduccion va en la linea de debajo, con el sello de tiempo de la
# cache en medio. Exigir que este en la misma linea daria falsos avisos.
$lineas = $sc -split "`r?`n"
$paneles = @([regex]::Matches($sc, '(?m)^function\s+(Build-\w*UI)\b') |
             ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
Probar 'hay paneles que construir' 'True' ($paneles.Count -ge 8)

# Estas dos llamadas NO pintan pantalla: solo rellenan el texto del
# informe de hardware para copiarlo al portapapeles o guardarlo en un
# fichero. Ahi no hay nada que traducir, y el camino que SI se ve pasa
# por Translate-Tree unas lineas mas arriba.
$exentas = @('$script:HwReportText')

function Get-PanelesSinTraducir {
    param([string[]]$Lineas, [string[]]$Paneles, [string[]]$Exentas)
    $malos = @()
    for ($i = 0; $i -lt $Lineas.Count; $i++) {
        $ln = $Lineas[$i]
        if ($ln -match '^\s*function\s') { continue }
        foreach ($p in $Paneles) {
            if ($ln -notmatch ('\b' + [regex]::Escape($p) + '\b')) { continue }
            $exenta = $false
            foreach ($e in $Exentas) { if ($ln -like ('*' + $e + '*')) { $exenta = $true } }
            if ($exenta) { continue }
            $ventana = ($Lineas[$i..([Math]::Min($i + 3, $Lineas.Count - 1))] -join "`n")
            if ($ventana -notmatch 'Translate-Tree') {
                $malos += ('linea {0}: {1}' -f ($i + 1), $ln.Trim())
            }
        }
    }
    return @($malos)
}

$sinTraducir = @(Get-PanelesSinTraducir -Lineas $lineas -Paneles $paneles -Exentas $exentas)
foreach ($t in $sinTraducir) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ningun panel se construye sin traducirse despues' '0' $sinTraducir.Count

# CONTROL: un panel nuevo sin su Translate-Tree tiene que salir.
$ceboPanel = @(
    'if ($sel -eq ''@NUEVO'') {',
    '    try { Build-NuevoUI } catch {}',
    '    return',
    '}'
)
Probar 'y cazaria un panel nuevo sin traducir' '1' `
    (@(Get-PanelesSinTraducir -Lineas $ceboPanel -Paneles @('Build-NuevoUI') -Exentas @()).Count)
# Y el mismo panel, bien puesto, no salta.
$ceboBueno = @(
    'if ($sel -eq ''@NUEVO'') {',
    '    try { Build-NuevoUI } catch {}',
    '    try { Translate-Tree $script:NuevoScroll } catch {}',
    '    return',
    '}'
)
Probar 'y no acusa al que si se traduce' '0' `
    (@(Get-PanelesSinTraducir -Lineas $ceboBueno -Paneles @('Build-NuevoUI') -Exentas @()).Count)

exit (Resumen 'Paneles traducidos')
