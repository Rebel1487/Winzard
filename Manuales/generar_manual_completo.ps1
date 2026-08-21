# Winzard - https://github.com/Rebel1487/Winzard
# Copyright (c) 2026 Rebel1487 - creator and founder of the project
# SPDX-License-Identifier: MIT
# Genera el manual COMPLETO de cada idioma concatenando los manuales por seccion,
# con indice al principio. Ejecutalo tras editar cualquier manual individual.
$ErrorActionPreference = 'Stop'
$base = Split-Path -Parent $MyInvocation.MyCommand.Path
$cfg = @(
    @{ Dir = 'es'; Out = '00_MANUAL_COMPLETO.md'; Titulo = '# WINZARD — MANUAL COMPLETO (español)'
       Intro = 'Todos los manuales de Winzard en un solo documento. Cada sección explica qué es, para qué sirve cada botón y cómo usarla paso a paso. También tienes cada manual por separado en esta misma carpeta — y puedes leerlos todos DENTRO de Winzard, desde los botones del Inicio rápido.'
       Indice = '## Índice' }
    @{ Dir = 'en'; Out = '00_COMPLETE_MANUAL.md'; Titulo = '# WINZARD — COMPLETE MANUAL (English)'
       Intro = 'All the Winzard manuals in a single document. Each section explains what it is, what every button does and how to use it step by step. Each manual is also available separately in this folder — and you can read them all INSIDE Winzard, from the Quick start buttons.'
       Indice = '## Index' }
)
foreach ($c in $cfg) {
    $dir = Join-Path $base $c.Dir
    $files = Get-ChildItem $dir -Filter '*.md' | Where-Object { $_.Name -notmatch '^00_' } | Sort-Object Name
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($c.Titulo)
    [void]$sb.AppendLine()
    [void]$sb.AppendLine($c.Intro)
    [void]$sb.AppendLine()
    [void]$sb.AppendLine($c.Indice)
    foreach ($f in $files) {
        $first = (Get-Content $f.FullName -TotalCount 1 -Encoding UTF8) -replace '^#\s*', ''
        # El ancla se calcula EXACTAMENTE como la genera GitHub, y con la misma
        # regla que ya valida pruebas\t_enlaces_readme.ps1:
        #   minusculas -> fuera puntuacion y emojis (se CONSERVAN letras con
        #   tilde, numeros, guion y subrayado) -> CADA espacio pasa a un guion.
        #
        # La version anterior hacia dos cosas mal y los 15 enlaces del indice
        # estaban rotos en los dos idiomas desde la v1.1.0:
        #   1. La clase [^a-z0-9áéíóúñü...] dependia de que este fichero se
        #      leyera como UTF-8. Generado sin marca de codificacion, las
        #      tildes de la propia clase se corrompian y el ancla perdia los
        #      acentos ('reparacin' en vez de 'reparación').
        #   2. Colapsaba ' · ' en UN guion. GitHub quita el punto y convierte
        #      cada espacio restante en un guion, o sea DOS guiones seguidos.
        $anchor = ($first.ToLowerInvariant() -replace '[^\p{L}\p{N}\s_-]', '') -replace '\s', '-'
        [void]$sb.AppendLine(('- [{0}](#{1})' -f $first, $anchor))
    }
    [void]$sb.AppendLine()
    foreach ($f in $files) {
        [void]$sb.AppendLine('---')
        [void]$sb.AppendLine()
        [void]$sb.AppendLine((Get-Content $f.FullName -Raw -Encoding UTF8).TrimEnd())
        [void]$sb.AppendLine()
    }
    $outPath = Join-Path $dir $c.Out
    [System.IO.File]::WriteAllText($outPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ("{0}: {1} secciones -> {2}" -f $c.Dir, $files.Count, $c.Out)
}
