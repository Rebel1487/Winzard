# =====================================================================
#  La suite de reparacion inglesa no habla castellano
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Las suites de reparacion son 18 ficheros .bat de unas 2.700 lineas
#  cada uno, con su propio menu, sus propios avisos y su propia salida
#  por pantalla. Se ejecutan solas, sin la ventana de Winzard, y el
#  usuario pasa ahi un buen rato mirando texto.
#
#  Y HASTA HOY NINGUNA DE LAS 44 PRUEBAS MIRABA LO QUE IMPRIMEN.
#  Todo el trabajo de traduccion -- las siete rutas de salida, el
#  diccionario, los barridos -- se para en WPI_Moderno.ps1. Las suites
#  quedaban fuera, y son justo el sitio donde este proyecto ya ha tenido
#  el fallo cuatro veces.
#
#  Se comprobo a mano durante la auditoria de los bloques 4 a 7: la
#  suite inglesa esta LIMPIA. Cero textos castellanos impresos. No habia
#  nada que arreglar. Lo que faltaba era esto: la prueba que lo mantenga
#  asi cuando alguien anada una fase nueva dentro de seis meses.
#
#  TRES FRENTES, PORQUE HAY TRES FORMAS DE ROMPERLO
#    1) escribir un mensaje nuevo y no traducirlo
#    2) anadir una fase en espanol y olvidar su gemela inglesa
#    3) tocar el cerebro (suite_helper.ps1) solo en un idioma
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La suite inglesa no habla castellano ===' -ForegroundColor Cyan

$dirEs = Join-Path $script:ProyectoRaiz 'Suite_Reparacion_ES'
$dirEn = Join-Path $script:ProyectoRaiz 'Suite_Reparacion_EN'
Probar 'estan las dos suites' 'True' `
    ((Test-Path -LiteralPath $dirEs) -and (Test-Path -LiteralPath $dirEn))

# ---------------------------------------------------------------------
#  Las palabras con las que se busca
# ---------------------------------------------------------------------
# SOLO palabras que NO existen en ingles. Nada de 'version', 'error',
# 'total', 'final', 'normal', 'local', 'no' ni 'si': son de los dos
# idiomas y llenaron el primer intento de 156 falsos positivos, todos
# por la palabra 'version'. Un barrido con tanto ruido no lo mira nadie,
# y una prueba que no se mira es peor que no tenerla.
$palEs = 'archivo|fichero|carpeta|equipo|pantalla|aviso|correcto|correcta|fallo|fallos|' +
         'reiniciar|reinicio|comprobar|comprobando|comprobacion|buscando|aplicando|' +
         'instalando|limpiando|reparando|guardando|creando|terminado|completado|realizado|' +
         'pulsa|escribe|elige|espera|volver|salir|continuar|ninguno|ninguna|ejecutando|' +
         'ejecutar|opcion|opciones|siguiente|anterior|cerrar|abrir|quitar|borrar|usuario|' +
         'seleccionar|seleccion|puede|debe|hacer|hecho|desde|hasta|donde|cuando|porque|' +
         'tambien|ademas|aunque|mientras|antes|despues|nunca|siempre|mismo|otra|otro|' +
         'el|la|los|las|del|una|unos|unas|que|para|con|por|su|sus|tras|como|esta|este|ya|' +
         'disco|duro|memoria|copia|copias|sistema'

function Get-TextosCastellanos {
    <#
      Devuelve los textos QUE SE IMPRIMEN con pinta castellana.
      Se exigen DOS palabras castellanas, no una: con una sola, cualquier
      nombre propio o sigla disparaba la alarma.
    #>
    param([string]$Carpeta, [string]$Palabras)
    $hall = @()
    $ficheros = @(Get-ChildItem -LiteralPath $Carpeta -File -Recurse -ErrorAction SilentlyContinue |
                  Where-Object { $_.Extension -in @('.bat', '.cmd') -and $_.FullName -notlike '*\build\out\*' })
    foreach ($f in $ficheros) {
        $i = 0
        foreach ($ln in [IO.File]::ReadAllLines($f.FullName)) {
            $i++
            $t = $ln.Trim()
            if ($t -match '^(::|rem\b|REM\b)') { continue }     # comentarios
            # Solo las lineas que PINTAN algo. Lo demas es fontaneria.
            if ($t -notmatch '(?i)(call :(step|warn|act|ok|info|opt_line|menu_head|bigbanner|err|hdr)|^echo\b)') { continue }
            $textos = @()
            foreach ($m in [regex]::Matches($t, '"([^"]{10,})"')) { $textos += $m.Groups[1].Value }
            if ($t -match '^echo\b') { $textos += $t.Substring(4).Trim() }
            foreach ($s in $textos) {
                if ($s.Length -lt 10) { continue }
                if (@([regex]::Matches($s, ('(?i)\b(' + $Palabras + ')\b'))).Count -ge 2) {
                    $hall += ('{0}:{1}  {2}' -f $f.Name, $i, $s.Substring(0, [Math]::Min(85, $s.Length)))
                }
            }
        }
    }
    return @($hall)
}

# --- 1) La suite inglesa, limpia ---
$enSucio = @(Get-TextosCastellanos -Carpeta $dirEn -Palabras $palEs)
foreach ($t in ($enSucio | Select-Object -First 15)) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'la suite inglesa no imprime castellano' '0' $enSucio.Count

# --- 2) CONTROL: el barrido tiene que morder ---
# La suite espanola tiene que encenderse entera. Si aqui saliera un
# numero bajo, el '0' de arriba no significaria "limpio", significaria
# "no se buscar" -- que es el fallo contra el que va este proyecto.
$esSucio = @(Get-TextosCastellanos -Carpeta $dirEs -Palabras $palEs)
Probar 'el barrido muerde (la suite espanola se enciende)' 'True' `
    ([bool]($esSucio.Count -gt 500))

# ---------------------------------------------------------------------
#  3) Ninguna fase se queda sin gemela
# ---------------------------------------------------------------------
# Si alguien anade la Fase_17 en espanol y olvida la Phase_17, el usuario
# ingles pierde una fase ENTERA y nadie se entera: los 17 ficheros que
# quedan siguen funcionando.
function Get-NumerosDeFase {
    param([string]$Carpeta)
    $n = @()
    foreach ($f in @(Get-ChildItem -LiteralPath $Carpeta -Filter '*.bat' -File)) {
        $m = [regex]::Match($f.Name, '(?i)^(Fase|Phase)_(\d\d)')
        if ($m.Success) { $n += $m.Groups[2].Value }
    }
    return @($n | Sort-Object -Unique)
}
$fasesEs = @(Get-NumerosDeFase $dirEs)
$fasesEn = @(Get-NumerosDeFase $dirEn)
Probar 'hay fases que emparejar' 'True' ($fasesEs.Count -ge 15)
Probar 'toda fase espanola tiene su gemela inglesa' '0' `
    (@($fasesEs | Where-Object { $fasesEn -notcontains $_ }).Count)
Probar 'y toda fase inglesa tiene su gemela espanola' '0' `
    (@($fasesEn | Where-Object { $fasesEs -notcontains $_ }).Count)

# Y las dos tienen su lanzador de "todo en uno", que es el que mas se usa.
Probar 'el todo-en-uno espanol esta' 'True' `
    (Test-Path -LiteralPath (Join-Path $dirEs 'Suite_Reparacion_TodoEnUno.bat'))
Probar 'y el ingles tambien' 'True' `
    (Test-Path -LiteralPath (Join-Path $dirEn 'Repair_Suite_AllInOne.bat'))

# ---------------------------------------------------------------------
#  4) El cerebro: mismas lineas, y ninguna traduccion olvidada
# ---------------------------------------------------------------------
# suite_helper.ps1 es el mismo fichero en los dos idiomas, linea por
# linea: solo cambian los textos. Eso permite una comprobacion muy
# precisa -- si una linea es IDENTICA en los dos Y lleva un texto
# castellano visible, es una traduccion que se olvido.
$hEs = Join-Path $dirEs 'src\suite_helper.ps1'
$hEn = Join-Path $dirEn 'src\suite_helper.ps1'
$a = [IO.File]::ReadAllLines($hEs)
$b = [IO.File]::ReadAllLines($hEn)
Probar 'los dos cerebros tienen el mismo numero de lineas' ([string]$a.Count) ([string]$b.Count)

$olvidadas = @()
$identicas = 0
$n = [Math]::Min($a.Count, $b.Count)
for ($i = 0; $i -lt $n; $i++) {
    if ($a[$i] -ne $b[$i]) { continue }
    $identicas++
    $t = $a[$i].Trim()
    if ($t -match '^#') { continue }
    foreach ($m in [regex]::Matches($t, "'((?:[^']|''){12,})'")) {
        $s = $m.Groups[1].Value
        if (@([regex]::Matches($s, ('(?i)\b(' + $palEs + ')\b'))).Count -ge 2) {
            $olvidadas += ('linea {0}: {1}' -f ($i + 1), $s.Substring(0, [Math]::Min(80, $s.Length)))
            break
        }
    }
}
# Que de verdad haya lineas traducidas: si los dos ficheros fueran
# identicos del todo, "0 olvidadas" seria cierto y absurdo.
Probar 'los dos cerebros SI se diferencian en algo' 'True' `
    ([bool](($n - $identicas) -gt 50))
foreach ($t in $olvidadas) { Write-Host ('         ' + $t) -ForegroundColor Yellow }
Probar 'ninguna linea identica lleva texto castellano visible' '0' $olvidadas.Count

exit (Resumen 'Suite inglesa sin castellano')
