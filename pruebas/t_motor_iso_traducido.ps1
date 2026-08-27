# =====================================================================
#  El motor de creacion de la ISO habla el idioma de la imagen
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Winzard ESCRIBE otro guion -- Crear_ISO_WPI.ps1 -- como texto dentro
#  de un here-string, y ese guion es el que de verdad construye la
#  imagen. Lo lee y lo ejecuta quien monta la ISO, con permisos de
#  administrador, durante 25 minutos.
#
#  Salia ENTERO EN CASTELLANO. Tambien dentro de un kit construido con
#  -IsoLocale en-US. 106 mensajes en un idioma que quiza no habla.
#
#  Y NO LO VIO NINGUNA HERRAMIENTA porque para el analizador es un DATO,
#  no codigo: no lo lintea, no lo mira, no lo comprueba.
#
#  EL ARREGLO, Y POR QUE ASI
#  Se traduce EN UN SOLO SITIO -- dentro de Log, Die y Prog -- en vez de
#  en las 106 llamadas. Asi no se puede olvidar ninguna.
#
#  PERO SE OLVIDO UNA IGUALMENTE, Y ESO ES LO QUE VIGILA ESTA PRUEBA:
#  se envolvieron Log y Die, y se dejo Prog. Resultado: todos los
#  mensajes en ingles y LA FRANJA AZUL DE PROGRESO en castellano,
#  ocupando media pantalla. Lo cazo el dueno del proyecto en una captura
#  de una construccion inglesa.
#
#  Es el patron de siempre: una ruta de salida que ningun barrido mira.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El motor de la ISO habla el idioma de la imagen ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1) Las TRES vias de salida del motor pasan por el traductor ---
# Si manana se anade una cuarta, esta prueba no la vera: por eso el
# punto 4 cuenta las que hay.
Probar 'Log traduce' 'True' `
    ([bool]($src -match 'function Log\(\$m\) \{ \$m = TrI \$m;'))
Probar 'Die traduce' 'True' `
    ([bool]($src -match "function Die\(\`$m\) \{ Log \('ERROR: ' \+ \(TrI \`$m\)\)"))
Probar 'Prog traduce (la franja azul)' 'True' `
    ([bool]($src -match 'Write-Progress -Activity \(TrI ''Creando ISO WPI a medida''\) -Status \(TrI \$s\)'))

# --- 2) Y no queda ninguna via sin envolver ---
# Se cuentan las funciones de salida del motor. Si aparece una nueva sin
# TrI, esta cuenta lo delata.
$motor = ''
$m = [regex]::Match($src, "(?s)function New-IsoBuildScriptText \{\r?\n@'\r?\n(.*?)\r?\n'@")
if ($m.Success) { $motor = $m.Groups[1].Value }
Probar 'se localizo el motor dentro del fichero' 'True' ($motor.Length -gt 20000)

$salidasSinTraducir = 0
foreach ($nombre in @('Log', 'Die', 'Prog')) {
    $def = [regex]::Match($motor, ('(?m)^function ' + $nombre + '\(.*$'))
    if ($def.Success -and $def.Value -notmatch 'TrI') { $salidasSinTraducir++ }
}
Probar 'ninguna via de salida del motor sin traducir' '0' $salidasSinTraducir

# --- 3) El idioma sale de la imagen, no del equipo que la construye ---
# Quien monta una ISO en ingles para otra persona no tiene por que usar
# Winzard en ingles.
Probar 'el idioma del motor sale de kit-config.json' 'True' `
    ([bool]($src -match "if \(\[string\]\`$cfg\.Locale -and \(\[string\]\`$cfg\.Locale\) -notmatch '\^es'\) \{ \`$script:IsoLang = 'en' \}"))

# --- 4) El diccionario cubre lo que se ve ---
$claves = ([regex]::Matches($src, "\`$script:TrIso\['")).Count
Probar 'el diccionario del motor tiene entradas' 'True' ($claves -gt 100)

# Las cuatro que se olvidaron la primera vez: la franja de progreso
foreach ($t in @('Creando ISO WPI a medida', 'Contenido de la ISO copiado. Preparando ediciones...',
                 'Ensamblando la ISO final (oscdimg)...')) {
    Probar ('la franja: ' + $t.Substring(0, [Math]::Min(34, $t.Length))) 'True' `
        ([bool]($src -match ("\`$script:TrIso\['" + [regex]::Escape($t) + "'\]")))
}

# --- 5) Los trozos que van DENTRO del mensaje, no al principio ---
# Casi todos los mensajes se arman como 'prefijo ' + $variable + ' sufijo'.
# El prefijo se traduce buscando el mas largo que encaje; el SUFIJO no lo
# alcanza nadie. Salio asi "Offline debloat: 41 patrones procesados."
Probar 'hay diccionario de trozos internos' 'True' `
    ([bool]($src -match "\`$script:TrIsoDentro\["))
Probar 'el sufijo de patrones procesados esta' 'True' `
    ([bool]($src -match "TrIsoDentro\[' patrones procesados\.'\]"))
Probar 'y los estados por edicion tambien' 'True' `
    ([bool]($src -match "TrIsoDentro\[': guardando cambios \(tarda varios minutos\)\.\.\.'\]"))

# --- 6) Los prefijos conservan su espacio final ---
# Sin el sale "created at:D:\salida" pegado. Se comprueba en los que
# acaban en dos puntos y espacio, que son los que mas se ven.
$malos = 0
foreach ($mm in [regex]::Matches($src, "\`$script:TrIso\['((?:[^']|'')+)'\]='((?:[^']|'')*)'")) {
    $es = $mm.Groups[1].Value; $en = $mm.Groups[2].Value
    if ($es.EndsWith(' ') -and -not $en.EndsWith(' ')) { $malos++ }
}
Probar 'ningun prefijo pierde su espacio final' '0' $malos

exit (Resumen 'Motor de la ISO traducido')
