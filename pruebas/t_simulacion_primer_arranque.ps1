# =====================================================================
# La simulacion no toca el sistema en el camino de primer arranque
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
#
# El modo simulacion (-WhatIf, o el antiguo -DryRun) promete no cambiar
# nada. En la fase final de -FirstBoot eso NO se cumplia, y por dos
# motivos que el motor de PowerShell no puede arreglar solo:
#
#   1. Checkpoint-Computer NO declara ShouldProcess. Comprobado:
#        (Get-Command Checkpoint-Computer).Parameters no tiene 'WhatIf'
#      Es decir, -WhatIf no lo frena y creaba un punto de restauracion
#      DE VERDAD.
#
#   2. El informe del primer arranque escribe con
#      [IO.File]::WriteAllText, una API de .NET. -WhatIf solo actua sobre
#      cmdlets, asi que dejaba tres ficheros HTML en disco (los dos
#      Escritorios y <WPI>\Informes) y creaba la carpeta Informes.
#
# La leccion general: cuando lo de dentro no respeta -WhatIf solo, la
# guarda tiene que estar FUERA. Por eso lo que se fija aqui es la guarda,
# no el comportamiento de los cmdlets.
#
# No se ejecuta ninguna fase: se inspecciona el arbol sintactico del
# fichero real.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Simulacion: la fase final del primer arranque no toca nada ===' -ForegroundColor Cyan

$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($script:FicheroWpi, [ref]$null, [ref]$errs)
if ($errs -and $errs.Count -gt 0) { throw "El fichero tiene $($errs.Count) error(es) de sintaxis" }

# ---------------------------------------------------------------------
# ALCANCE: SOLO los caminos SIN VENTANA
# ---------------------------------------------------------------------
# La simulacion solo puede darse sin ventana. Comprobado en el codigo:
#   - '-WhatIf' a secas termina el programa ANTES de cargar WPF.
#   - '-WhatIf -SelfTestGui' construye la ventana y sale ANTES de
#     mostrarla (lo fija pruebas\t_barrera_worker.ps1).
# Por tanto NO hay ningun camino con la ventana viva y simulacion activa, y
# exigir guarda de simulacion a las llamadas de la interfaz seria ruido:
# esas estan protegidas por la puerta de consentimiento y por el motor.
#
# Esto NO es un detalle: la primera version de esta prueba subia por el
# arbol hasta la raiz del script, encontraba el 'exit 0' global del modo
# plan y declaraba PROTEGIDO todo, incluida una llamada de la interfaz que
# no lo estaba. Un falso OK, que es justo lo que este proyecto persigue.
# Ahora la busqueda se limita a dos regiones y el ascenso PARA en el borde
# de la region: nada de fuera puede dar por buena una llamada de dentro.
$regiones = @()

# Region 1: el bloque desatendido de primer nivel.
# La condicion se ancla con ^...$: hay varias condiciones parecidas antes
# (las de '-not (...)' que deciden si se sale sin hacer nada), y quedarse con
# la primera que aparece elegia un bloque pequeno equivocado. Ademas se toma
# el de MAYOR extension, que es el bloque desatendido de verdad.
$desatendido = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.IfStatementAst] -and
    $n.Clauses.Count -ge 1 -and
    $n.Clauses[0].Item1.Extent.Text -match '^\$Preset\s+-or\s+\$Tweaks\s+-or\s+\$Debloat\s+-or\s+\$Update\s+-or\s+\$ProfilePath$'
}, $true) | Sort-Object { $_.Extent.EndOffset - $_.Extent.StartOffset } | Select-Object -Last 1
if ($desatendido) { $regiones += $desatendido }

# Region 2: la funcion que aplica un perfil maestro por consola.
$perfil = $ast.FindAll({
    param($n)
    $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
    $n.Name -eq 'Apply-MasterProfileCli'
}, $true) | Select-Object -First 1
if ($perfil) { $regiones += $perfil }

Probar 'se localiza el bloque desatendido' 'True' ([bool]$desatendido)
Probar 'se localiza Apply-MasterProfileCli' 'True' ([bool]$perfil)

# Invocaciones REALES (nodos) del comando dentro de las regiones sin ventana.
# Al ser nodos, una linea comentada o un here-string de datos no cuentan --
# y eso importa: el catalogo de tweaks lleva 'Checkpoint-Computer' dentro de
# un here-string, que es texto para ejecutar despues, no una llamada aqui.
function Get-Invocaciones([string]$Comando) {
    $res = New-Object System.Collections.ArrayList
    foreach ($r in $regiones) {
        foreach ($c in @($r.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.CommandAst] -and
            $n.GetCommandName() -eq $Comando
        }, $true))) { [void]$res.Add(@{ Nodo = $c; Region = $r }) }
    }
    return $res
}

$reGuarda = '\$DryRun|\$WhatIfPreference'

# Este proyecto protege la simulacion de TRES formas distintas, y las tres
# son validas. La prueba tiene que reconocer las tres o daria un falso
# fallo (ya lo dio en su primera version, y por eso esta escrito asi):
#
#   1. La condicion del 'if' que envuelve la llamada la menciona.
#   2. La llamada esta en una rama 'elseif' y otra rama del MISMO 'if'
#      atiende la simulacion (el patron 'if ($DryRun) {plan} elseif {...}').
#   3. Antes de la llamada, en el mismo ambito, hay una salida temprana
#      'if ($DryRun) { ...; return }'.
function Test-ProtegidoPorSimulacion([string]$Comando) {
    $llamadas = Get-Invocaciones $Comando
    if (@($llamadas).Count -eq 0) { return 'SIN-LLAMADAS' }

    foreach ($item in $llamadas) {
        $c = $item.Nodo
        $limite = $item.Region.Extent.StartOffset   # no se sube por encima de la region
        $ini = $c.Extent.StartOffset
        $protegida = $false

        $nodo = $c.Parent
        while ($null -ne $nodo -and -not $protegida -and $nodo.Extent.StartOffset -ge $limite) {

            if ($nodo -is [System.Management.Automation.Language.IfStatementAst]) {
                foreach ($cl in $nodo.Clauses) {
                    $cuerpo = $cl.Item2
                    # Solo cuenta la clausula dentro de la que estamos.
                    if ($ini -ge $cuerpo.Extent.StartOffset -and $ini -le $cuerpo.Extent.EndOffset) {
                        # Regla 1: la propia condicion.
                        if ($cl.Item1.Extent.Text -match $reGuarda) { $protegida = $true }
                        # Regla 2: otra rama del mismo 'if' cubre la simulacion.
                        if (-not $protegida) {
                            foreach ($otra in $nodo.Clauses) {
                                if ($otra.Item1.Extent.Text -match $reGuarda) { $protegida = $true; break }
                            }
                        }
                    }
                }
            }

            # Regla 3: salida temprana en el mismo bloque, ANTES de la llamada.
            # OJO: hay DOS tipos de nodo con lista de sentencias. El cuerpo de una
            # funcion es un NamedBlockAst, no un StatementBlockAst. Mirar solo el
            # segundo hacia que esta regla no viera nunca las salidas tempranas de
            # las funciones -- y dio un falso fallo sobre codigo correcto.
            if (-not $protegida -and (
                    $nodo -is [System.Management.Automation.Language.StatementBlockAst] -or
                    $nodo -is [System.Management.Automation.Language.NamedBlockAst])) {
                foreach ($st in $nodo.Statements) {
                    if ($st.Extent.EndOffset -gt $ini) { break }   # ya pasamos la llamada
                    if ($st -isnot [System.Management.Automation.Language.IfStatementAst]) { continue }
                    foreach ($cl in $st.Clauses) {
                        if ($cl.Item1.Extent.Text -notmatch $reGuarda) { continue }
                        $sale = @($cl.Item2.FindAll({
                            param($m)
                            $m -is [System.Management.Automation.Language.ReturnStatementAst] -or
                            $m -is [System.Management.Automation.Language.ExitStatementAst]
                        }, $true)).Count -gt 0
                        if ($sale) { $protegida = $true; break }
                    }
                    if ($protegida) { break }
                }
            }

            $nodo = $nodo.Parent
        }

        if (-not $protegida) {
            return ('SIN-GUARDA(linea {0})' -f $c.Extent.StartLineNumber)
        }
    }
    return 'PROTEGIDO'
}

# --- Lo que no puede frenar el motor: la guarda tiene que ser explicita ---
Probar 'Checkpoint-Computer va tras guarda de simulacion' 'PROTEGIDO' (Test-ProtegidoPorSimulacion 'Checkpoint-Computer')
Probar 'el informe del primer arranque va tras guarda'    'PROTEGIDO' (Test-ProtegidoPorSimulacion 'New-WpiFirstBootReport')
Probar 'los autoarranques se tocan tras guarda'           'PROTEGIDO' (Test-ProtegidoPorSimulacion 'Disable-WpiThirdPartyAutoruns')
Probar 'el reinicio final va tras guarda'                 'PROTEGIDO' (Test-ProtegidoPorSimulacion 'Restart-Computer')

# --- Y la premisa en la que se apoya todo esto, medida en vivo ---
# Si un dia Checkpoint-Computer pasara a admitir -WhatIf, este caso
# fallaria y avisaria de que el comentario del codigo ya no es cierto.
$tieneWhatIf = $false
try { $tieneWhatIf = (Get-Command Checkpoint-Computer -ErrorAction Stop).Parameters.ContainsKey('WhatIf') } catch { $tieneWhatIf = 'no-disponible' }
Probar 'Checkpoint-Computer sigue SIN admitir -WhatIf' 'False' ([string]$tieneWhatIf)

# Restart-Computer si lo admite: se comprueba para que quede claro que la
# diferencia entre los dos esta medida, no supuesta.
$rcWhatIf = $false
try { $rcWhatIf = (Get-Command Restart-Computer -ErrorAction Stop).Parameters.ContainsKey('WhatIf') } catch { $rcWhatIf = 'no-disponible' }
Probar 'Restart-Computer si admite -WhatIf' 'True' ([string]$rcWhatIf)

exit (Resumen 'Simulacion en primer arranque')
