# Fila da placa de video: espera a vez, roda o programa e devolve o codigo de saida dele.
# Uso: com_placa.ps1 <programa> <argumentos...>
if ($args.Count -lt 1) { Write-Host 'Uso: com_placa.ps1 <programa> <argumentos...>'; exit 2 }
$programa = [string]$args[0]
$resto = @()
if ($args.Count -gt 1) { $resto = @($args[1..($args.Count - 1)]) }
$fila = New-Object System.Threading.Mutex($false, 'LioPlacaDeVideo')
$minha = $false
$codigo = 1
try {
    try { $minha = $fila.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $minha = $true }
    if (-not $minha) {
        Write-Host 'Placa ocupada por outro agente. Esperando a vez...'
        try { $minha = $fila.WaitOne([TimeSpan]::FromHours(2)) } catch [System.Threading.AbandonedMutexException] { $minha = $true }
    }
    if (-not $minha) { Write-Host 'Esperei 2 horas e a placa nao liberou.'; exit 3 }
    & $programa @resto | Out-Host
    $codigo = $LASTEXITCODE
} finally {
    if ($minha) { $fila.ReleaseMutex() }
    $fila.Dispose()
}
exit $codigo
