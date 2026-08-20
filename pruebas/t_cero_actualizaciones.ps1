# =====================================================================
# N10: "cero actualizaciones" por ESTRUCTURA, no por idioma
# ---------------------------------------------------------------------
# QUE PROTEGE ESTA PRUEBA
# Antes, para decidir que "no hay actualizaciones" era un resultado
# legitimo se buscaba una frase en ingles o espanol dentro de la salida
# de winget. En un Windows en aleman, frances o portugues esa frase no
# aparece y el programa informaba "error de consulta" en un equipo
# perfectamente sano.
#
# Ahora el veredicto es estructural: codigo de salida 0 + tabla bien
# formada + cero filas de datos = cero legitimo, en cualquier idioma.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Cero actualizaciones: veredicto por estructura ===' -ForegroundColor Cyan

. ([scriptblock]::Create((Get-CodigoFunciones 'Parse-WingetTable', 'Get-WpiEscaneoCeroVeredicto')))

# Tabla winget bien formada con CERO filas de datos, con el mensaje que
# cada idioma de Windows imprimiria despues de la tabla.
function TablaVacia([string]$Mensaje) {
    $cab = 'Nombre                   Identificador          Version   Disponible  Origen'
    $sep = '---------------------------------------------------------------------'
    return ($cab + "`r`n" + $sep + "`r`n`r`n" + $Mensaje + "`r`n")
}

# --- Codigo 0 + tabla vacia: cero LEGITIMO en cualquier idioma ---
# El caso clave es el aleman (y los demas idiomas no cubiertos por el
# regex antiguo): antes estos daban "error de consulta".
Probar 'codigo 0, tabla vacia, mensaje EN'   'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'No available upgrade found.') 0)
Probar 'codigo 0, tabla vacia, mensaje ES'   'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'No se encontraron actualizaciones aplicables.') 0)
Probar 'codigo 0, tabla vacia, mensaje DE'   'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'Keine verfügbaren Upgrades gefunden.') 0)
Probar 'codigo 0, tabla vacia, mensaje FR'   'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'Aucune mise à jour disponible.') 0)
Probar 'codigo 0, tabla vacia, mensaje PT'   'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'Nenhuma atualização disponível.') 0)
Probar 'codigo 0, tabla vacia, sin mensaje'  'CeroValido' (Get-WpiEscaneoCeroVeredicto (TablaVacia '') 0)

# --- Codigo 0 PERO sin tabla: no se puede afirmar cero legitimo ---
Probar 'codigo 0, solo texto sin tabla'      'FormatoNoReconocido' (Get-WpiEscaneoCeroVeredicto "Keine verfügbaren Upgrades gefunden.`r`n" 0)
Probar 'codigo 0, salida vacia'              'FormatoNoReconocido' (Get-WpiEscaneoCeroVeredicto '' 0)
Probar 'codigo 0, solo separador sin cabecera' 'FormatoNoReconocido' (Get-WpiEscaneoCeroVeredicto "`r`n---------------------------------------------------------------------`r`n" 0)
Probar 'codigo 0, cabecera de error'         'FormatoNoReconocido' (Get-WpiEscaneoCeroVeredicto "Failed in attempting to update the source: winget`r`n---------------------------------------------------------------------`r`n" 0)

# --- Codigo distinto de 0: consulta invalida, siempre ---
Probar 'codigo 1 (fallo)'                    'ConsultaInvalida' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'No available upgrade found.') 1)
Probar 'codigo 0x8A15002B (fallo de origen)' 'ConsultaInvalida' (Get-WpiEscaneoCeroVeredicto (TablaVacia 'x') -1978335189)

# --- Salida truncada: no debe dar CeroValido por mucho que el texto sobre ---
# Truncada ANTES de que empiece la tabla (no hay separador).
$trunc1 = 'Nombre                   Identificador          Version   Dispon'
Probar 'truncada antes del separador'        'FormatoNoReconocido' (Get-WpiEscaneoCeroVeredicto $trunc1 0)
# Truncada EN MEDIO de una fila: hay fila de datos (incompleta) -> no es cero.
$trunc2 = "Nombre                   Identificador          Version   Disponible  Origen`r`n---------------------------------------------------------------------`r`n7zip                     7zip.7zip              24.08"
Probar 'truncada en mitad de una fila'       'ConDatos' (Get-WpiEscaneoCeroVeredicto $trunc2 0)

# --- Tabla con datos: veredicto ConDatos, nunca CeroValido ---
$tablaCon = "Nombre                   Identificador          Version   Disponible  Origen`r`n---------------------------------------------------------------------`r`n7zip                     7zip.7zip              24.08     25.01       winget`r`n"
Probar 'tabla con una fila de datos'         'ConDatos' (Get-WpiEscaneoCeroVeredicto $tablaCon 0)

# --- Y Parse-WingetTable ve cero filas donde el veredicto dice CeroValido ---
# Se cuenta como el llamador real (foreach): @() alrededor de un ArrayList
# vacio devuelto con la coma del final cuenta el ENVOLTORIO, no las filas.
$nFilas = 0
foreach ($fila in (Parse-WingetTable (TablaVacia 'x'))) { $nFilas++ }
Probar 'Parse-WingetTable: la tabla vacia tiene 0 filas' '0' $nFilas

exit (Resumen 'Cero actualizaciones')
