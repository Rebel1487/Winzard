# =====================================================================
# -Tweaks / -Debloat: el trozo de palabra tiene que identificar algo
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# -Tweaks y -Debloat aceptan un trozo del nombre para no obligar a
# escribirlo entero. No habia ningun limite, y medido sobre el catalogo
# REAL del proyecto:
#
#     -Tweaks "a"  -> 86 de 86 tweaks    (lo MISMO que -Tweaks all)
#     -Tweaks "e"  -> 84 de 86
#     -Tweaks "de" -> 74 de 86
#     -Debloat "e" -> 30 de 37 apps      (y quitar apps no se deshace)
#
# Es la misma sorpresa que se cerro en -Update en la v1.3.1, donde el
# propio codigo deja escrito que "una errata como -Update recomendadoo
# actualizaba TODOS los programas del equipo".
#
# Ahora hay dos barreras, y esta prueba fija las dos POR SEPARADO:
#   1. minimo 3 letras para buscar por trozo
#   2. un trozo no puede coger mas de la CUARTA PARTE del catalogo
# El nombre EXACTO no tiene barreras.
#
# Probarlas por separado importa: "a" cae por corta, no por barrer. Si solo se
# probara "a", la segunda barrera podria estar rota sin que nadie lo notara.
#
# EL CATALOGO ES EL DE VERDAD, no uno inventado: se leen los nombres
# reales del fichero por arbol sintactico. Asi que si manana alguien
# anade un tweak que se llame "de", la prueba lo notara. Pero NO se
# ejecuta el catalogo: los bloques de codigo de cada tweak (los que
# tocan el registro) no se evaluan ni se miran.
#
# Tambien se comprueba, con casos de trozos REALISTAS, que las barreras
# no estorban: son la mitad de la prueba. Un arreglo que corta lo malo
# pero tambien lo bueno no es un arreglo.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Seleccion por linea de comandos: -Tweaks y -Debloat ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# ---------------------------------------------------------------------
#  Lectura del catalogo REAL, sin ejecutar nada
# ---------------------------------------------------------------------
function Get-CatalogoReal {
    param([string]$Variable, [string[]]$Campos)
    $asig = @($ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $n.Left.Extent.Text -eq $Variable
    }, $true)) | Select-Object -First 1
    if (-not $asig) { throw "No se encontro $Variable" }

    $filas = New-Object System.Collections.ArrayList
    foreach ($h in @($asig.Right.FindAll({
        param($n) $n -is [System.Management.Automation.Language.HashtableAst]
    }, $true))) {
        # SOLO las entradas del catalogo en si. Cada tweak lleva dentro un bloque
        # de codigo (Code = { ... }) que puede contener sus propias tablas hash;
        # esas no son entradas del catalogo y colarlas falsearia los recuentos.
        # Se descartan comprobando si hay un bloque de codigo por el camino.
        $dentroDeBloque = $false
        $p = $h.Parent
        while ($null -ne $p -and $p -ne $asig) {
            if ($p -is [System.Management.Automation.Language.ScriptBlockExpressionAst]) { $dentroDeBloque = $true; break }
            $p = $p.Parent
        }
        if ($dentroDeBloque) { continue }

        $fila = @{}
        $tieneAlgo = $false
        foreach ($kv in $h.KeyValuePairs) {
            $clave = ([string]$kv.Item1.Extent.Text).Trim("'", '"')
            if ($Campos -notcontains $clave) { continue }
            if ($kv.Item2 -isnot [System.Management.Automation.Language.PipelineAst]) { continue }
            $expr = $kv.Item2.PipelineElements[0]
            if ($expr -isnot [System.Management.Automation.Language.CommandExpressionAst]) { continue }
            if ($expr.Expression -isnot [System.Management.Automation.Language.StringConstantExpressionAst]) { continue }
            $fila[$clave] = [string]$expr.Expression.Value
            $tieneAlgo = $true
        }
        if (-not $tieneAlgo) { continue }
        foreach ($c in $Campos) { if (-not $fila.ContainsKey($c)) { $fila[$c] = '' } }
        [void]$filas.Add([pscustomobject]$fila)
    }
    return , @($filas)
}

$tweaks  = Get-CatalogoReal -Variable '$TweaksCatalog'  -Campos @('Name')
$debloat = Get-CatalogoReal -Variable '$DebloatCatalog' -Campos @('Name', 'Pkg')

# Si la lectura del catalogo se rompiera, todo lo de abajo daria "0 coincidencias"
# y la prueba pasaria en verde sin haber mirado nada. Se ancla el tamano.
Probar 'se lee el catalogo real de tweaks'  'True' ([string]($tweaks.Count  -ge 80))
Probar 'se lee el catalogo real de debloat' 'True' ([string]($debloat.Count -ge 30))

# ---------------------------------------------------------------------
#  La funcion real, extraida del fichero
# ---------------------------------------------------------------------
. ([scriptblock]::Create((Get-CodigoFunciones 'L2', 'Resolve-WpiCliTokens')))
$script:Lang = 'es'

function Sel { param([string[]]$Tokens, $Cat, [string[]]$Campos = @('Name'))
    return (Resolve-WpiCliTokens -Tokens $Tokens -Items $Cat -Campos $Campos)
}

# ---------------------------------------------------------------------
#  1) Lo que ANTES barria el catalogo entero, ahora se rechaza
# ---------------------------------------------------------------------
# Antes del arreglo estos cuatro devolvian casi todo el catalogo. Se comprueba
# tanto que se RECHAZAN como que NO seleccionan nada: rechazar y aplicar seria
# lo peor de los dos mundos.
foreach ($malo in 'a', 'e', 's', 'o', 'de') {
    $r = Sel -Tokens @($malo) -Cat $tweaks
    Probar ('-Tweaks "{0}": se rechaza' -f $malo)       'False' ([string]$r.Ok)
    Probar ('-Tweaks "{0}": 0 seleccionados' -f $malo)  '0'     (@($r.Seleccion).Count)
}

# Y el mismo caso en debloat, que es el irreversible
$r = Sel -Tokens @('e') -Cat $debloat -Campos @('Name', 'Pkg')
Probar '-Debloat "e": se rechaza'          'False' ([string]$r.Ok)
Probar '-Debloat "e": 0 apps seleccionadas' '0'    (@($r.Seleccion).Count)

# El rechazo tiene que EXPLICARSE, no solo ocurrir. Un "no" sin motivo deja al
# usuario sin saber que escribir.
$r = Sel -Tokens @('a') -Cat $tweaks
Probar 'el rechazo trae un motivo escrito' 'True' ([string](@($r.Rechazos).Count -ge 1))
$r = Sel -Tokens @('de') -Cat $tweaks
Probar 'el motivo del corto habla de letras' 'True' ([string]([string]$r.Rechazos[0] -match 'corto|letras'))

# ---------------------------------------------------------------------
#  1b) La SEGUNDA barrera: un trozo largo que barre demasiado
# ---------------------------------------------------------------------
# Las dos barreras son distintas y hay que probarlas por separado. "a" cae por
# corto, no por barrer: si solo se probara "a", la segunda barrera podria estar
# rota sin que nadie lo notara.
#
# "act" es el peor caso REAL del catalogo: se recorrieron los 988 trozos de tres
# letras que existen en los nombres y ese es el que mas coge, 43 de 86. Con el
# tope antiguo de "la mitad" habria pasado justo, aplicando 43 ajustes.
$r = Sel -Tokens @('act') -Cat $tweaks
Probar '-Tweaks "act": se rechaza por barrer'   'False' ([string]$r.Ok)
Probar '-Tweaks "act": 0 seleccionados'         '0'     (@($r.Seleccion).Count)
Probar 'el motivo dice cuantas casaban'         'True'  ([string]([string]$r.Rechazos[0] -match '\d+ de \d+'))
Probar 'el motivo dice cual es el tope'         'True'  ([string]([string]$r.Rechazos[0] -match 'maximo'))
# Y el motivo NO puede ser el de longitud: son tres letras, pasa la barrera 1.
Probar 'no se rechaza por corto, sino por barrer' 'False' ([string]([string]$r.Rechazos[0] -match 'corto'))

# "des" (37 de 86) tambien pasa de la cuarta parte y tiene que caer.
$r = Sel -Tokens @('des') -Cat $tweaks
Probar '-Tweaks "des": se rechaza' 'False' ([string]$r.Ok)

# ---------------------------------------------------------------------
#  2) Lo que una persona escribe de verdad sigue funcionando
# ---------------------------------------------------------------------
# Esta es la otra mitad del arreglo. Los numeros son los del catalogo de hoy,
# medidos: si alguien cambia un nombre del catalogo, esta prueba avisa y hay
# que mirarlo, que es justo lo que se quiere.
$realistas = @(
    @{ Tok = 'telemetria'; N = 2 }
    @{ Tok = 'cortana';    N = 1 }
    @{ Tok = 'energia';    N = 1 }
    @{ Tok = 'bing';       N = 1 }
    @{ Tok = 'copilot';    N = 1 }
    @{ Tok = 'limpieza';   N = 2 }
    @{ Tok = 'sistema';    N = 5 }
    @{ Tok = 'windows';    N = 5 }
)
foreach ($c in $realistas) {
    $r = Sel -Tokens @($c.Tok) -Cat $tweaks
    Probar ('-Tweaks "{0}": se acepta' -f $c.Tok)  'True'  ([string]$r.Ok)
    Probar ('-Tweaks "{0}": cuantos coge' -f $c.Tok) ([string]$c.N) (@($r.Seleccion).Count)
}

# ---------------------------------------------------------------------
#  3) El nombre EXACTO no tiene barreras, ni de longitud ni de cantidad
# ---------------------------------------------------------------------
# Es lo que usa preset_tweaks.txt, que lleva nombres completos. Si el nombre
# exacto pasara por las barreras, un fichero de presets dejaria de funcionar.
$nombreReal = [string]$tweaks[0].Name
$r = Sel -Tokens @($nombreReal) -Cat $tweaks
Probar 'nombre exacto del catalogo: se acepta' 'True' ([string]$r.Ok)
Probar 'nombre exacto: coge exactamente 1'     '1'    (@($r.Seleccion).Count)
Probar 'nombre exacto: cuenta como exacto'     '1'    ([string]$r.PorNombre)
Probar 'nombre exacto: no cuenta como trozo'   '0'    ([string]$r.PorTrozo)

# Un nombre exacto CORTISIMO (1 letra) tiene que pasar igual: la barrera de
# longitud es solo para el trozo de palabra. Catalogo inventado a proposito,
# porque el real no tiene ninguna entrada asi.
$catCorto = @(
    [pscustomobject]@{ Name = 'e' }
    [pscustomobject]@{ Name = 'Deshabilitar telemetria' }
    [pscustomobject]@{ Name = 'Modo energia maxima' }
    [pscustomobject]@{ Name = 'Limpieza de disco' }
)
$r = Sel -Tokens @('e') -Cat $catCorto
Probar 'nombre exacto de 1 letra: se acepta' 'True' ([string]$r.Ok)
Probar 'nombre exacto de 1 letra: coge 1'    '1'    (@($r.Seleccion).Count)
Probar 'nombre exacto de 1 letra: es el suyo' 'e'   ([string]$r.Seleccion[0].Name)

# ---------------------------------------------------------------------
#  3b) EL CASO QUE MAS PODRIA ROMPERSE: preset_tweaks.txt entero
# ---------------------------------------------------------------------
# Cuando se crea una ISO, el kit escribe preset_tweaks.txt con los nombres
# COMPLETOS, uno por linea, y el primer arranque del equipo nuevo los aplica con
# -Tweaks <ruta del fichero>. Si un solo nombre no casara exacto, caeria en el
# emparejamiento por trozo y ahora se toparia con las barreras: el primer
# arranque de la imagen aplicaria menos ajustes, o ninguno, en silencio.
#
# Es la regresion mas cara que se podia introducir aqui, asi que se comprueba
# con el catalogo ENTERO de golpe, que es lo que de verdad pasa en una ISO
# "todo marcado".
$todosLosNombres = @($tweaks | ForEach-Object { [string]$_.Name })
$r = Sel -Tokens $todosLosNombres -Cat $tweaks
Probar 'preset_tweaks.txt completo: se acepta'      'True'                    ([string]$r.Ok)
Probar 'preset_tweaks.txt completo: coge todos'     ([string]$tweaks.Count)   (@($r.Seleccion).Count)
Probar 'preset_tweaks.txt: TODOS por nombre exacto' ([string]$tweaks.Count)   ([string]$r.PorNombre)
Probar 'preset_tweaks.txt: NINGUNO por trozo'       '0'                       ([string]$r.PorTrozo)

# EL ORDEN TIENE QUE SER EL DEL CATALOGO, no el del fichero de presets. Importa:
# el catalogo empieza por "Crear punto de restauracion del sistema", y ese tiene
# que ejecutarse ANTES de los ajustes que podria haber que deshacer. El codigo
# viejo recorria el catalogo, asi que el orden salia solo; el nuevo guarda
# posiciones y las ordena. Se comprueba que no se ha perdido nada por el camino.
$ordenCatalogo   = ($todosLosNombres -join '|')
$ordenDevuelto   = (@($r.Seleccion | ForEach-Object { [string]$_.Name }) -join '|')
Probar 'preset_tweaks.txt: se respeta el orden del catalogo' 'True' ([string]($ordenCatalogo -eq $ordenDevuelto))
# Y al reves: aunque el fichero venga desordenado, sale en orden de catalogo.
$alReves = @($todosLosNombres); [array]::Reverse($alReves)
$rRev = Sel -Tokens $alReves -Cat $tweaks
$ordenRev = (@($rRev.Seleccion | ForEach-Object { [string]$_.Name }) -join '|')
Probar 'fichero al reves: sigue saliendo en orden de catalogo' 'True' ([string]($ordenCatalogo -eq $ordenRev))

# Y el catalogo de debloat entero, por lo mismo (-IsoDebloatAll).
$todosDebloat = @($debloat | ForEach-Object { [string]$_.Name })
$r = Sel -Tokens $todosDebloat -Cat $debloat -Campos @('Name', 'Pkg')
Probar 'debloat completo por nombre: se acepta'  'True'                    ([string]$r.Ok)
Probar 'debloat completo: coge todos'            ([string]$debloat.Count)  (@($r.Seleccion).Count)
Probar 'debloat completo: ninguno por trozo'     '0'                       ([string]$r.PorTrozo)

# ---------------------------------------------------------------------
#  4) Un tweak no se puede seleccionar dos veces
# ---------------------------------------------------------------------
# Dos trozos distintos pueden casar con la misma entrada. Aplicar el mismo
# ajuste dos veces no es grave con la mayoria, pero con las acciones puntuales
# (limpieza profunda, punto de restauracion) si lo seria.
$r = Sel -Tokens @('telemetria', 'telem') -Cat $tweaks
Probar 'dos trozos que casan igual: no duplica' '2' (@($r.Seleccion).Count)
$ids = @($r.Seleccion | ForEach-Object { $_.Name } | Sort-Object -Unique)
Probar 'y no hay nombres repetidos' '2' ([string]$ids.Count)

# ---------------------------------------------------------------------
#  5) Un trozo que no casa con nada NO es un rechazo
# ---------------------------------------------------------------------
# Tiene que seguir cayendo en el "no hay tweaks que coincidan" de siempre, no
# en el mensaje nuevo de ambiguedad: son dos problemas distintos y el usuario
# necesita saber cual tiene.
$r = Sel -Tokens @('estonoexisteenelcatalogo') -Cat $tweaks
Probar 'trozo sin coincidencias: no se rechaza' 'True' ([string]$r.Ok)
Probar 'trozo sin coincidencias: 0 seleccion'   '0'    (@($r.Seleccion).Count)

# ---------------------------------------------------------------------
#  6) Un solo trozo ambiguo tumba TODA la peticion
# ---------------------------------------------------------------------
# A proposito: si parte de la orden es ambigua, no sabemos que queria el
# usuario. Aplicar "la parte que se entiende" seria adivinar sobre su equipo.
#
# ESTE CASO ENCONTRO UN DEFECTO REAL EN EL ARREGLO. La primera version devolvia
# Ok=$false y ADEMAS el tweak que si habia entendido. Los dos sitios que llaman a
# la funcion comprueban Ok antes de mirar la seleccion, asi que no se aplicaba
# nada -- pero funcionaba porque los dos se acordaban, no por diseno. Un tercer
# sitio que mirase la seleccion sin comprobar Ok aplicaria justo lo que la
# barrera existe para impedir. Ahora la seleccion se vacia al rechazar.
$r = Sel -Tokens @('cortana', 'a') -Cat $tweaks
Probar 'un trozo bueno y uno ambiguo: se rechaza todo' 'False' ([string]$r.Ok)
Probar 'y no se aplica ni el bueno'                    '0'     (@($r.Seleccion).Count)
# Y con el orden al reves, para que no dependa de cual venga primero.
$r = Sel -Tokens @('a', 'cortana') -Cat $tweaks
Probar 'ambiguo primero: tambien se rechaza todo'      'False' ([string]$r.Ok)
Probar 'ambiguo primero: seleccion vacia'              '0'     (@($r.Seleccion).Count)

# ---------------------------------------------------------------------
#  7) El debloat empareja tambien por el identificador del paquete
# ---------------------------------------------------------------------
$conPkg = @($debloat | Where-Object { [string]$_.Pkg -ne '' }) | Select-Object -First 1
Probar 'hay entradas de debloat con identificador' 'True' ([string][bool]$conPkg)
if ($conPkg) {
    $r = Sel -Tokens @([string]$conPkg.Pkg) -Cat $debloat -Campos @('Name', 'Pkg')
    Probar 'identificador exacto del paquete: se acepta' 'True' ([string]$r.Ok)
    Probar 'identificador exacto: cuenta como exacto'    '1'    ([string]$r.PorNombre)
}

# ---------------------------------------------------------------------
#  8) CONTROL: la prueba tiene que medir algo
# ---------------------------------------------------------------------
# Se reconstruye a mano el comportamiento ANTIGUO (trozo puro, sin barreras)
# y se exige que sobre el catalogo real barriera casi todo. Si esto diera un
# numero pequeno, es que el catalogo que se ha leido no es el de verdad y
# todos los casos de arriba estarian midiendo un catalogo vacio.
$viejo = @($tweaks | Where-Object { ([string]$_.Name).ToLower().Contains('a') }).Count
Probar 'el metodo VIEJO barria el catalogo entero' ([string]$tweaks.Count) ([string]$viejo)
# Y el peor trozo de 3 letras del catalogo real, para fijar que la barrera 2
# de verdad hace falta hoy y no es una defensa inalcanzable.
$viejoAct = @($tweaks | Where-Object { ([string]$_.Name).ToLower().Contains('act') }).Count
Probar 'el metodo VIEJO cogia 43 con "act"' 'True' ([string]($viejoAct -gt [Math]::Floor($tweaks.Count / 4)))
$viejoDb = @($debloat | Where-Object { ([string]$_.Name).ToLower().Contains('e') -or ([string]$_.Pkg).ToLower().Contains('e') }).Count
Probar 'el metodo VIEJO barria el debloat tambien' 'True' ([string]($viejoDb -ge ($debloat.Count / 2)))

# Y que las barreras esten donde se dice: si alguien subiera el minimo a 10
# letras, los casos realistas de arriba fallarian; si lo bajara a 1, este falla.
$r = Sel -Tokens @('ab') -Cat $catCorto
Probar 'dos letras siguen siendo demasiado corto' 'False' ([string]$r.Ok)
$r = Sel -Tokens @('tele') -Cat $catCorto
Probar 'tres o mas letras si buscan por trozo'    'True'  ([string]$r.Ok)

exit (Resumen 'Seleccion por linea de comandos')
