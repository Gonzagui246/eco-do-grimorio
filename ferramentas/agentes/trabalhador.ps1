# Trabalhador do Lio: pega uma tarefa da fila, manda um modelo gratuito fazer (OpenCode), confere sem IA e guarda.
# Trabalha em agentes\operario, no ramo lio/operario. Nunca toca na copia que o Guilherme joga, nem em main.
#   trabalhador.ps1 [-UmaVez] [-SemEnviar]
param(
    [string]$Pasta,
    [string[]]$Modelos = @('opencode/deepseek-v4.1-flash-free', 'opencode/hy4-flash-free'),
    [string[]]$Fontes = @('lio/equipe', 'claude/project-thread-youvqw'),
    [int]$Tentativas = 3,
    [int]$MinutosPorTentativa = 30,
    [switch]$UmaVez,
    [switch]$SemEnviar
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'comum.ps1')
if (-not $Pasta) { $Pasta = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path }
$ambiente = Join-Path $Pasta '../../Ferramentas/ambiente.ps1'
if (Test-Path -LiteralPath $ambiente) { . $ambiente }
if (-not $env:OPENCODE) { throw 'Falta o OpenCode: rode preparar_pc.ps1 antes.' }
$Tar = Join-Path $Pasta 'tarefas'
$Log = Join-Path ([IO.Path]::GetTempPath()) 'lio_operario.txt'
$Conf = Join-Path ([IO.Path]::GetTempPath()) 'lio_conferir.txt'
$PsExe = (Get-Process -Id $PID).Path
$descanso = @{}
# Um .gd do operario nao pode mexer no computador. E um filtro simples, por cima das travas do OpenCode.
$Proibido = 'OS\.(execute|create_process|create_instance|shell_open|shell_show|kill|move_to_trash|set_environment)|\b(DirAccess|FileAccess|HTTPRequest|HTTPClient|StreamPeer\w*|PacketPeer\w*|TCPServer|UDPServer|WebSocket\w*|JavaScriptBridge|GDExtension\w*|Expression|ClassDB)\b|Engine\.get_singleton|^\s*@tool|script/source|source_code'

$trava = New-Object System.Threading.Mutex($false, 'LioTrabalhador')
$minha = $false
try { $minha = $trava.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $minha = $true }
if (-not $minha) { Write-Host 'O trabalhador ja esta ligado em outra janela.'; exit 0 }

function Diz($t) { Write-Host ('{0:HH:mm}  {1}' -f (Get-Date), $t) }
function G {
    $ErrorActionPreference = 'Continue'
    $r = & git -C $Pasta -c core.quotepath=false @args
    $script:GitOk = ($LASTEXITCODE -eq 0)
    return $r
}
function Limpa { $null = G reset --hard -q; $null = G clean -fdq }
function Envia { if (-not $SemEnviar) { $null = G push -q origin HEAD:lio/operario; if (-not $script:GitOk) { Diz 'Sem envio agora (internet ou GitHub). Tento na proxima.' } } }
# Ignora o que o proprio Godot cria ao importar (.uid e .import novos).
function Mudados { @(G status --porcelain -uall | Where-Object { $_ -notmatch '^\?\? .*\.(uid|import)"?$' } | ForEach-Object { $_.Substring(3).Trim('"') }) }
function Permitido($arq, $lista) {
    foreach ($p in $lista) { if ($arq -like $p -or $arq -like "$p.uid") { return $true } }
    return $false
}
function Jogando { $script:NoWindows -and @(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'Lio*' }).Count -gt 0 }
function EsperaJogo { if (Jogando) { Diz 'O jogo esta aberto. Espero fechar para testar.'; while (Jogando) { Start-Sleep 60 } } }
function Confere([string[]]$extra) {
    EsperaJogo
    $a = @('-NoProfile'); if ($script:NoWindows) { $a += '-ExecutionPolicy', 'Bypass' }
    $a += '-File', (Join-Path $Pasta 'ferramentas/agentes/conferir.ps1'), '-Pasta', $Pasta, '-Relatorio', $Conf
    Remove-Item -LiteralPath $Conf -Force -ErrorAction SilentlyContinue
    $c = Roda $PsExe ($a + $extra) $Pasta $Log 180
    if (-not (Test-Path -LiteralPath $Conf)) { Escreve $Conf ("FALHOU  o programa de testes parou`n" + [IO.File]::ReadAllText($Log)) }
    return $c
}

# Devolve o modelo descansado, ou $null se todos chegaram no limite gratuito.
function Modelo { foreach ($m in $Modelos) { if (-not $descanso[$m] -or $descanso[$m] -lt (Get-Date)) { return $m } }; return $null }

function Faz($arquivo) {
    $nome = [IO.Path]::GetFileName($arquivo)
    $t = LeTarefa $arquivo
    Diz "Tarefa: $($t.titulo)"
    $erro = ''; $modelo = ''
    if (-not $t.arquivos.Count) { $erro = 'A tarefa nao diz quais arquivos podem mudar.' }
    if ($t.prova -and (Permitido $t.prova $t.arquivos)) { $erro = 'A prova esta na lista de arquivos que podem mudar.' }
    $feito = $false; $n = 0
    if (-not $erro) {
        Limpa
        while ($n -lt $Tentativas -and -not $feito) {
            $modelo = Modelo
            if (-not $modelo) {
                if ($UmaVez) { Limpa; Diz 'Modelos gratuitos no limite.'; return $false }
                Diz 'Modelos gratuitos no limite. Volto em 30 minutos.'; Start-Sleep 1800; continue
            }
            $pedido = "Tarefa: $($t.titulo)`n`narquivos: $($t.arquivos -join ', ')`nprova: $($t.prova)`n`n$($t.corpo)"
            if ($erro) { $pedido += "`n`nA tentativa anterior nao passou. O que deu errado:`n`n$erro" }
            Escreve (Join-Path $Tar '_agora.md') $pedido
            Diz "  tentativa $($n + 1) com $modelo"
            $c = Roda $env:OPENCODE @('run', '--pure', '--agent', 'operario', '--model', $modelo, '--dir', $Pasta, 'Leia o arquivo tarefas/_agora.md e faca a tarefa inteira.') $Pasta $Log $MinutosPorTentativa
            $dito = [IO.File]::ReadAllText($Log)
            $mudou = @(Mudados)
            if (-not $mudou.Count) {
                if ($c -notin 0, 124 -or $dito -match '(?i)rate.?limit|quota|usage.?limit|\b429\b|too many requests|limit (reached|exceeded)|model.*not found|unauthorized|ENOTFOUND|ECONNREFUSED|fetch failed|unable to connect') { $descanso[$modelo] = (Get-Date).AddMinutes(60); Diz '  modelo no limite ou fora do ar'; continue }
                $n++; $erro = "Nenhum arquivo mudou (codigo $c)."; continue
            }
            $n++
            $fora = @($mudou | Where-Object { -not (Permitido $_ $t.arquivos) })
            if ($fora.Count) { $erro = "Arquivos fora da lista foram mudados: $($fora -join ', '). Tudo foi desfeito; comece de novo."; Limpa; continue }
            $feio = @()
            foreach ($m in $mudou) {
                $cam = Join-Path $Pasta $m
                if (Test-Path -LiteralPath $cam -PathType Leaf) { foreach ($l in @(Select-String -LiteralPath $cam -Pattern $Proibido)) { $feio += "${m}:$($l.LineNumber): $($l.Line.Trim())" } }
                else { $feio += "$m foi apagado" }
            }
            if ($feio.Count) { $erro = "Isto nao e permitido:`n$($feio -join "`n")`nTudo foi desfeito; comece de novo."; Limpa; continue }
            $extra = @(); if ($t.prova) { $extra += '-Prova', $t.prova }
            $c = Confere $extra
            if ($c -eq 0) { $feito = $true } else { $erro = [IO.File]::ReadAllText($Conf); Diz '  nao passou nos testes' }
        }
    }
    $destino = 'travadas'
    if ($feito) {
        foreach ($m in @(Mudados)) {
            if (Permitido $m $t.arquivos) { $null = G add -- $m; if (Test-Path -LiteralPath (Join-Path $Pasta "$m.uid")) { $null = G add -- "$m.uid" } }
        }
        $null = G checkout -q -- .   # sobras da importacao; o que passou ja esta no indice
        $destino = 'prontas'
    } else { Limpa }
    $null = G mv "tarefas/fila/$nome" "tarefas/$destino/$nome"
    if (-not $feito) {
        Acrescenta (Join-Path $Tar "$destino/$nome") "`n`n## Por que travou`n`n``````text`n$erro`n``````"
    }
    Acrescenta (Join-Path $Tar 'relatorio.md') ('- {0:dd/MM HH:mm} | {1} | {2} | {3} tentativa(s) | {4}{5}' -f (Get-Date), $destino.TrimEnd('s'), $t.titulo, $n, $modelo, "`n")
    $null = G add -- tarefas
    $null = G commit -q -m "Operario: $($t.titulo) ($($destino.TrimEnd('s')))"
    if (-not $script:GitOk) { throw 'O git nao aceitou o commit.' }
    Envia
    Diz "  $($destino.TrimEnd('s'))"
    return $true
}

function Atualiza {
    Limpa
    $null = G fetch -q origin
    foreach ($f in $Fontes) {
        $null = G rev-parse --verify --quiet "refs/remotes/origin/$f"
        if (-not $script:GitOk) { continue }
        $null = G merge -q --no-edit "origin/$f"
        if (-not $script:GitOk) { $null = G merge --abort; Diz "Conflito ao juntar $f. Fica para o Claude resolver."; Acrescenta (Join-Path $Pasta '../operario_avisos.txt') ("{0:dd/MM HH:mm} conflito ao juntar {1}`n" -f (Get-Date), $f) }
    }
}

# Sem uma base que passa nos testes, toda tarefa pareceria errada.
$script:baseVista = ''
function BaseBoa {
    $v = [string](G rev-parse HEAD)
    if ($v -eq $script:baseVista) { return $true }
    Diz 'Conferindo se o jogo esta inteiro antes de comecar'
    $c = Confere @()
    Limpa
    if ($c -eq 0) {
        if (Test-Path -LiteralPath (Join-Path $Tar 'base_quebrada.md')) { $null = G rm -q tarefas/base_quebrada.md; $null = G commit -q -m 'Base consertada'; $v = [string](G rev-parse HEAD) }
        $script:baseVista = $v
        return $true
    }
    Diz 'O jogo ja chega com falhas. Nao mexo na fila ate o Claude consertar.'
    $texto = "# O jogo chegou com falhas`n`n``````text`n$([IO.File]::ReadAllText($Conf))``````"
    $arq = Join-Path $Tar 'base_quebrada.md'
    if (-not (Test-Path -LiteralPath $arq) -or [IO.File]::ReadAllText($arq).Trim() -ne $texto.Trim()) {
        Escreve $arq "$texto`n"
        $null = G add -- tarefas/base_quebrada.md
        $null = G commit -q -m 'Base com falhas: a fila espera'
        Envia
    }
    return $false
}

# Blender ou Godot abertos, ou a placa trabalhando: pode ser o Guilherme jogando ou a luz sendo calculada.
function PlacaLivre {
    if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(blender|godot)' }) { return $false }
    if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { return $true }
    for ($i = 0; $i -lt 5; $i++) {
        $uso = @(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits)[0]
        if ("$uso" -match '^\s*(\d+)' -and [int]$Matches[1] -gt 30) { return $false }
        Start-Sleep 2
    }
    return $true
}

# Testes e FPS da versao da equipe, uma vez por versao.
function Saude {
    $v = [string](G rev-parse --short 'origin/lio/equipe')
    if (-not $script:GitOk) { return }
    $arq = Join-Path $Tar 'saude.md'
    if ((Test-Path -LiteralPath $arq) -and [IO.File]::ReadAllText($arq).Contains("equipe $v")) { return }
    if (-not (PlacaLivre)) { Diz 'Placa em uso: meco o FPS outra hora.'; return }
    Diz "Testando e medindo a versao $v"
    $c = Confere @('-Medir')
    Limpa
    Escreve $arq ("# Saude da versao`n`nequipe $v, {0:dd/MM HH:mm}: {1}`n`n``````text`n{2}``````{3}" -f (Get-Date), $(if ($c -eq 0) { 'passou' } else { 'COM FALHAS' }), [IO.File]::ReadAllText($Conf), "`n")
    $null = G add -- tarefas/saude.md
    $null = G commit -q -m "Saude da versao $v"
    Envia
}

try {
    $ramo = [string](G rev-parse --abbrev-ref HEAD)
    if ($ramo -ne 'lio/operario') { throw "Esta pasta esta no ramo '$ramo'. O trabalhador so roda no lio/operario." }
    Diz 'Trabalhador ligado. Para parar: parar_trabalhador.cmd'
    while ($true) {
        if (Test-Path -LiteralPath (Join-Path $Tar 'parar.txt')) { Remove-Item -LiteralPath (Join-Path $Tar 'parar.txt'); Diz 'Parado a pedido.'; break }
        Atualiza
        $prox = Get-ChildItem -LiteralPath (Join-Path $Tar 'fila') -Filter '*.md' -ErrorAction SilentlyContinue | Sort-Object Name |
            Where-Object { -not (Test-Path -LiteralPath (Join-Path $Tar "prontas/$($_.Name)")) -and -not (Test-Path -LiteralPath (Join-Path $Tar "travadas/$($_.Name)")) } | Select-Object -First 1
        if ($prox) {
            if (-not (BaseBoa)) { if ($UmaVez) { break }; Start-Sleep 1800; continue }
            $r = Faz $prox.FullName
            $script:baseVista = [string](G rev-parse HEAD)
            if ($UmaVez) { break }
            continue
        }
        Saude
        if ($UmaVez) { break }
        Diz 'Fila vazia. Olho de novo em 15 minutos.'
        for ($i = 0; $i -lt 30 -and -not (Test-Path -LiteralPath (Join-Path $Tar 'parar.txt')); $i++) { Start-Sleep 30 }
    }
} finally { $trava.ReleaseMutex(); $trava.Dispose() }
