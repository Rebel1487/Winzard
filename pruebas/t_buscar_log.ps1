# =====================================================================
#  Find-WgDiagLog -- emparejar cada aplicacion con SU registro de winget
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  Esta funcion estuvo ROTA de forma incondicional: no podia devolver una
#  ruta nunca. La coleccion se llamaba '$matches', que es una variable
#  AUTOMATICA de PowerShell; el operador -match la sobrescribia con una
#  tabla hash y el .Add() lanzaba una excepcion, que un 'catch {}' vacio
#  convertia en $null -- indistinguible de "no hay registro".
#
#  Nadie se entero durante toda la vida del fallo. Esta prueba existe
#  para que no vuelva a pasar.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Find-WgDiagLog: buscar el registro de winget de una app ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'Find-WgDiagLog')))

# Carpeta de registros falsa: no se toca la de winget de verdad.
$dir = Join-Path ([IO.Path]::GetTempPath()) ('wz_pruebas_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$script:WgDiagDir = $dir

function NuevoLog {
    param([string]$Nombre, [int]$Pid_, [int]$LineasAntes = 0)
    $p = Join-Path $dir $Nombre
    $l = New-Object System.Collections.ArrayList
    for ($i = 1; $i -le $LineasAntes; $i++) { [void]$l.Add("cabecera de relleno $i") }
    [void]$l.Add("2026-08-19 11:47:21.837 <I> [CORE] Process: winget.exe[$Pid_], Level[1], Offset: 00007FF")
    [void]$l.Add("2026-08-19 11:47:21.837 <I> [CORE] OS: Windows.Desktop v10.0.26200")
    Set-Content -LiteralPath $p -Value $l -Encoding UTF8
    return $p
}

$T0 = (Get-Date).AddMinutes(-1)
$T1 = (Get-Date).AddMinutes(1)
function Limpiar { Get-ChildItem $dir -File | Remove-Item -Force }

try {
    # --- 1: una sola coincidencia -> devuelve la ruta ---
    Limpiar
    NuevoLog 'WinGet-a.log' 20008 | Out-Null
    NuevoLog 'WinGet-b.log' 31111 | Out-Null
    $r = Find-WgDiagLog 20008 $T0 $T1
    Probar 'una coincidencia devuelve su fichero' 'WinGet-a.log' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 2: ninguna coincidencia -> nulo ---
    $r = Find-WgDiagLog 99999 $T0 $T1
    Probar 'sin coincidencias devuelve nulo' 'NULO' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 3: dos del mismo identificador -> ambiguo, nulo ---
    # Un identificador de proceso puede reutilizarse. Ante la duda NO se
    # atribuye el registro: mejor no decir nada que señalar el equivocado.
    NuevoLog 'WinGet-c.log' 20008 | Out-Null
    $r = Find-WgDiagLog 20008 $T0 $T1
    Probar 'dos coincidencias es ambiguo: nulo' 'NULO' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 4: identificador dentro del limite de 80 lineas ---
    Limpiar
    NuevoLog 'WinGet-d.log' 44444 78 | Out-Null
    $r = Find-WgDiagLog 44444 $T0 $T1
    Probar 'identificador en la linea 79: lo encuentra' 'WinGet-d.log' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 5: identificador MAS ALLA de las 80 lineas -> no lo busca ---
    # Es el diseño: leer el fichero entero seria caro y el identificador
    # siempre esta en la cabecera. Se documenta como limite conocido.
    Limpiar
    NuevoLog 'WinGet-e.log' 55555 200 | Out-Null
    $r = Find-WgDiagLog 55555 $T0 $T1
    Probar 'identificador en la linea 201: fuera del limite' 'NULO' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 6: identificador invalido -> nulo sin mirar nada ---
    $r = Find-WgDiagLog 0 $T0 $T1
    Probar 'identificador cero: nulo' 'NULO' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })

    # --- 7: fichero fuera de la ventana temporal -> se ignora ---
    Limpiar
    $p = NuevoLog 'WinGet-f.log' 66666
    (Get-Item $p).LastWriteTime = (Get-Date).AddHours(-5)
    $r = Find-WgDiagLog 66666 $T0 $T1
    Probar 'fichero de hace 5 horas: fuera de ventana' 'NULO' $(if ($r) { Split-Path $r -Leaf } else { 'NULO' })
}
finally {
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
}

exit (Resumen 'Find-WgDiagLog')
