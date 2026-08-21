# =====================================================================
# Rutas con corchetes: -LiteralPath donde la ruta la escribe el usuario
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# PowerShell trata [ ] ? * como COMODINES en el parametro -Path. Asi que
# un fichero que existe de verdad en C:\apps[old]\preset.txt hace que
# Test-Path devuelva FALSO y que Get-Content lance ItemNotFoundException.
# Medido antes de arreglar nada:
#
#   Test-Path        -> False
#   Test-Path -Lit   -> True
#   Get-Content      -> ERROR (ItemNotFoundException)
#   Get-Content -Lit -> 2 lineas
#
# El dano no era perder datos: era un DIAGNOSTICO ENGANOSO. El programa
# decia "no existe el archivo de preset (se omiten apps)" senalando un
# fichero que si estaba, y no hay forma de que el usuario lo entienda.
#
# Los corchetes NO son raros en nombres de carpeta: [2024], [copia],
# [old] o [backup] son habituales.
#
# La prueba tiene dos mitades, a proposito:
#
#   A) COMPORTAMIENTO. Se extrae la funcion REAL del fichero y se la
#      llama con una ruta con corchetes creada de verdad en la carpeta
#      temporal. No se mira el texto del codigo: se mira que lea el
#      fichero. Y ademas se construye una variante SABOTEADA de esa
#      misma funcion (quitandole el -LiteralPath) y se exige que FALLE:
#      si la variante saboteada pasara, la prueba no estaria midiendo
#      nada. Ese control corre en cada ejecucion, no solo el dia que se
#      escribio.
#
#   B) GUARDIAN. Para las funciones que reciben rutas escritas por el
#      usuario, se exige por ARBOL SINTACTICO que sus comprobaciones de
#      existencia lleven -LiteralPath. Por arbol y no por texto: una
#      linea comentada casa igual con una expresion regular, y eso ya
#      dio un falso OK en este proyecto.
#
# No se ejecuta winget, ni se toca el registro, ni se monta ninguna ISO.
# Solo se escribe en la carpeta temporal del usuario, y se borra al salir.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Rutas con corchetes: -LiteralPath en las rutas del usuario ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# =====================================================================
#  A) COMPORTAMIENTO con una ruta real que lleva corchetes
# =====================================================================
# Se prueba Show-MasterProfilePlanConsole y NO Apply-MasterProfileCli:
# la segunda APLICA cambios en el equipo (punto de restauracion, tweaks,
# debloat) y ninguna prueba de esta carpeta puede ejecutar eso. La
# comprobacion de la ruta es identica en las dos, y la mitad B) exige
# -LiteralPath en ambas.

$tmpRaiz = Join-Path ([IO.Path]::GetTempPath()) ('wz_lit_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$dirCorchetes = Join-Path $tmpRaiz 'perfiles[2024]'
$perfil = Join-Path $dirCorchetes 'maestro.json'

try {
    New-Item -ItemType Directory -Path $dirCorchetes -Force | Out-Null
    # Comillas simples: en dobles, $schema lo sustituiria PowerShell.
    $json = '{ "$schema": "wpi-master-profile-1.0", "apps": [], "tweaks": [] }'
    [IO.File]::WriteAllText($perfil, $json, (New-Object Text.UTF8Encoding $false))

    # El fichero existe de verdad. Si esto falla, el resto no significa nada.
    Probar 'el fichero de prueba existe (literal)' 'True' ([string](Test-Path -LiteralPath $perfil))
    # Y la trampa esta ahi: sin -LiteralPath, PowerShell no lo encuentra.
    Probar 'y sin -LiteralPath PowerShell no lo ve' 'False' ([string](Test-Path $perfil))

    # --- Andamio minimo: solo lo que la funcion necesita para correr ---
    $codigoReal = Get-FuncionReal -Nombre 'Show-MasterProfilePlanConsole'

    $andamio = {
        $script:ErroresW = New-Object System.Collections.ArrayList
        function W { param([string]$Nivel, [string]$Mensaje) if ($Nivel -eq 'err') { [void]$script:ErroresW.Add($Mensaje) } }
        function Get-MasterProfilePlanText { param($Data) return 'PLAN-LEIDO-CORRECTAMENTE' }
    }

    # --- Caso 1: la funcion REAL, tal como esta hoy en el fichero ---
    $salida = & {
        . $andamio
        . ([scriptblock]::Create($codigoReal))
        $texto = (Show-MasterProfilePlanConsole -Path $perfil 6>&1 | Out-String)
        [pscustomobject]@{ Texto = $texto; Errores = @($script:ErroresW) }
    }
    Probar 'funcion real: lee el perfil con corchetes' 'True' ([string]($salida.Texto -match 'PLAN-LEIDO-CORRECTAMENTE'))
    Probar 'funcion real: no dice "no existe"'        '0'    (@($salida.Errores).Count)

    # --- Caso 2: CONTROL. La misma funcion sin -LiteralPath debe FALLAR ---
    # Esto es lo que impide que la prueba quede en verde midiendo nada. Si
    # alguien "arreglara" la prueba y este caso pasara, es que la
    # comprobacion de arriba no depende de -LiteralPath para nada.
    $codigoSaboteado = $codigoReal -replace '-LiteralPath\s+\$Path', '$Path'
    Probar 'el sabotaje cambia el codigo de verdad' 'True' ([string]($codigoSaboteado -ne $codigoReal))

    $salidaSab = & {
        . $andamio
        . ([scriptblock]::Create($codigoSaboteado))
        $texto = (Show-MasterProfilePlanConsole -Path $perfil 6>&1 | Out-String)
        [pscustomobject]@{ Texto = $texto; Errores = @($script:ErroresW) }
    }
    Probar 'sin -LiteralPath: NO lee el perfil'       'False' ([string]($salidaSab.Texto -match 'PLAN-LEIDO-CORRECTAMENTE'))
    Probar 'sin -LiteralPath: dice que no existe'     '1'     (@($salidaSab.Errores).Count)

    # --- Caso 3: una ruta con corchetes que de verdad NO existe ---
    # El arreglo no puede tragarse todo: si el fichero no esta, hay que decirlo.
    $inexistente = Join-Path $dirCorchetes 'no_esta[1].json'
    $salidaNo = & {
        . $andamio
        . ([scriptblock]::Create($codigoReal))
        $texto = (Show-MasterProfilePlanConsole -Path $inexistente 6>&1 | Out-String)
        [pscustomobject]@{ Texto = $texto; Errores = @($script:ErroresW) }
    }
    Probar 'ruta con corchetes inexistente: se avisa'  '1'     (@($salidaNo.Errores).Count)
    Probar 'ruta con corchetes inexistente: sin plan'  'False' ([string]($salidaNo.Texto -match 'PLAN-LEIDO-CORRECTAMENTE'))
}
finally {
    if (Test-Path -LiteralPath $tmpRaiz) { Remove-Item -LiteralPath $tmpRaiz -Recurse -Force -ErrorAction SilentlyContinue }
}
Probar 'la prueba no deja restos en la carpeta temporal' 'False' ([string](Test-Path -LiteralPath $tmpRaiz))

# =====================================================================
#  B) GUARDIAN: las rutas del usuario exigen -LiteralPath
# =====================================================================
# Se listan de forma EXPLICITA las funciones cuyo parametro de ruta lo
# escribe el usuario (linea de comandos o cuadro de texto del asistente).
# Explicita y no automatica a proposito: en el fichero hay mas de 130
# llamadas a Test-Path sobre una variable, y la gran mayoria son rutas
# INTERNAS que el programa se construye solo (Join-Path $PSScriptRoot ...).
# Exigirles -LiteralPath a todas seria un cambio enorme sin beneficio, y
# algunas usan comodines a proposito. Lo que importa es esta lista.
#
# Si se anade una funcion nueva que reciba una ruta del usuario, hay que
# apuntarla aqui. No es automatico, y esta bien que no lo sea: obliga a
# pensarlo.
$funcionesConRutaDeUsuario = @(
    'Show-MasterProfilePlanConsole'   # -ProfilePath (plan)
    'Apply-MasterProfileCli'          # -ProfilePath (aplicar de verdad)
    'New-IsoBuildKit'                 # ISO origen y carpeta de salida
    'Get-IsoEditions'                 # ISO que el usuario escribe o elige
    'Build-WizSource'                 # boton "Detectar ediciones"
    'Build-WizSummary'                # boton "Comprobar ISO"
    'Test-IsoStep'                    # validacion de los pasos del asistente
    'Invoke-WpiWriteUsbRufus'         # ISO a grabar en el USB
)
$cmdletsDeRuta = @('Test-Path', 'Get-Content', 'Get-Item', 'Resolve-Path')

# Dentro de esas funciones hay tambien rutas que el PROGRAMA se construye solo y
# que no pueden llevar corchetes del usuario. Se excluyen UNA A UNA, con su
# motivo, en vez de con una regla automatica: la regla automatica decidiria sola
# y aqui interesa que cada exclusion este razonada y se pueda discutir.
#
# Si alguna de estas pasara algun dia a depender de lo que escribe el usuario,
# habria que sacarla de esta lista. Por eso lleva el nombre de la funcion: mover
# el codigo a otro sitio hace que la exclusion deje de aplicar y la prueba avise.
$rutasInternas = @(
    # funcion                variable    por que NO es del usuario
    @{ F = 'New-IsoBuildKit'; V = 'wpiPs'  }  # el propio WPI_Moderno.ps1 en ejecucion
    @{ F = 'New-IsoBuildKit'; V = 'wgSrc'  }  # subcarpeta 'winget' junto al script
    @{ F = 'Get-IsoEditions'; V = 'wim'    }  # <letra>:\sources\install.wim de la ISO ya montada
    @{ F = 'Get-IsoEditions'; V = 'esd'    }  # idem, install.esd
)

$todasFunciones = @($ast.FindAll({
    param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]
}, $true))

$sinLiteral = New-Object System.Collections.ArrayList
$revisadas = New-Object System.Collections.ArrayList
$llamadasVistas = 0
$exclusionesUsadas = 0

foreach ($nombre in $funcionesConRutaDeUsuario) {
    $f = @($todasFunciones | Where-Object { $_.Name -eq $nombre }) | Select-Object -First 1
    if (-not $f) {
        [void]$sinLiteral.Add(('NO EXISTE la funcion "{0}" (se renombro o se borro)' -f $nombre))
        continue
    }
    [void]$revisadas.Add($nombre)
    foreach ($c in @($f.FindAll({
        param($n) $n -is [System.Management.Automation.Language.CommandAst]
    }, $true))) {
        if ($cmdletsDeRuta -notcontains $c.GetCommandName()) { continue }
        $elems = @($c.CommandElements)
        if ($elems.Count -lt 2) { continue }
        # OJO, ERROR QUE YA SE COMETIO AQUI: la primera version de esta prueba
        # exigia que $elems[1] fuese la variable. Eso solo es cierto cuando NO
        # hay -LiteralPath: en cuanto se anade, $elems[1] pasa a ser el propio
        # '-LiteralPath' y la variable se corre un puesto. Resultado: la prueba
        # no encontraba NINGUNA llamada y anunciaba "0 violaciones" habiendo
        # mirado cero lineas. El falso OK perfecto. Lo delato el contador de
        # llamadas inspeccionadas, que por eso esta aqui.
        #
        # Ahora se busca la variable en cualquier posicion, que es lo correcto:
        # la ruta puede venir posicional o detras de -Path / -LiteralPath.
        $varAst = @($elems | Where-Object {
            $_ -is [System.Management.Automation.Language.VariableExpressionAst]
        }) | Select-Object -First 1
        if (-not $varAst) { continue }
        $variable = [string]$varAst.VariablePath.UserPath
        $exenta = @($rutasInternas | Where-Object { $_.F -eq $nombre -and $_.V -eq $variable }).Count -gt 0
        if ($exenta) { $exclusionesUsadas++; continue }
        $llamadasVistas++
        $params = @($elems | Where-Object {
            $_ -is [System.Management.Automation.Language.CommandParameterAst]
        } | ForEach-Object { $_.ParameterName })
        if ($params -contains 'LiteralPath') { continue }
        [void]$sinLiteral.Add(('{0} L{1}: {2} ${3}' -f $nombre, $c.Extent.StartLineNumber, $c.GetCommandName(), $variable))
    }
}

Probar 'se localizan todas las funciones de la lista' ([string]$funcionesConRutaDeUsuario.Count) ([string]$revisadas.Count)
# Si no se inspecciona ninguna llamada, la comprobacion de abajo daria 0
# violaciones sin haber mirado nada: el falso OK clasico.
Write-Host ('         (llamadas inspeccionadas: {0}; exclusiones aplicadas: {1})' -f $llamadasVistas, $exclusionesUsadas) -ForegroundColor DarkGray
Probar 'se han inspeccionado llamadas de verdad' 'True' ([string]($llamadasVistas -ge 8))
# Toda exclusion tiene que corresponder a codigo que EXISTE. Si alguien mueve o
# borra una de esas lineas, la exclusion se queda huerfana y hay que revisarla:
# una lista de excepciones que ya no excluye nada es una lista que engana.
Probar 'todas las exclusiones siguen apuntando a codigo real' ([string]$rutasInternas.Count) ([string]$exclusionesUsadas)
Probar 'rutas de usuario sin -LiteralPath' '0' $sinLiteral.Count
foreach ($s in $sinLiteral) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

# --- El bloque -Preset no vive en una funcion: se comprueba por variable ---
# Esta al nivel del script, dentro del modo desatendido, asi que no se puede
# localizar por nombre de funcion. Se localiza por la variable: $Preset es el
# parametro de la linea de comandos y no se usa para nada mas.
$preset = New-Object System.Collections.ArrayList
$presetVistas = 0
foreach ($c in @($ast.FindAll({
    param($n) $n -is [System.Management.Automation.Language.CommandAst]
}, $true))) {
    if ($cmdletsDeRuta -notcontains $c.GetCommandName()) { continue }
    $elems = @($c.CommandElements)
    # Mismo cuidado que arriba: la variable se busca en cualquier posicion,
    # porque -LiteralPath la desplaza.
    $arg = @($elems | Where-Object {
        $_ -is [System.Management.Automation.Language.VariableExpressionAst] -and
        $_.VariablePath.UserPath -eq 'Preset'
    }) | Select-Object -First 1
    if (-not $arg) { continue }
    $presetVistas++
    $params = @($elems | Where-Object {
        $_ -is [System.Management.Automation.Language.CommandParameterAst]
    } | ForEach-Object { $_.ParameterName })
    if ($params -contains 'LiteralPath') { continue }
    [void]$preset.Add(('L{0}: {1} $Preset' -f $c.Extent.StartLineNumber, $c.GetCommandName()))
}
Probar 'se inspecciona el bloque -Preset' 'True' ([string]($presetVistas -ge 2))
Probar '-Preset sin -LiteralPath' '0' $preset.Count
foreach ($s in $preset) { Write-Host ('         ' + $s) -ForegroundColor Yellow }

exit (Resumen 'Rutas literales')
