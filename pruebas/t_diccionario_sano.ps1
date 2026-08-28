# =====================================================================
#  El diccionario de traduccion esta sano, y los dialogos lo usan
# ---------------------------------------------------------------------
#  POR QUE HACE FALTA
#  El diccionario tiene 1.417 claves. Ese numero suena a cobertura, pero
#  no lo es por si solo: una tabla puede estar llena y aun asi dejar
#  medio programa en castellano. Aqui se comprueba que de verdad sirve.
#
#  QUE SE ENCONTRO
#
#  1) TREINTA CLAVES REPETIDAS, y SIETE con traducciones DISTINTAS.
#     En PowerShell la segunda asignacion pisa a la primera sin decir
#     nada, asi que alguien tradujo esas frases dos veces y una de las
#     dos se tiro a la basura. Y lo peor: en varias, la que ganaba era
#     la PEOR. Ejemplo real:
#
#         'Empiezan marcados los seguros recomendados.'
#            1a version:  ... start checked      <- correcto
#            2a version:  ... start marked       <- calco del castellano
#
#     En ingles las casillas se marcan con "checked". "Marked" se
#     entiende, pero delata la traduccion. Ganaba la mala.
#
#  2) UN VALOR POR DEFECTO SIN CLAVE.
#     Show-WpiPremiumDialog pinta su boton con (Tr $YesText), y el valor
#     por defecto era 'Aceptar', que no estaba en el diccionario. Todo
#     el que llamara sin indicar texto veia un boton que decia "Aceptar"
#     en la version inglesa.
#
#  Es la sexta ruta de salida del checklist: el texto llega POR
#  VARIABLE, y el literal esta en quien llama, no donde se imprime.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== El diccionario esta sano ===' -ForegroundColor Cyan

$src = [IO.File]::ReadAllText($script:FicheroWpi)
# OJO CON LA CLASE [^']: TAMBIEN ACEPTA SALTOS DE LINEA.
# El primer intento la uso tal cual y una "clave" podia abarcar varias
# entradas seguidas, contando repeticiones que no existian: dio tres
# falsos positivos. Se excluyen los saltos de linea a mano.
# =====================================================================
#  SE LEE LINEA A LINEA, NO CON UNA EXPRESION MULTILINEA
# ---------------------------------------------------------------------
#  Cada entrada del diccionario ocupa UNA linea. Leerlas de una en una
#  evita de raiz el problema que ya dio tres falsos positivos: en una
#  expresion regular, la clase [^'] TAMBIEN acepta saltos de linea, asi
#  que una "clave" podia abarcar varias entradas seguidas.
#
#  Y se leen las DOS formas de escribirlas: con comilla simple y con
#  comilla doble. La primera version solo miraba las simples y dejaba 33
#  entradas sin auditar -- las mas largas, las que llevan saltos de linea
#  o comillas dentro. Justo las mas faciles de estropear.
# =====================================================================
$entradas = New-Object System.Collections.ArrayList
$nSimple = 0; $nDoble = 0
foreach ($ln in ([IO.File]::ReadAllLines($script:FicheroWpi))) {
    if (-not $ln.StartsWith('$script:TrMap[')) { continue }
    $mS = [regex]::Match($ln, "^\`$script:TrMap\['((?:[^']|'')+)'\]='((?:[^']|'')*)'\s*$")
    if ($mS.Success) {
        [void]$entradas.Add(@{ K = $mS.Groups[1].Value.Replace("''","'"); V = $mS.Groups[2].Value.Replace("''","'"); Doble = $false })
        $nSimple++
        continue
    }
    $mD = [regex]::Match($ln, '^\$script:TrMap\["([^"]+)"\]="([^"]*)"\s*$')
    if ($mD.Success) {
        [void]$entradas.Add(@{ K = $mD.Groups[1].Value; V = $mD.Groups[2].Value; Doble = $true })
        $nDoble++
    }
}
Write-Host ('         (entradas: {0} con comilla simple, {1} con comilla doble)' -f $nSimple, $nDoble) -ForegroundColor DarkGray
Probar 'el diccionario tiene entradas que revisar' 'True' ($entradas.Count -ge 1000)

# ---------------------------------------------------------------------
#  1) Ni una clave repetida
# ---------------------------------------------------------------------
# OJO: LAS TABLAS DE POWERSHELL IGNORAN LAS MAYUSCULAS.
# Usar un @{} aqui daria el mismo fallo que se encontro en el producto:
# 'APARIENCIA' y 'Apariencia' contarian como una sola clave. Se usa un
# diccionario ORDINAL, que si las distingue.
$vistas = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
$repetidas = @()
$conflictivas = @()
$vacias = @()
foreach ($e in $entradas) {
    $k = [string]$e.K
    $v = [string]$e.V
    if ($vistas.ContainsKey($k)) {
        $repetidas += $k
        if ($vistas[$k] -ne $v) { $conflictivas += $k }
    }
    $vistas[$k] = $v
    if ($v -eq '') { $vacias += $k }
}
foreach ($k in ($conflictivas | Select-Object -First 8)) {
    Write-Host ('         dos traducciones distintas: ' + $k.Substring(0, [Math]::Min(66, $k.Length))) -ForegroundColor Yellow
}
Probar 'ninguna clave con dos traducciones distintas' '0' $conflictivas.Count
Probar 'ninguna clave repetida'                        '0' $repetidas.Count

# ---------------------------------------------------------------------
#  LA TABLA DEL PROGRAMA TIENE QUE DISTINGUIR MAYUSCULAS
# ---------------------------------------------------------------------
# Este es el fallo que se encontro aqui. $script:TrMap era un @{} normal,
# y para PowerShell 'APARIENCIA' y 'Apariencia' son LA MISMA CLAVE: la
# segunda pisaba a la primera en silencio.
#
# Resultado medido: tres cabeceras de seccion que en castellano salen en
# MAYUSCULAS -- Apariencia, Entorno de recuperacion, Comparativa antes /
# despues -- en ingles salian en minusculas. Las dos versiones no se
# veian igual, y nadie lo miraba.
Probar 'la tabla del programa distingue mayusculas' 'True' `
    ([bool]($src -match "\$script:TrMap = New-Object 'System\.Collections\.Generic\.Dictionary\[string,string\]' \(\[StringComparer\]::Ordinal\)"))
# Y el respaldo que ignora mayusculas sigue ahi: al pasar a distinguirlas,
# cualquier sitio que pidiera otra caja habria dejado de traducir en
# silencio. Cambiar un fallo por otro no es arreglar.
Probar 'y conserva el respaldo que ignora mayusculas' 'True' `
    ([bool]($src -match 'TrMapCI' -and $src -match 'OrdinalIgnoreCase'))

# Cuantas claves se perderian con una tabla que no distingue: tiene que
# haber alguna, o esta comprobacion no estaria protegiendo nada.
$sinCaja = @{}
foreach ($k in $vistas.Keys) { $sinCaja[$k] = 1 }
$perdidas = $vistas.Count - $sinCaja.Count
Write-Host ('         (claves que se perderian sin distinguir mayusculas: {0})' -f $perdidas) -ForegroundColor DarkGray
Probar 'hay claves que solo se diferencian en las mayusculas' 'True' ($perdidas -ge 1)

Probar 'ninguna traduccion vacia'                      '0' $vacias.Count

# ---------------------------------------------------------------------
#  2) Ninguna traduccion sigue siendo castellano
# ---------------------------------------------------------------------
# Una entrada cuyo lado ingles esta en castellano es peor que no tenerla:
# cuenta como cobertura y no traduce nada.
$es = '\w+ando\b|\w+iendo\b|\w+cion\b|\w+ciones\b|\w+mente\b|' +
      '\bel\b|\bla\b|\blos\b|\blas\b|\bdel\b|\buna\b|\bunos\b|\bunas\b|\bque\b|\bpara\b|' +
      '\bcon\b|\bpor\b|\bsu\b|\bsus\b|\btras\b|\bdesde\b|\bcomo\b|\besta\b|\beste\b|' +
      '\bequipo\b|\bpantalla\b|\bcarpeta\b|\bfichero\b|\bajustes?\b|\barranque\b|\baviso\b'
$castellanas = @()
foreach ($k in $vistas.Keys) {
    $v = $vistas[$k]
    # Las iguales son legitimas: Nintendo, PlayStation, ISO, Drivers...
    if ($v -eq $k) { continue }
    if (@([regex]::Matches($v, ('(?i)' + $es))).Count -ge 2) { $castellanas += $v }
}
foreach ($v in ($castellanas | Select-Object -First 6)) {
    Write-Host ('         sigue en castellano: ' + $v.Substring(0, [Math]::Min(70, $v.Length))) -ForegroundColor Yellow
}
Probar 'ninguna traduccion sigue siendo castellano' '0' $castellanas.Count

# --- CONTROL: el barrido de arriba tiene que morder ---
$ceboEs = 'Se aplicaron los ajustes del equipo correctamente'
Probar 'el barrido reconoce una frase castellana' 'True' `
    ([bool](@([regex]::Matches($ceboEs, ('(?i)' + $es))).Count -ge 2))
$ceboEn = 'The settings were applied to the PC successfully'
Probar 'y no acusa a una frase inglesa' 'True' `
    ([bool](@([regex]::Matches($ceboEn, ('(?i)' + $es))).Count -lt 2))

# ---------------------------------------------------------------------
#  3) Los textos que se pasan a los dialogos tienen clave
# ---------------------------------------------------------------------
# Show-WpiPremiumDialog y compania traducen por dentro con Tr, asi que
# quien llama pasa el castellano tal cual -- y eso esta bien. Pero solo
# funciona si esa frase esta en el diccionario.
$sc = [regex]::Replace($src, '(?m)(?<!`)#.*$', '')
$esArg = '\bel\b|\bla\b|\blos\b|\blas\b|\bdel\b|\buna\b|\bque\b|\bpara\b|\bcon\b|\bpor\b|\bsu\b|' +
         '\w+ando\b|\w+iendo\b|\w+ado\b|\w+ada\b|\w+cion\b|\bcrear\b|\babrir\b|\bcerrar\b|\bquitar\b|' +
         '\bmarcar\b|\bguardar\b|\bcancelar\b|\baceptar\b|\bvolver\b|\bsalir\b|\bcarpeta\b|\bequipo\b|' +
         '\bpaquete\b|\brescate\b|\bdonde\b|\besta\b|\bahora\b|\btodo\b|\btodos\b|\bsin\b|\bmas\b'
# El splash y el aviso de usuario normal eligen idioma EN ORIGEN, con un
# if/else, no por diccionario. No son un fallo: son otra forma de
# resolverlo, y se dejan fuera por su nombre.
$exentas = @(
    'Cargando el catalogo y el motor winget...',
    'Estas usando Winzard como usuario normal',
    'Preparando Winzard...'
)
$sinClave = @()
foreach ($patron in @("-(Title|YesText|NoText|AltText|Head|Subtitle)\s+'((?:[^']|''){4,})'",
                      "(Title|YesText|NoText|AltText|Head|Subtitle)\s*=\s*'((?:[^']|''){4,})'")) {
    foreach ($m in [regex]::Matches($sc, $patron)) {
        $t = $m.Groups[2].Value.Replace("''", "'")
        if ($t -notmatch ('(?i)(' + $esArg + ')')) { continue }
        if ($vistas.ContainsKey($t)) { continue }
        if ($exentas -contains $t) { continue }
        $sinClave += ('{0}: {1}' -f $m.Groups[1].Value, $t.Substring(0, [Math]::Min(66, $t.Length)))
    }
}
$sinClave = @($sinClave | Sort-Object -Unique)
foreach ($t in $sinClave) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'todo texto de dialogo pasado por argumento tiene clave' '0' $sinClave.Count

# Y las exenciones no valen a ciegas: tienen que seguir eligiendo idioma
# en origen. Si alguien quita ese if/else, dejan de estar justificadas.
Probar 'el splash sigue eligiendo idioma en origen' 'True' `
    ([bool]($src -match "\`$sync\.Title = 'Preparing Winzard\.\.\.'"))
Probar 'y el aviso de usuario normal tambien' 'True' `
    ([bool]($src -match "\`$dlgTitle = 'You are running Winzard as a standard user'"))

# ---------------------------------------------------------------------
#  4) El boton por defecto de los dialogos tiene traduccion
# ---------------------------------------------------------------------
# Es un caso facil de olvidar: el literal no esta en ninguna llamada,
# esta en la FIRMA de la funcion.
$dlg = Get-FuncionReal -Nombre 'Show-WpiPremiumDialog'
$mDef = [regex]::Match($dlg, "\`$YesText\s*=\s*'((?:[^']|'')*)'")
Probar 'el dialogo tiene un texto de boton por defecto' 'True' $mDef.Success
if ($mDef.Success) {
    $porDefecto = $mDef.Groups[1].Value.Replace("''", "'")
    Probar ('y ese texto por defecto tiene clave: ' + $porDefecto) 'True' `
        ($vistas.ContainsKey($porDefecto))
}
Probar 'y el boton se pinta pasando por el traductor' 'True' `
    ([bool]($dlg -match '\$bYes\.Content = \(Tr \$YesText\)'))


# ---------------------------------------------------------------------
#  5) La cadena de las ayudas emergentes se resuelve entera
# ---------------------------------------------------------------------
# Las ayudas se buscan por el ROTULO del control, y las dos tablas -- la
# espanola y la inglesa -- no tienen las mismas claves: cada una usa el
# rotulo en su idioma. Eso funciona, pero solo por dos motivos, y los dos
# hay que sujetarlos:
#
#   a) Apply-WpiToolTips pide la ayuda con el texto ACTUAL del control,
#      y se llama DESPUES de Translate-Tree. Si se llamara antes, en
#      ingles pediria la clave espanola.
#   b) Get-WpiToolTipText cae a la tabla espanola y TRADUCE el resultado.
#      Sin ese Tr, la ayuda saldria en castellano.
$aplicar = Get-FuncionReal -Nombre 'Apply-WpiToolTips'
Probar 'la ayuda se busca por el texto actual del control' 'True' `
    ([bool]($aplicar -match '\$textKey = \[string\]\$node\.Content'))
$buscar = Get-FuncionReal -Nombre 'Get-WpiToolTipText'
Probar 'y si no esta en su idioma, cae al espanol Y LO TRADUCE' 'True' `
    ([bool]($buscar -match 'return \(Tr \(\[string\]\$es\[\$Key\]\)\)'))
# Y el orden: traducir el arbol antes de poner las ayudas.
Probar 'se traduce el arbol antes de poner las ayudas' 'True' `
    ([bool]($src -match 'Translate-Tree \$window; Apply-WpiToolTips \$window'))


# ---------------------------------------------------------------------
#  6) Las entradas con comilla DOBLE no pueden llevar $ sin escapar
# ---------------------------------------------------------------------
# En PowerShell, dentro de comillas dobles un $ INTERPOLA. Una clave como
# "falta $schema" no guardaria ese texto: guardaria "falta " y el valor
# de una variable que no existe. La frase no coincidiria con nada y la
# traduccion no aparecería nunca, sin dar ningun error.
$conDolar = @()
foreach ($e in ($entradas | Where-Object { $_.Doble })) {
    foreach ($g in @([string]$e.K, [string]$e.V)) {
        if ($g -match '(?<!`)\$[A-Za-z_{]') { $conDolar += $g.Substring(0, [Math]::Min(64, $g.Length)) }
    }
}
foreach ($t in ($conDolar | Select-Object -Unique)) { Write-Host ('         $ sin escapar: ' + $t) -ForegroundColor Yellow }
Probar 'ninguna entrada de comilla doble interpola variables' '0' @($conDolar | Select-Object -Unique).Count

# ---------------------------------------------------------------------
#  6) Toda llamada suelta  Tr 'texto'  tiene su clave
# ---------------------------------------------------------------------
# La comprobacion 3) mira los textos que van como ARGUMENTO a un dialogo.
# Pero hay otra forma, mas comun todavia, de pedir una traduccion:
# escribir  (Tr 'Idioma')  en medio del codigo. Si esa frase no esta en el
# diccionario, Tr devuelve el original SIN QUEJARSE y el rotulo se queda en
# castellano dentro de una ventana inglesa.
#
# POR QUE HACIA FALTA
# Asi se colo exactamente:  (Tr 'Idioma')  en la ficha resumen de creacion
# de ISO. No habia clave 'Idioma' -- habia 'Idioma / cuenta', 'Idioma /
# locale' y cuatro mas, pero no esa --, y la fila salia "Idioma" en la
# version inglesa. La comprobacion 3) no podia verlo: no es un argumento
# de dialogo. Ninguna de las 51 baterias miraba esto.
$sinClaveTr = @()
foreach ($m in [regex]::Matches($sc, "\bTr\s+'((?:[^']|'')*)'")) {
    $t = $m.Groups[1].Value.Replace("''", "'")
    if ($t.Trim().Length -lt 4) { continue }
    if ($t -notmatch '[A-Za-z]') { continue }
    if ($vistas.ContainsKey($t)) { continue }
    $sinClaveTr += $t.Substring(0, [Math]::Min(70, $t.Length))
}
$sinClaveTr = @($sinClaveTr | Sort-Object -Unique)
foreach ($t in $sinClaveTr) { Write-Host ('         sin clave: ' + $t) -ForegroundColor Yellow }
Probar "todo (Tr 'texto') del codigo tiene clave en el diccionario" '0' $sinClaveTr.Count

# --- CONTROL: el barrido tiene que morder ---
# Sin esto, un fallo en el patron daria 0 y pareceria que todo esta bien.
$cebo = "  `$x = (Tr 'Clave que no existe en ninguna parte del diccionario')"
$mordido = 0
foreach ($m in [regex]::Matches($cebo, "\bTr\s+'((?:[^']|'')*)'")) {
    if (-not $vistas.ContainsKey($m.Groups[1].Value)) { $mordido++ }
}
Probar 'y el barrido caza una llamada sin clave puesta a proposito' '1' $mordido

exit (Resumen 'Diccionario sano')
