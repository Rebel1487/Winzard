# =====================================================================
#  Sin ajuste guardado, el idioma se toma del de Windows
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El primer arranque -- el que corre solo al llegar al escritorio tras
#  instalar desde una ISO -- decidia su idioma asi:
#
#      $script:Lang = 'es'
#      if (hay wpi_settings.json con Lang=en) { $script:Lang = 'en' }
#
#  En un Windows RECIEN INSTALADO ese fichero no existe. Y el selector de
#  idioma no se muestra en el primer arranque, porque vive en consola y
#  no en ventana.
#
#  CONSECUENCIA MEDIDA (23/08/2026, preparando la prueba en ingles):
#  una ISO creada en INGLES arrancaba con TODO el primer arranque en
#  ESPANOL -- el banner, los avisos, el resumen y el informe HTML.
#
#  Para quien no habla espanol, el programa que le acaba de instalar el
#  Windows le habla en un idioma que no entiende, justo en el momento en
#  que esta decidiendo si fiarse de el.
#
#  Y no lo cazaba nadie: el verificador comprueba que las cadenas ESTEN
#  traducidas, no que se ELIJA la traduccion. Estaban todas. Simplemente
#  no se usaban nunca.
#
#  AHORA: sin ajuste guardado se mira el idioma del propio Windows, que
#  es exactamente lo que el selector de idioma ya hacia para proponer su
#  opcion por defecto.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El idioma sale del de Windows cuando no hay ajuste ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: los DOS sitios que fijan el idioma consultan la cultura ---
# Hay dos: uno para el modo desatendido y otro general. Si solo se
# arreglara uno, el fallo seguiria vivo por la otra mitad.
$conCultura = ([regex]::Matches($src, "CurrentUICulture\.TwoLetterISOLanguageName")).Count
Probar 'los dos sitios del idioma miran la cultura de Windows' 'True' ($conCultura -ge 3)

# --- 2: y solo cuando NO hay ajuste guardado ---
# Si mirara la cultura siempre, pisaria la eleccion del usuario, que es
# un fallo distinto y peor.
Probar 'solo se mira si no hay ajuste (primer sitio)' 'True' `
    ([bool]($src -match 'if \(-not \$__hayAjuste\) \{'))
Probar 'solo se mira si no hay ajuste (segundo sitio)' 'True' `
    ([bool]($src -match 'if \(-not \$__hayAjuste2\) \{'))

# --- 3: un ajuste vacio no cuenta como ajuste ---
# wpi_settings.json puede existir con Lang ausente o vacio. Si eso
# contara, volveriamos al espanol forzado.
Probar 'un Lang vacio no se toma por elegido' 'True' `
    ([bool]($src -match "\`$null -ne \`$____sL\.Lang -and \[string\]\`$____sL\.Lang -ne ''"))

# --- 4: sin catch vacios ---
# Que no se pueda leer la cultura no puede quedar en silencio.
$sinCom = [regex]::Replace([regex]::Replace($src, '(?s)<#.*?#>', ''), '(?m)(?<!`)#.*$', '')
$i = $sinCom.IndexOf('__hayAjuste2')
$bloque = if ($i -ge 0) { $sinCom.Substring([Math]::Max(0, $i - 200), 900) } else { '' }
Probar 'el bloque del idioma no se traga los fallos' '0' `
    (([regex]::Matches($bloque, 'catch\s*\{\s*\}')).Count)

# --- 5: el kit sin ventana ya no fuerza el espanol ---
Probar 'existe -IsoLocale' 'True' ([bool]($src -match '\[string\]\$IsoLocale'))
Probar 'el kit usa -IsoLocale y no un literal' 'True' `
    ([bool]($src -match '\$script:Wiz\.Locale = \$IsoLocale'))
Probar 'y valida el formato xx-XX' 'True' `
    ([bool]($src -match "ValidatePattern\('\^\[a-z\]\{2\}-\[A-Z\]\{2\}\`$'\)"))

# --- 6: por defecto sigue siendo es-ES ---
# Cambiar el valor por defecto le cambiaria el resultado a quien ya lo
# usa sin avisar.
Probar 'el valor por defecto sigue siendo es-ES' 'True' `
    ([bool]($src -match "\`$IsoLocale = 'es-ES'"))

exit (Resumen 'Idioma sin ajuste guardado')
