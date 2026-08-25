# =====================================================================
#  Las dos guias existen en los dos idiomas, y viajan en el correcto
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Winzard genera dos guias largas: la de crear la ISO y la de probarla
#  en una maquina virtual. Se ven en DOS sitios:
#
#    1. En la propia ventana, con los botones "Guia".
#    2. Copiadas DENTRO de cada kit, para quien monte la imagen.
#
#  Estaban SOLO EN ESPANOL. 5.778 y 5.351 caracteres de castellano para
#  quien usara Winzard en ingles. Y la de la maquina virtual es la que
#  explica el problema mas comun de todos -- la pantalla negra de
#  VirtualBox --, o sea que el que mas la necesita es justo el que esta
#  atascado.
#
#  POR QUE NO LO VIO NADIE
#  Ninguna comprobacion de traduccion las tocaba: no son mensajes de
#  consola ni claves del diccionario, son dos textos enteros devueltos
#  por una funcion. La v1.4.1 anuncio haber arreglado "una imagen en
#  ingles corria entera en espanol" y esto seguia ahi.
#
#  Y HABIA UN SEGUNDO FALLO ENCIMA
#  El idioma de la imagen se calculaba DESPUES de escribir las guias en
#  el kit. Aunque hubiera existido la version inglesa, no habria llegado
#  a tiempo. Es la misma forma exacta del fallo del idioma de la v1.4.1:
#  decidido demasiado tarde para lo que ya se habia escrito.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Las guias existen en los dos idiomas ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)

# --- 1) Las dos funciones aceptan idioma ---
foreach ($fn in @('Get-IsoGuideText', 'Get-IsoVmGuideText')) {
    $cuerpo = Get-CodigoFunciones $fn
    Probar ($fn + ' acepta un idioma') 'True' `
        ([bool]($cuerpo -match "param\(\[string\]\`$Lang = \`$script:Lang\)"))
    Probar ($fn + ' tiene rama en ingles') 'True' `
        ([bool]($cuerpo -match "if \(\`$Lang -eq 'en'\)"))
}

# --- 2) Y las dos versiones dicen lo suyo, no son un copia y pega ---
# Sin esto, la prueba pasaria devolviendo el texto espanol en las dos
# ramas. Se comprueba con frases que SOLO pueden estar en una version.
$iso = Get-CodigoFunciones 'Get-IsoGuideText'
Probar 'la guia de la ISO tiene su titulo espanol' 'True' `
    ([bool]($iso -match 'CREAR UNA ISO DE WINDOWS A MEDIDA'))
Probar 'y su titulo ingles' 'True' `
    ([bool]($iso -match 'BUILD A CUSTOM WINDOWS ISO'))
Probar 'el aviso de Rufus esta en los dos idiomas' 'True' `
    ([bool]($iso -match 'NO MARQUES[\s\S]{0,40}NINGUNA CASILLA') -and `
     [bool]($iso -match 'DO NOT TICK ANY BOX'))

$vm = Get-CodigoFunciones 'Get-IsoVmGuideText'
Probar 'la guia de la VM tiene su titulo espanol' 'True' `
    ([bool]($vm -match 'PROBAR TU ISO EN UNA MAQUINA VIRTUAL'))
Probar 'y su titulo ingles' 'True' `
    ([bool]($vm -match 'TESTING YOUR ISO IN A VIRTUAL MACHINE'))

# --- 3) El consejo de la pantalla negra, en los dos ---
# Es el motivo de que esta guia exista. Si se traduce a medias y esta
# parte se queda fuera, la traduccion no sirve de nada.
Probar 'la pantalla negra se explica en espanol' 'True' `
    ([bool]($vm -match 'LA CPU NO SIRVE PARA SABER SI ESTA COLGADA'))
Probar 'y en ingles' 'True' `
    ([bool]($vm -match 'THE CPU IS NO USE FOR TELLING WHETHER IT IS HUNG'))
Probar 'la solucion comprobada, en espanol' 'True' `
    ([bool]($vm -match 'APAGA LA MAQUINA DEL TODO'))
Probar 'y en ingles' 'True' `
    ([bool]($vm -match 'POWER THE MACHINE OFF COMPLETELY'))

# --- 4) El kit las escribe en el idioma DE LA IMAGEN ---
# No en el de la ventana: quien monta una ISO en ingles para otra persona
# no tiene por que usar Winzard en ingles.
Probar 'el kit pasa el idioma a la guia de la ISO' 'True' `
    ([bool]($src -match "GUIA_ISO\.md'\) -Value \(Get-IsoGuideText -Lang \`$__langKit\)"))
Probar 'y a la de la maquina virtual' 'True' `
    ([bool]($src -match "GUIA_VM\.md'\) -Value \(Get-IsoVmGuideText -Lang \`$__langKit\)"))

# --- 5) Y ese idioma se decide ANTES de escribirlas ---
# Este es el fallo de encima: aunque exista la traduccion, si el idioma se
# calcula despues, no llega. Se compara la POSICION en el fichero.
$posIdioma = $src.IndexOf('$__langKit = ''es''')
$posGuia   = $src.IndexOf("GUIA_ISO.md') -Value (Get-IsoGuideText")
Probar 'el idioma se calcula antes de escribir las guias' 'True' `
    ($posIdioma -gt 0 -and $posGuia -gt 0 -and $posIdioma -lt $posGuia)

# --- 6) Y solo se calcula UNA vez ---
# Antes habia dos calculos, uno por sitio. Dos sitios que deciden lo
# mismo es como empezo el fallo del idioma de la v1.4.1.
Probar 'el idioma de la imagen se decide en un solo sitio' '1' `
    (([regex]::Matches($src, "\`$__langKit = 'es'")).Count)

exit (Resumen 'Guias en los dos idiomas')
