# =====================================================================
#  La Suite de Reparacion no se calla si pierde su estado
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  estado.json es la memoria de la Suite: la puntuacion del diagnostico,
#  los hallazgos y las fases ya hechas. La Suite se ejecuta en equipos
#  rotos y atraviesa reinicios, asi que ese fichero es lo unico que
#  sobrevive entre fase y fase.
#
#  Read-State y Write-State lo manejaban con catch VACIO.
#
#  QUE PASABA DE VERDAD
#  Si estado.json se corrompia -- un corte de luz a mitad de escritura,
#  que es JUSTO el escenario en el que se usa esto -- Read-State se
#  tragaba el error y devolvia un estado en blanco. La Suite seguia
#  adelante tan tranquila, el informe final se construia sobre nada, y
#  el usuario leia "no se encontro ningun problema" en un equipo que
#  acababa de dar un fallo grave.
#
#  Y si Write-State no podia escribir -- disco lleno, que es de lo mas
#  comun en los equipos que llegan aqui -- todo lo aprendido se perdia
#  sin una sola linea de aviso.
#
#  Las dos cosas rompen la regla del proyecto: nada de catch vacio en
#  logica de estado, diagnostico o seguridad. Esto era las tres.
#
#  COMO SE PRUEBA
#  Se extraen las funciones REALES de los dos cerebros y se ejecutan
#  contra una carpeta temporal con un estado.json roto a proposito.
#  Nada de replicas: este proyecto ya sabe como acaban.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== La Suite no se calla si pierde su estado ===' -ForegroundColor Cyan

$cerebros = @{
    ES = Join-Path $script:ProyectoRaiz 'Suite_Reparacion_ES\src\suite_helper.ps1'
    EN = Join-Path $script:ProyectoRaiz 'Suite_Reparacion_EN\src\suite_helper.ps1'
}

foreach ($idioma in @('ES', 'EN')) {
    $ruta = $cerebros[$idioma]
    Probar ("esta el cerebro {0}" -f $idioma) 'True' (Test-Path -LiteralPath $ruta)
    if (-not (Test-Path -LiteralPath $ruta)) { continue }

    # --- 1) Ni un catch vacio en las dos funciones de estado ---
    $codigo = Get-CodigoFunciones -Nombre @('Read-State', 'Write-State') -Ruta $ruta
    Probar ("{0}: Read-State y Write-State sin catch vacio" -f $idioma) '0' `
        (@([regex]::Matches($codigo, 'catch\s*\{\s*\}')).Count)

    # Y que el catch diga algo, no que simplemente exista.
    Probar ("{0}: los dos catch dejan constancia" -f $idioma) '2' `
        (@([regex]::Matches($codigo, 'Write-StateIncidencia')).Count)
}

# ---------------------------------------------------------------------
#  2) Y funciona de verdad: se ejecuta contra un estado roto
# ---------------------------------------------------------------------
# Comprobar que el codigo "parece" correcto no basta. Se monta una
# carpeta temporal, se deja dentro un estado.json truncado como lo
# dejaria un corte de luz, y se llama a la funcion real.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('wpi_prueba_estado_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
    $Work = $tmp
    $StateFile = Join-Path $tmp 'estado.json'
    # Truncado a mitad de un array: JSON invalido, como el de verdad.
    [IO.File]::WriteAllText($StateFile, '{"score_before": 42, "findings": [')

    . ([scriptblock]::Create((Get-CodigoFunciones -Nombre @('Write-StateIncidencia', 'Read-State', 'Write-State') -Ruta $cerebros['ES'])))

    # Se llama a la funcion real con el estado roto.
    $estado = Read-State

    Probar 'con el estado roto no revienta' 'True' ($null -ne $estado)
    Probar 'que efectivamente viene en blanco' 'True' ($null -eq $estado.score_before)

    $log = Join-Path $tmp 'estado_incidencias.log'
    Probar 'deja constancia en estado_incidencias.log' 'True' (Test-Path -LiteralPath $log)
    if (Test-Path -LiteralPath $log) {
        $txt = [IO.File]::ReadAllText($log)
        Probar 'y el aviso dice que se pierde lo anterior' 'True' `
            ([bool]($txt -match 'no se pudo leer estado\.json'))
        # El mensaje del sistema viene con tildes. Si el registro se
        # escribiera en UTF-8, al leerlo desde la consola de Windows
        # saldria roto y el diagnostico no serviria de nada.
        Probar 'el registro incluye el motivo real del fallo' 'True' `
            ([bool]($txt.Length -gt 60))
    }

    # --- 3) Y cuando NO hay problema, no molesta ---
    $tmp2 = Join-Path ([IO.Path]::GetTempPath()) ('wpi_prueba_estado_ok_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $tmp2 -Force | Out-Null
    try {
        $Work = $tmp2
        $StateFile = Join-Path $tmp2 'estado.json'
        [IO.File]::WriteAllText($StateFile, '{"score_before": 42, "findings": [], "phases": []}')
        $ok = Read-State
        Probar 'con un estado bueno, lo lee' '42' ([string]$ok.score_before)
        Probar 'y no inventa ninguna incidencia' 'False' `
            (Test-Path -LiteralPath (Join-Path $tmp2 'estado_incidencias.log'))
    } finally {
        Remove-Item -LiteralPath $tmp2 -Recurse -Force -ErrorAction SilentlyContinue
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Estado de la Suite')
