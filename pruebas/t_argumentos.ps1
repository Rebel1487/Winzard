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
    $null = $p.WaitForExit(10000)
    $txt = if (Test-Path $sal) { Get-Content $sal -Raw } else { '' }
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
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Argumentos de relanzamiento')
