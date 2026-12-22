# Pecas usadas por conferir.ps1 e trabalhador.ps1.
$script:NoWindows = ($env:OS -eq 'Windows_NT')

# Roda um programa com limite de tempo. Devolve o codigo de saida (124 = passou do tempo) e guarda tudo o que ele escreveu em $Saida.
function Roda($programa, [string[]]$argumentos, $pasta, $saida, $minutos) {
    $linha = ($argumentos | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } }) -join ' '
    $err = "$saida.err"
    # Entrada vazia: sem isto, um programa que le a entrada poderia esperar para sempre.
    $vazio = "$saida.vazio"; [IO.File]::WriteAllText($vazio, '')
    $p = Start-Process -RedirectStandardInput $vazio -FilePath $programa -ArgumentList $linha -WorkingDirectory $pasta -PassThru -NoNewWindow -RedirectStandardOutput $saida -RedirectStandardError $err
    $null = $p.Handle
    try { $p.PriorityClass = 'BelowNormal' } catch { }
    $codigo = 124
    if ($p.WaitForExit([int]($minutos * 60000))) { $p.WaitForExit(); $codigo = $p.ExitCode }
    elseif ($script:NoWindows) { & taskkill.exe /PID $p.Id /T /F | Out-Null }
    else { $p.Kill($true) }
    if (Test-Path -LiteralPath $err) {
        Start-Sleep -Milliseconds 300
        $t = [IO.File]::ReadAllText($err)
        if ($t) { [IO.File]::AppendAllText($saida, $t) }
        Remove-Item -LiteralPath $err -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -LiteralPath $vazio -Force -ErrorAction SilentlyContinue
    return $codigo
}

# Le o cabecalho (--- ... ---) de uma tarefa.
function LeTarefa($arquivo) {
    $t = [IO.File]::ReadAllText($arquivo) -replace "`r", ''
    $d = @{ titulo = [IO.Path]::GetFileNameWithoutExtension($arquivo); arquivos = @(); prova = ''; corpo = $t }
    if ($t -match '(?s)^\uFEFF?---\n(.*?)\n---\n(.*)$') {
        $d.corpo = $Matches[2]
        foreach ($l in $Matches[1] -split "`n") {
            if ($l -match '^(\w+):\s*(.*)$') {
                $k = $Matches[1]; $v = $Matches[2].Trim()
                if ($k -eq 'arquivos') { $d.arquivos = @($v -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } else { $d[$k] = $v }
            }
        }
    }
    return $d
}

function Escreve($arquivo, $texto) { [IO.File]::WriteAllText($arquivo, $texto, (New-Object System.Text.UTF8Encoding($false))) }
function Acrescenta($arquivo, $texto) { [IO.File]::AppendAllText($arquivo, $texto, (New-Object System.Text.UTF8Encoding($false))) }
