# =====================================================================
#  Una ruta con enye o tilde llega entera a donde tiene que llegar
# ---------------------------------------------------------------------
#  QUE PROTEGE ESTA PRUEBA
#  El creador de ISO escribe kit-config.json en UTF-8 sin BOM y despues
#  el motor lo vuelve a leer. Lo leia asi:
#
#      Get-Content $ConfigPath -Raw | ConvertFrom-Json
#
#  Sin decir la codificacion, Windows PowerShell 5.1 usa la pagina ANSI
#  del sistema. Cada caracter no ASCII se parte en dos: una carpeta que
#  existe de verdad, "...\ido espanol\", llegaba convertida en
#  "...\ido espaAtildeol\" y el motor decia:
#
#      ERROR: No se encuentra la ISO origen: ...
#
#  sobre un fichero que estaba justo ahi. Lo vio el usuario el 30/08/2026
#  con una carpeta que llevaba una enye.
#
#  COMO SE COMPRUEBA
#  Se escribe un JSON con una ruta acentuada tal y como lo hace el
#  programa y se lee de las dos maneras. No se toca ninguna ISO.
# =====================================================================
. (Join-Path (Split-Path -Parent $PSCommandPath) '_comun.ps1')

Write-Host ''
Write-Host '=== Las rutas con acentos no se rompen ===' -ForegroundColor Cyan

$ruta = Join-Path $script:ProyectoRaiz 'WPI_Moderno.ps1'
$src  = [IO.File]::ReadAllText($ruta)

# --- 1: ninguna lectura de JSON se queda sin decir la codificacion ---
$sinEncoding = @()
foreach ($m in [regex]::Matches($src, '(?m)^.*Get-Content[^\r\n]*ConvertFrom-Json.*$')) {
    $l = $m.Value
    if ($l.TrimStart().StartsWith('#')) { continue }
    if ($l -notmatch '-Encoding\s+UTF8') { $sinEncoding += $l.Trim() }
}
foreach ($l in $sinEncoding) { Write-Host ('         ' + $l.Substring(0, [Math]::Min(88, $l.Length))) -ForegroundColor Yellow }
Probar 'toda lectura de JSON dice su codificacion' '0' $sinEncoding.Count

# --- 2: y la del motor de ISO en concreto ---
Probar 'el motor de ISO lee kit-config.json en UTF-8' 'True' `
    ($src.Contains('$cfg = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8'))

# --- 3: el viaje de ida y vuelta con una enye, de verdad ---
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('wz_acentos_' + [Guid]::NewGuid().ToString('N').Substring(0,8) + '.json')
try {
    $original = 'C:\Users\alex\Desktop\PRUEBAS\ido espa' + [char]0x00F1 + 'ol\Win11.iso'
    $doc = @{ SourceIso = $original } | ConvertTo-Json
    # Se escribe como lo hace Set-WpiContent: UTF-8 SIN BOM.
    [IO.File]::WriteAllText($tmp, $doc, (New-Object Text.UTF8Encoding($false)))

    $conEncoding = (Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json).SourceIso
    Probar 'leyendo en UTF-8 la ruta llega entera' 'True' ($conEncoding -eq $original)

    # --- 4: control de mordida ---
    #  Sin decir la codificacion TIENE que romperse. Si el cebo no muerde,
    #  la comprobacion de arriba no demuestra nada.
    $sin = (Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json).SourceIso
    Probar 'CEBO: sin -Encoding la ruta si se rompia' 'True' ($sin -ne $original)
    Probar 'CEBO: y se rompia alargandose' 'True' ([bool]($sin.Length -gt $original.Length))
} finally {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
}

# --- 5: el idioma de la imagen sigue al de la ventana ---
Probar 'el asistente propone el idioma de la ventana' 'True' `
    ($src.Contains("Locale = `$(if (`$script:Lang -eq 'en') { 'en-US' } else { 'es-ES' })"))

exit (Resumen 'Rutas con acentos' -Esperados 6)
