# =====================================================================
#  Traducir cada pieza ANTES de componer el texto
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El diccionario de traducciones busca el texto ENTERO como clave. Si se
#  compone primero y se traduce despues, el resultado no coincide con
#  ninguna clave, la traduccion no encuentra nada y devuelve el original.
#
#  Resultado: la version inglesa mostraba textos en español. Se
#  encontraron cuatro asi, y uno era un DIALOGO ENTERO:
#
#      (Tr ('INSTALADA' + $extra))          -> "INSTALADA  (solo en la...)"
#      (Tr ('estado: ' + $state))           -> "estado: no instalada"
#      (Tr ('Kit generado en:' + ... ))     -> el aviso completo en español
#
#  Y lo peor: el verificador NO puede verlo. Solo mira literales sueltos
#  que pasan por la traduccion; un texto compuesto queda fuera de su
#  alcance. Por eso decia "sin fugas de español" con estas cuatro dentro.
#
#  LA REGLA: se traduce cada pieza y LUEGO se pegan.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Nada se traduce despues de componerlo ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: nadie traduce el resultado de un formato con -f ---
# Patron:  (Tr ('algo {0}' -f $x))
$conFormato = @([regex]::Matches($src, '\(\s*Tr\s+\([^()]*-f[^()]*\)\s*\)'))
foreach ($m in $conFormato) { Write-Host ('         ' + $m.Value) -ForegroundColor Yellow }
Probar 'traducciones sobre un texto ya formateado' '0' $conFormato.Count

# --- 2: nadie traduce el resultado de pegar cadenas ---
# Patron:  (Tr ('algo' + $x))
$conSuma = @([regex]::Matches($src, "\(\s*Tr\s+\(\s*'[^']*'\s*\+"))
foreach ($m in $conSuma) { Write-Host ('         ' + $m.Value) -ForegroundColor Yellow }
Probar 'traducciones sobre cadenas ya pegadas' '0' $conSuma.Count

# --- 3: los textos concretos que se arreglaron NO deben volver ---
# Anclas por si alguien reescribe la zona y repite el patron.
Probar 'no vuelve el aviso de app instalada compuesto' 'False' `
    ([bool]($src -match "Tr \('INSTALADA' \+"))
Probar 'no vuelve el estado compuesto'                 'False' `
    ([bool]($src -match "Tr \('estado: ' \+"))
Probar 'no vuelve el aviso del kit compuesto'          'False' `
    ([bool]($src -match "Tr \('Kit generado en:' \+"))

# --- 4: y las piezas sueltas SI tienen su traduccion ---
# Si faltara alguna, el arreglo habria cambiado una fuga por otra.
$piezas = @(
    'INSTALADA'
    '(solo en la imagen del sistema)'
    '(usuario + sistema)'
    'estado:'
    'HABILITADO (instalada)'
    'no instalada'
    'no presente'
    'Kit generado en:'
)
$sinClave = New-Object System.Collections.ArrayList
foreach ($p in $piezas) {
    $esc = [regex]::Escape($p)
    if ($src -notmatch ("(?m)^\`$script:TrMap\['" + $esc + "'\]")) { [void]$sinClave.Add($p) }
}
foreach ($p in $sinClave) { Write-Host ('         sin traduccion: ' + $p) -ForegroundColor Yellow }
Probar 'las piezas sueltas tienen su traduccion' '0' $sinClave.Count

# --- 5: el diccionario sigue teniendo pares completos ---
#
# Una clave cuya traduccion sea IDENTICA al original suele ser un descuido:
# se copio la linea y no se llego a traducir. Pero hay excepciones reales --
# nombres de producto y terminos tecnicos que no se traducen -- y por eso
# van en una lista explicita en vez de aflojar la comprobacion.
#
# Ponerlas aqui a mano tiene una ventaja: una pareja identica NUEVA sigue
# fallando, y quien la añada tiene que decidir si es un descuido o una
# excepcion de verdad. Aflojar el patron habria dejado pasar las dos cosas.
$identicasAdrede = @(
    '3x turbo'      # termino tecnico, igual en los dos idiomas
    'Phone Link.'   # nombre de producto de Microsoft
)
$paresIguales = New-Object System.Collections.ArrayList
foreach ($m in [regex]::Matches($src, "(?m)^\`$script:TrMap\['((?:[^']|'')*)'\]\s*=\s*'((?:[^']|'')*)'")) {
    $k = $m.Groups[1].Value; $v = $m.Groups[2].Value
    if ($k -ceq $v -and $k -match '[a-z]{4}' -and $k -match '\s' -and $identicasAdrede -notcontains $k) {
        [void]$paresIguales.Add($k)
    }
}
foreach ($p in $paresIguales) { Write-Host ('         identica: ' + $p) -ForegroundColor Yellow }
Probar 'traducciones identicas al original (posible descuido)' '0' $paresIguales.Count

exit (Resumen 'Traducir antes de componer')
