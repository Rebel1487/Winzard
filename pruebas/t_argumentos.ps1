# =====================================================================
#  Reconstruir los argumentos al relanzar el programa
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Al elevar permisos o al reiniciar por un cambio de tema o idioma, el
#  programa se relanza y tiene que volver a pasarse sus propios
#  parametros. Si el entrecomillado falla, se pierde una ruta o el
#  proceso nuevo ni arranca.
#
#  Habia un caso que MATABA al proceso nuevo: un valor vacio en un
#  parametro con lista cerrada de valores (Winzard tiene uno: -Update).
#  Y como el programa viejo se cerraba sin comprobar si el nuevo vivia,
#  el resultado era que WINZARD DESAPARECIA.
#
#  Esta prueba lanza procesos hijo DE VERDAD -- son inofensivos: solo
#  imprimen lo que han recibido.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Argumentos: ida y vuelta a un proceso hijo real ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'ConvertTo-WpiNativeArgument', 'Join-WpiNativeArguments', 'Get-WpiRootPowerShellArguments')))

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('wz_args_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

# Hijo con un parametro libre y otro de lista cerrada, como el real.
$hijo = Join-Path $tmp 'hijo.ps1'
@'
param(
    [string]$Preset,
    [ValidateSet('all','recommended','recomendado','todo')]
    [string]$Update
)
"RECIBIDO=[$Preset]"
'@ | Set-Content -LiteralPath $hijo -Encoding UTF8

function EjecutarHijo {
    param([string]$Linea)
    $sal = Join-Path $tmp 'salida.txt'
    if (Test-Path $sal) { Remove-Item $sal -Force }
    $p = Start-Process powershell.exe -ArgumentList $Linea -PassThru -WindowStyle Hidden `
         -RedirectStandardOutput $sal -RedirectStandardError "$sal.err"
    $salio = $p.WaitForExit(10000)
    # (v1.4.0 - auditoria) SE CIERRA EL HIJO SI SIGUE VIVO.
    #
    # Uno de los patrones que se comprueban aqui es el de '-NoExit', y ese hijo
    # NO termina nunca: es lo que significa -NoExit. Sin este cierre, cada
    # ejecucion de la suite dejaba un powershell.exe inmortal. Se midieron DIEZ
    # huerfanos acumulados en una sola jornada de trabajo.
    #
    # Y no era solo consumo: esos hijos heredan los descriptores de salida del
    # proceso que los lanzo, asi que mantenian abiertas tuberias que ya nadie
    # iba a cerrar. Efecto observado: el lanzador de la suite parecia COLGARSE
    # al capturar su salida (la lectura nunca recibia el fin de fichero) y
    # ficheros temporales que no se podian borrar por estar "en uso".
    if (-not $salio -or -not $p.HasExited) {
        try { $p.Kill() } catch {}
        try { $null = $p.WaitForExit(3000) } catch {}
    }
    $txt = if (Test-Path $sal) { [string](Get-Content $sal -Raw) } else { '' }
    $m = [regex]::Match([string]$txt, 'RECIBIDO=\[(.*?)\]')
    if ($m.Success) { return $m.Groups[1].Value }
    return '<<NO ARRANCO>>'
}

try {
    $valores = @(
        @{ n = 'sencillo';                v = 'mipreset' }
        @{ n = 'con espacios';            v = 'mi preset con espacios' }
        @{ n = 'con comillas dobles';     v = 'pre"set' }
        @{ n = 'barra invertida final';   v = 'C:\ruta\carpeta\' }
        @{ n = 'comillas y espacios';     v = 'C:\Mis Cosas\pre"set final\' }
        @{ n = 'ruta con parentesis';     v = 'C:\Program Files (x86)\cosa' }
        @{ n = 'cadena vacia';            v = '' }
        @{ n = 'nulo';                    v = $null }
    )

    foreach ($c in $valores) {
        $script:WpiRootBoundParameters = @{ Preset = $c.v }
        # OJO: la funcion devuelve ',@(...)' para que PowerShell no
        # desenvuelva la coleccion. NO hay que envolverla otra vez con @().
        $tok = Get-WpiRootPowerShellArguments
        $i = [array]::IndexOf($tok, '-File')
        $tok[$i + 1] = $hijo
        $recibido = EjecutarHijo (Join-WpiNativeArguments $tok)
        $esperado = if ($null -eq $c.v) { '' } else { [string]$c.v }
        Probar $c.n $esperado $recibido
    }

    # --- El caso que mataba al proceso hijo ---
    # Un parametro con lista cerrada y valor vacio: el enlazador lo
    # rechaza y el proceso muere antes de ejecutar nada.
    $lineaMala = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Update ""' -f $hijo
    Probar 'lista cerrada con valor vacio: MATA al hijo' '<<NO ARRANCO>>' (EjecutarHijo $lineaMala)

    # Omitiendolo, arranca. Es lo que hace ahora el codigo.
    $lineaBuena = '-NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $hijo
    Probar 'omitido: el hijo arranca' '' (EjecutarHijo $lineaBuena)

    # --- Los vacios no se envian ---
    $script:WpiRootBoundParameters = @{ Preset = ''; Update = 'recommended' }
    $tok = Get-WpiRootPowerShellArguments
    Probar 'un valor vacio no se incluye' 'False' ([bool](@($tok) -contains '-Preset'))
    Probar 'un valor con contenido si se incluye' 'True' ([bool](@($tok) -contains '-Update'))

    # --- N8: los tres patrones de relanzamiento que montaban argumentos
    # a mano ('"' + $f + '"'). El guion hijo recibe una ruta LEGAL pero
    # dificil (espacios y parentesis); el valor imposible (comilla doble
    # y barra invertida final, que no pueden ir en un nombre de fichero)
    # viaja por -Iso, que es una cadena y no necesita existir.
    $rutaDificil = 'C:\iso pre"set final\'
    $hijoDificil = Join-Path $tmp 'hijo difi (x86).ps1'
    $cuerpo = 'param([string]$Preset, [string]$Iso)' + "`r`n" + '"RECIBIDO=[$PSCommandPath]"' + "`r`n" + '"ISO=[$Iso]"'
    Set-Content -LiteralPath $hijoDificil -Value $cuerpo -Encoding UTF8

    # Patron 1: -File <guion> (exportacion de drivers, elevado).
    # El hijo imprime su propia ruta: si llega entera, el -File llego.
    $recibido = EjecutarHijo (Join-WpiNativeArguments @('-NoProfile','-ExecutionPolicy','Bypass','-File', $hijoDificil))
    Probar 'patron -File: guion con espacios/parentesis' $hijoDificil $recibido

    # Patron 2: -File <guion> -Iso <ruta> (verificador de imagen, elevado).
    # Aqui esta el caso que el entrecomillado a mano rompia de verdad:
    # comillas dobles DENTRO del valor y barra invertida final.
    $sal2 = Join-Path $tmp 'salida2.txt'
    if (Test-Path $sal2) { Remove-Item $sal2 -Force }
    $linea2 = Join-WpiNativeArguments @('-NoProfile','-ExecutionPolicy','Bypass','-File', $hijoDificil, '-Iso', $rutaDificil)
    $p = Start-Process powershell.exe -ArgumentList $linea2 -PassThru -WindowStyle Hidden -RedirectStandardOutput $sal2 -RedirectStandardError "$sal2.err"
    $null = $p.WaitForExit(10000)
    $txt2 = if (Test-Path $sal2) { Get-Content $sal2 -Raw } else { '' }
    $m2 = [regex]::Match([string]$txt2, 'ISO=\[(.*?)\]', 'Singleline')
    Probar 'patron -File -Iso: valor con comillas y barra final' $rutaDificil ($(if ($m2.Success) { $m2.Groups[1].Value } else { '<<NO ARRANCO>>' }))

    # Patron 3: -NoExit -File <guion> (creacion de ISO, elevado).
    # -NoExit no cambia el entrecomillado: la ruta debe llegar igual.
    $recibido3 = EjecutarHijo (Join-WpiNativeArguments @('-NoExit','-NoProfile','-ExecutionPolicy','Bypass','-File', $hijoDificil))
    Probar 'patron -NoExit -File: guion con espacios/parentesis' $hijoDificil $recibido3

    # --- Y el grep sobre el codigo real: ningun RunAs entrecomilla a mano ---
    # Se lee WPI_Moderno.ps1 tal cual esta en el disco y se exige que
    # ninguna linea con '-Verb RunAs' contenga la construccion "'"" + $x
    # que rompia las rutas con comillas o barra final.
    $lineas = [IO.File]::ReadAllLines($script:FicheroWpi)
    $malas = @($lineas | Where-Object { $_ -match '-Verb\s+RunAs' -and $_ -match '\x27\s*\+\s*\$' })
    Probar 'lineas RunAs con entrecomillado a mano' '0' $malas.Count
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Argumentos de relanzamiento')
