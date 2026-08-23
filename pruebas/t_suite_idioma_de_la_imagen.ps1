# =====================================================================
#  La suite de reparacion que viaja en la ISO va en el idioma de la ISO
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  La imagen personalizada lleva dentro la suite de reparacion, que
#  existe en dos idiomas: Suite_Reparacion_ES y Suite_Reparacion_EN.
#
#  Cual se metia se decidia por $script:Lang, o sea por el idioma de
#  QUIEN ESTA USANDO EL PROGRAMA. Para la ventana eso esta bien.
#
#  Pero al CREAR UNA ISO no: quien la crea puede estar en espanol y estar
#  montando una imagen en ingles para otra persona.
#
#  MEDIDO (23/08/2026): una ISO creada con -IsoLocale en-US desde un
#  Windows espanol llevaba dentro Suite_Reparacion_ES. El usuario ingles
#  habria abierto la suite de reparacion -- justo cuando su equipo tiene
#  un problema -- y se la habria encontrado en un idioma que no entiende.
#
#  El fichero de ajustes del kit SI llevaba "Lang": "en" correctamente.
#  Solo la suite se quedaba atras, y por eso se veia el descuadre.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La suite viaja en el idioma de la imagen ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1: la funcion admite que le digan el idioma ---
$fn = Get-CodigoFunciones 'Test-SuiteReparacionReady'
Probar 'Test-SuiteReparacionReady acepta -Lang' 'True' `
    ([bool]($fn -match 'param\(\[string\]\$Lang\)'))

# --- 2: y sin decirselo sigue funcionando como antes ---
# Hay otros dos sitios que la llaman sin parametro (la ventana). Si el
# valor por defecto cambiara, se les romperia el idioma a ellos.
Probar 'sin -Lang usa el idioma en curso' 'True' `
    ([bool]($fn -match 'if \(-not \$Lang\) \{ \$Lang = \$script:Lang \}'))

# --- 3: decide por $Lang, no por $script:Lang directamente ---
# Si quedara alguna comparacion contra $script:Lang dentro, el parametro
# seria decorativo.
$cuerpo = $fn -replace '(?s)<#.*?#>', ''
Probar 'ya no compara contra $script:Lang al elegir carpeta' '0' `
    (([regex]::Matches($cuerpo, '\$script:Lang -eq')).Count)
Probar 'elige la carpeta por $Lang' 'True' `
    ([bool]($cuerpo -match "if \(\`$Lang -eq 'en'\) \{ 'Suite_Reparacion_EN' \}"))

# --- 4: y quien crea la ISO le pasa el idioma DE LA IMAGEN ---
# Este es el corazon del arreglo: todo lo de arriba no sirve de nada si
# el que construye el kit sigue llamandola sin parametro.
Probar 'el kit la llama con el idioma de la imagen' 'True' `
    ([bool]($src -match 'Test-SuiteReparacionReady -Lang \$__langKit'))

# --- 5: ese idioma sale del Locale elegido, no del programa ---
Probar 'el idioma del kit sale del Locale de la imagen' 'True' `
    ([bool]($src -match "\[string\]\`$w\.Locale\) -notmatch '\^es'"))

# --- 6: y viaja dentro de la imagen para el primer arranque ---
Probar 'el kit escribe wpi_settings.json en el payload' 'True' `
    ([bool]($src -match "Join-Path \`$payload 'wpi_settings\.json'"))

# --- 7: si no se puede escribir, se dice ---
# Callarlo dejaria una imagen en ingles que arranca en espanol sin que
# nadie se entere, que es el fallo que esto viene a cerrar.
Probar 'avisa si no puede fijar el idioma del kit' 'True' `
    ([bool]($src -match 'No se pudo fijar el idioma dentro del kit'))

exit (Resumen 'Suite en el idioma de la imagen')
