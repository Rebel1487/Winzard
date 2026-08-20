# =====================================================================
#  La carpeta de registros: garantizarla sin romper la simulacion
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  La carpeta solo se creaba en el camino de arranque normal. Los modos
#  especiales se saltaban esa linea y varios sitios daban por hecho que
#  estaba ahi. No rompia nada, pero funcionaba por casualidad.
#
#  Y hay un matiz que es facil equivocarse al arreglarlo: en simulacion
#  NO se puede crear. Crear una carpeta ya es tocar el disco, y el modo
#  que promete no cambiar nada tiene que cumplirlo tambien con eso.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Carpeta de registros: se garantiza, salvo en simulacion ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'Confirm-WpiLogDir')))

$base = Join-Path ([IO.Path]::GetTempPath()) ('wz_logdir_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))

try {
    # --- 1: modo normal, la carpeta NO existe -> se crea ---
    $Config = @{ LogDir = (Join-Path $base 'caso1') }
    $WhatIfPreference = $false
    $DryRun = $false
    Probar 'antes: la carpeta no existe' 'False' (Test-Path $Config.LogDir)
    $r = Confirm-WpiLogDir
    Probar 'modo normal: devuelve verdadero' 'True' $r
    Probar 'modo normal: la carpeta EXISTE' 'True' (Test-Path $Config.LogDir)

    # --- 2: modo normal, ya existia -> sigue bien ---
    $r = Confirm-WpiLogDir
    Probar 'llamarla dos veces no falla' 'True' $r

    # --- 3: SIMULACION -> no se crea nada ---
    $Config = @{ LogDir = (Join-Path $base 'caso3') }
    $DryRun = $true
    $r = Confirm-WpiLogDir
    Probar 'en simulacion: devuelve falso' 'False' $r
    Probar 'en simulacion: NO crea la carpeta' 'False' (Test-Path $Config.LogDir)

    # --- 4: con -WhatIf tampoco ---
    $Config = @{ LogDir = (Join-Path $base 'caso4') }
    $DryRun = $false
    $WhatIfPreference = $true
    $r = Confirm-WpiLogDir
    Probar 'con -WhatIf: devuelve falso' 'False' $r
    Probar 'con -WhatIf: NO crea la carpeta' 'False' (Test-Path $Config.LogDir)

    # --- 5: sin configuracion, no revienta ---
    $WhatIfPreference = $false
    $Config = $null
    Probar 'sin configuracion: devuelve falso sin lanzar' 'False' (Confirm-WpiLogDir)

    $Config = @{ LogDir = '' }
    Probar 'con ruta vacia: devuelve falso sin lanzar' 'False' (Confirm-WpiLogDir)

    # --- 6: el diario respeta el resultado ---
    # Add-WpiJournal debe salirse si la carpeta no esta disponible: un modo
    # que no cambia nada tampoco puede dejar entradas en el diario.
    $codigo = Get-FuncionReal -Nombre 'Add-WpiJournal'
    Probar 'el diario consulta la carpeta antes de escribir' 'True' `
        ([bool]($codigo -match 'if \(-not \(Confirm-WpiLogDir\)\) \{ return \}'))
}
finally {
    Remove-Item $base -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Carpeta de registros')
