# =====================================================================
#  Los textos largos que muestra la VENTANA estan en el traductor
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Los recuadros informativos de la ventana (los "Mas informacion" que se
#  despliegan) reciben su texto como un literal escrito ahi mismo. Para
#  que salgan en ingles, ese literal tiene que existir TAL CUAL como
#  clave del traductor. Si alguien cambia una coma en la ventana y no en
#  el traductor, la clave deja de coincidir y el recuadro entero sale en
#  espanol, sin error, sin aviso y sin que ninguna prueba se queje.
#
#  ASI PASO, Y CON EL PEOR TEXTO POSIBLE (25/08/2026)
#  El dia antes se corrigio el consejo de la pantalla negra de VirtualBox
#  -- el consejo viejo mandaba desactivar UEFI y Arranque seguro, que NO
#  arregla el cuelgue y ademas rompe el arranque de Windows 11. Se
#  corrigio en el traductor y en la guia que se copia dentro del kit.
#
#  Pero NO en la linea que la ventana pasa al recuadro.
#
#  Resultado: quien abria el apartado de la ISO seguia leyendo el consejo
#  viejo y equivocado; y en ingles lo leia ademas en espanol, porque la
#  clave ya no existia. Dos fallos de una sola linea sin tocar.
#
#  El escaneo de abajo lo encontro en el primer intento. Y encontro UNO,
#  no ninguno: por eso valia la pena escribirlo.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Los textos largos de la ventana pasan por el traductor ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1) Todas las claves del traductor ---
$claves = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($m in [regex]::Matches($src, "\`$script:TrMap\['((?:[^']|'')+)'\]\s*=")) {
    [void]$claves.Add($m.Groups[1].Value)
}
Probar 'el traductor tiene claves que mirar' 'True' ($claves.Count -gt 1000)

# --- 2) Todo lo que la ventana pasa a un recuadro informativo ---
$sinTraducir = @()
$mirados = 0
foreach ($m in [regex]::Matches($src, "New-InfoExpander\s+'((?:[^']|'')+)'\s+'((?:[^']|'')+)'")) {
    foreach ($g in @($m.Groups[1].Value, $m.Groups[2].Value)) {
        $mirados++
        if (-not $claves.Contains($g)) {
            $sinTraducir += ($g.Substring(0, [Math]::Min(90, $g.Length)))
        }
    }
}
Probar 'hay recuadros informativos que mirar' 'True' ($mirados -gt 20)

foreach ($t in $sinTraducir) { Write-Host ('         SIN TRADUCIR: ' + $t + '...') -ForegroundColor Yellow }
Probar 'ningun recuadro de la ventana se queda sin traducir' '0' $sinTraducir.Count

# --- 3) Y el escaneo sabria verlo si volviera a pasar ---
# Sin esto, la prueba pasaria igual de bien si el buscador dejara de
# encontrar recuadros. Ya ha pasado tres veces en este proyecto que una
# comprobacion daba cero porque no miraba donde debia.
$falso = "New-InfoExpander 'Titulo que no existe en el traductor' 'Cuerpo que tampoco existe' '#FF000000'"
$pillados = 0
foreach ($m in [regex]::Matches($falso, "New-InfoExpander\s+'((?:[^']|'')+)'\s+'((?:[^']|'')+)'")) {
    foreach ($g in @($m.Groups[1].Value, $m.Groups[2].Value)) {
        if (-not $claves.Contains($g)) { $pillados++ }
    }
}
Probar 'y pillaria uno nuevo si se colara' '2' $pillados

# --- 4) El consejo de la pantalla negra dice lo que de verdad funciona ---
# Este es el texto concreto que se quedo viejo. Se comprueba por lo que
# tiene que decir, no solo por estar traducido.
$negra = [regex]::Matches($src, "PANTALLA NEGRA TRAS INSTALAR[\s\S]{0,1400}")
Probar 'el consejo de la pantalla negra es el nuevo' 'True' ($negra.Count -ge 2)
Probar 'manda mirar el DISCO, no la CPU' 'True' `
    ([bool]($src -match 'NO te fies de la CPU'))
Probar 'y da la solucion comprobada (apagado completo)' 'True' `
    ([bool]($src -match 'apaga la maquina DEL TODO'))

# --- 5) Y el consejo viejo y equivocado ya no esta en ningun sitio ---
# Desactivar UEFI y Arranque seguro no arregla el cuelgue, y ademas deja
# a Windows 11 sin poder arrancar como toca.
$viejo = ([regex]::Matches($src, 'METODO 1: Configuracion > Sistema y desactiva UEFI')).Count
if ($viejo -gt 0) {
    Write-Host '         sigue el consejo viejo de desactivar UEFI/Secure Boot' -ForegroundColor Yellow
}
Probar 'ya no queda el consejo viejo de desactivar UEFI' '0' $viejo

exit (Resumen 'Textos de la ventana traducidos')
