# =====================================================================
#  El primer arranque avisa antes de empezar
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Quien encendia un equipo instalado con una imagen de Winzard llegaba al
#  escritorio y las cosas EMPEZABAN SOLAS. No veia que iba a pasar y no
#  podia pararlo.
#
#  Por muy util que sea, eso es justo lo que hace desconfiar de una imagen
#  ajena. Y la desconfianza es el tema de fondo de este proyecto: lo que
#  mas rinde no son funciones nuevas, es transparencia.
#
#  EL EQUILIBRIO QUE HAY QUE MANTENER
#  Una pregunta que espera para siempre romperia el caso de uso principal:
#  dejar un equipo instalandose solo e irte. Por eso hay cuenta atras.
#
#  Y HAY UN CASO QUE PODRIA COLGAR EL PROCESO PARA SIEMPRE:
#  sin consola interactiva (tarea programada, sesion sin ventana),
#  [Console]::KeyAvailable LANZA. Si eso no se capturase, una instalacion
#  desatendida se quedaria esperando una tecla que nadie va a pulsar.
#  Es el caso mas importante de esta prueba.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Aviso con cuenta atras en el primer arranque ===' -ForegroundColor Cyan

function L2 { param($es, $en) return $es }
. ([scriptblock]::Create((Get-CodigoFunciones 'Wait-WpiFirstBootConfirm')))

# --- 1: sin teclado NO se espera ---
# Se ejecuta en un proceso hijo con la entrada cerrada, que es como corre
# una tarea programada. Si se colgara, el WaitForExit lo delataria.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('wz_fb_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
    $guion = Join-Path $tmp 'sinteclado.ps1'
    $cuerpo = @'
function L2 { param($es, $en) return $es }
CODIGO_FUNCION
$r = Wait-WpiFirstBootConfirm -Segundos 20 -Fases @('Aplicaciones', 'Ajustes')
"RESULTADO=[$r]"
'@
    $cuerpo = $cuerpo.Replace('CODIGO_FUNCION', (Get-CodigoFunciones 'Wait-WpiFirstBootConfirm'))
    Set-Content -LiteralPath $guion -Value $cuerpo -Encoding UTF8

    $sal = Join-Path $tmp 'salida.txt'
    # Entrada vacia de verdad: 'NUL' no sirve como ruta para Start-Process.
    # Con un fichero vacio, el hijo tiene la entrada cerrada de inmediato,
    # que es como corre una tarea programada.
    $vacio = Join-Path $tmp 'vacio.txt'
    Set-Content -LiteralPath $vacio -Value '' -NoNewline
    $t0 = Get-Date
    $p = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $guion) `
         -PassThru -WindowStyle Hidden -RedirectStandardOutput $sal -RedirectStandardError "$sal.err" -RedirectStandardInput $vacio
    $termino = $p.WaitForExit(25000)
    $tardo = ((Get-Date) - $t0).TotalSeconds
    if (-not $termino) { try { $p.Kill() } catch {} }

    Probar 'sin teclado: NO se queda colgado' 'True' $termino
    # 20 s de cuenta atras: si de verdad no espera, tarda MUCHO menos.
    Probar 'sin teclado: no agota la cuenta atras' 'True' ([bool]($tardo -lt 12))

    $txt = if (Test-Path $sal) { [string](Get-Content $sal -Raw) } else { '' }
    Probar 'sin teclado: decide empezar' 'True' ([bool]($txt -match 'RESULTADO=\[Empezar\]'))
    Probar 'y lo dice, no lo hace en silencio' 'True' ([bool]($txt -match 'sin teclado'))

    # --- 2: el plan se enseña ANTES de esperar ---
    Probar 'enseña las fases que va a hacer' 'True' `
        ([bool]($txt -match 'Aplicaciones' -and $txt -match 'Ajustes'))
    Probar 'dice que el bloatware ya se quito' 'True' ([bool]($txt -match 'bloatware'))
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

# --- 3: cuenta atras cero = no se espera ---
# Permite desactivarlo por configuracion para un despliegue en serie.
$src = [IO.File]::ReadAllText($script:FicheroWpi)
Probar 'se puede desactivar por configuracion' 'True' `
    ([bool]($src -match 'FirstBootCountdown'))
Probar 'con cero segundos no se llama a la espera' 'True' `
    ([bool]($src -match 'if \(\$__segundos -gt 0\)'))

# --- 4: solo en el primer arranque, y nunca en simulacion ---
Probar 'solo aplica al primer arranque' 'True' `
    ([bool]($src -match 'if \(\$FirstBoot -and -not \$DryRun\)'))

# --- 5: cancelar termina sin hacer nada ---
$i = $src.IndexOf("if (`$__decision -eq 'Cancelar')")
$bloque = if ($i -ge 0) { $src.Substring($i, [Math]::Min(600, $src.Length - $i)) } else { '' }
Probar 'al cancelar, sale sin aplicar nada' 'True' ([bool]($bloque -match 'exit 0'))
Probar 'y dice que no se ha hecho nada'     'True' ([bool]($bloque -match 'No se ha hecho nada'))

exit (Resumen 'Aviso del primer arranque')
