# Confere o jogo sem usar IA: importa, roda as provas, os testes do jogo e, se pedido, mede o FPS.
#   conferir.ps1 [-Pasta <copia do repositorio>] [-Prova lio/testes/auto/x.gd] [-SoProvas] [-Medir] [-Relatorio <arquivo>]
# Sai com 0 se tudo passou.
param([string]$Pasta, [string]$Prova, [switch]$SoProvas, [switch]$Medir, [string]$Relatorio)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'comum.ps1')
if (-not $Pasta) { $Pasta = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path }
if (-not $env:GODOT_CONSOLE) { $a = Join-Path $Pasta '../../Ferramentas/ambiente.ps1'; if (Test-Path -LiteralPath $a) { . $a } }
if (-not $env:GODOT_CONSOLE) { throw 'Falta GODOT_CONSOLE: rode preparar_pc.ps1 antes.' }
$lio = Join-Path $Pasta 'lio'
$log = Join-Path ([IO.Path]::GetTempPath()) ('lio_' + [guid]::NewGuid().ToString('N') + '.txt')
$linhas = New-Object System.Collections.ArrayList
$script:falhas = 0

function Passo($nome, [string[]]$argumentos, $minutos, $exige) {
    $c = Roda $env:GODOT_CONSOLE $argumentos $lio $log $minutos
    $t = [IO.File]::ReadAllText($log)
    $ruim = @($t -split "`r?`n" | Where-Object { $_ -match 'FALHOU|SCRIPT ERROR|Parse Error|^\s+at: .*\.gd' } | Select-Object -First 25)
    $certo = ($c -eq 0) -and -not ($t -match 'FALHOU|SCRIPT ERROR|Parse Error') -and (-not $exige -or $t -match $exige)
    if ($certo) { [void]$linhas.Add("ok      $nome") }
    else {
        $script:falhas++
        $porque = if ($c -eq 124) { "passou de $minutos minutos" } elseif ($c -ne 0) { "codigo $c" } elseif (-not $ruim) { 'terminou sem dizer que passou' } else { 'com erros' }
        [void]$linhas.Add("FALHOU  $nome ($porque)")
        foreach ($r in $ruim) { [void]$linhas.Add("        $($r.Trim())") }
    }
    return $t
}

try {
    # A importacao tambem registra as classes novas.
    $null = Roda $env:GODOT_CONSOLE @('--headless', '--path', $lio, '--import') $lio $log 20
    $provas = New-Object System.Collections.ArrayList
    if ($Prova) { [void]$provas.Add($Prova) }
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $Pasta 'tarefas/prontas') -Filter '*.md' -ErrorAction SilentlyContinue) {
        $x = (LeTarefa $f.FullName).prova
        if ($x -and -not $provas.Contains($x) -and (Test-Path -LiteralPath (Join-Path $Pasta $x))) { [void]$provas.Add($x) }
    }
    foreach ($x in $provas) { $null = Passo $x @('--headless', '--path', $lio, '-s', ('res://' + ($x -replace '^lio/', ''))) 5 'TUDO OK' }
    if (-not $SoProvas -and $script:falhas -eq 0) {
        $null = Passo 'personagem e camera' @('--headless', '--fixed-fps', '60', '--path', $lio, 'res://scenes/environments/PatioTeste.tscn', '--', '--teste') 15 ''
        $null = Passo 'casa e historia' @('--headless', '--fixed-fps', '60', '--path', $lio, '--', '--teste') 25 ''
        $null = Passo 'campo de prova' @('--headless', '--fixed-fps', '60', '--path', $lio, '--', '--campo', '--teste') 15 'TUDO OK'
    }
    if ($Medir) {
        $fila = New-Object System.Threading.Mutex($false, 'LioPlacaDeVideo'); $minha = $false
        try {
            try { $minha = $fila.WaitOne([TimeSpan]::FromMinutes(90)) } catch [System.Threading.AbandonedMutexException] { $minha = $true }
            if ($minha) {
                $c = Roda $env:GODOT_CONSOLE @('--path', $lio, '--', '--mede') $lio $log 10
                $m = @([IO.File]::ReadAllLines($log) | Where-Object { $_ -match ' ms$|abriu em' })
                [void]$linhas.Add('')
                [void]$linhas.Add('Peso de cada lugar (meta: 16,6 ms; pior ponto 22 ms)')
                if ($m) { foreach ($l in $m) { [void]$linhas.Add("        $($l.Trim())") } } else { [void]$linhas.Add("        nao consegui medir (codigo $c)") }
            } else { [void]$linhas.Add('Placa ocupada: nao medi.') }
        } finally { if ($minha) { $fila.ReleaseMutex() }; $fila.Dispose() }
    }
} finally { Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue }
$tudo = ($linhas -join "`n") + "`n"
if ($Relatorio) { Escreve $Relatorio $tudo }
Write-Host $tudo
if ($script:falhas) { exit 1 }
exit 0
