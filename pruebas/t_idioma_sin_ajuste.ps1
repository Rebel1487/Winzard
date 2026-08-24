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

# --- 1: el idioma lo decide UNA sola funcion ---
# Antes se decidia en dos sitios distintos, y los dos llegaban tarde.
Probar 'existe Initialize-WpiLang' 'True' `
    ([bool]($src -match 'function Initialize-WpiLang'))

$fnLang = Get-CodigoFunciones 'Initialize-WpiLang'
Probar 'consulta el idioma de Windows' 'True' `
    ([bool]($fnLang -match 'CurrentUICulture\.TwoLetterISOLanguageName'))

# --- 2: y se decide ANTES de que nadie escriba en pantalla ---
# Este es el corazon del arreglo. Medido instalando una ISO en ingles: el
# idioma se leia bien y aun asi los primeros mensajes salian en espanol,
# porque cuando se imprimieron nadie habia decidido todavia el idioma.
# La llamada tiene que ir pegada a L2, que es donde nace la traduccion.
$iL2   = $src.IndexOf('function L2([string]$es, [string]$en)')
$iCall = $src.IndexOf("`nInitialize-WpiLang")
Probar 'se decide justo despues de definir L2' 'True' `
    ($iL2 -gt 0 -and $iCall -gt $iL2 -and ($iCall - $iL2) -lt 2600)

# --- 3: solo se mira la cultura cuando NO hay ajuste guardado ---
# Mirarla siempre pisaria la eleccion del usuario: un fallo peor.
Probar 'solo mira la cultura si no hay ajuste' 'True' `
    ([bool]($fnLang -match 'if \(-not \$hayAjuste\) \{'))

# --- 4: un ajuste vacio no cuenta como ajuste ---
# wpi_settings.json puede existir con Lang ausente o vacio. Si eso
# contara, volveriamos al espanol forzado.
Probar 'un Lang vacio no se toma por elegido' 'True' `
    ([bool]($fnLang -match "\`$null -ne \`$s\.Lang -and \[string\]\`$s\.Lang -ne ''"))

# --- 5: y ya no queda ninguna copia suelta decidiendo por su cuenta ---
# Si volviera a haber dos, volverian a desincronizarse.
Probar 'no quedan bloques sueltos fijando el idioma' '0' `
    (([regex]::Matches($src, '\$__hayAjuste')).Count)

# --- 4: sin catch vacios ---
# Que no se pueda leer la cultura no puede quedar en silencio.
$fnSinCom = [regex]::Replace([regex]::Replace($fnLang, '(?s)<#.*?#>', ''), '(?m)(?<!`)#.*$', '')
Probar 'el bloque del idioma no se traga los fallos' '0' `
    (([regex]::Matches($fnSinCom, 'catch\s*\{\s*\}')).Count)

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
