# Prepara o PC de casa para a equipe do Lio: ferramentas abertas, pecas CC0 e uma pasta de trabalho por agente.
# Tudo e portatil, dentro da pasta do jogo: nao pede administrador e nao mexe no que ja esta instalado.
# Pode rodar de novo: pula o que ja esta pronto.
#   powershell -ExecutionPolicy Bypass -File preparar_pc.ps1 [-Raiz "D:\Jogo Mago"] [-SemImportar] [-SoFerramentas] [-AoLigar]
param(
    [string]$Raiz = 'D:\Jogo Mago',
    [string]$RamoJogo = 'claude/project-thread-7kzhe8',
    [string]$RamoAgentes = 'claude/project-thread-youvqw',
    [switch]$SemImportar,
    [switch]$SoFerramentas,
    [switch]$AoLigar        # abre o trabalhador sozinho quando o Windows inicia
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Repo = Join-Path $Raiz 'EcoDoGrimorio'
$Ferr = Join-Path $Raiz 'Ferramentas'
$Acervo = Join-Path $Ferr 'acervo'
$Compl = Join-Path $Ferr 'complementos'
$Agentes = Join-Path $Raiz 'agentes'
$Tmp = Join-Path $Ferr '_baixando'
$Resumo = New-Object System.Collections.ArrayList
$Curl = 'curl.exe'; if (-not (Get-Command $Curl -ErrorAction SilentlyContinue)) { $Curl = 'curl' }

function Diz($t) { Write-Host $t }
function Anota($nome, $estado) { [void]$Resumo.Add(('{0,-24} {1}' -f $nome, $estado)); Diz "  $nome - $estado" }

function Baixa($url, $arquivo, $sha) {
    & $Curl -fL --retry 4 --retry-delay 5 -sS -o $arquivo $url
    if ($LASTEXITCODE -ne 0) { throw "nao consegui baixar $url" }
    if ($sha) {
        $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $arquivo).Hash
        if ($h -ne $sha) { Remove-Item -LiteralPath $arquivo; throw 'o arquivo baixado nao confere com o esperado' }
    }
}

# Baixa um zip e poe o conteudo em $destino. $prova e o arquivo que mostra que ja esta pronto.
# $dentro: pasta de dentro do zip que interessa ('*' = a unica pasta do topo; '' = tudo).
function Pega($nome, $url, $sha, $destino, $prova, $dentro) {
    try {
        if (Test-Path -LiteralPath (Join-Path $destino $prova)) { Anota $nome 'ja estava pronto'; return }
        Diz "Baixando $nome..."
        New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
        $id = [guid]::NewGuid().ToString('N')
        $zip = Join-Path $Tmp "$id.zip"; $aberto = Join-Path $Tmp $id
        Baixa $url $zip $sha
        Expand-Archive -LiteralPath $zip -DestinationPath $aberto -Force
        $origem = $aberto
        if ($dentro) {
            $partes = $dentro -split '/'
            foreach ($p in $partes) {
                if ($p -eq '*') { $origem = (Get-ChildItem -LiteralPath $origem -Directory | Select-Object -First 1).FullName }
                else { $origem = Join-Path $origem $p }
            }
        }
        New-Item -ItemType Directory -Force -Path $destino | Out-Null
        Get-ChildItem -LiteralPath $origem -Force | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $destino -Recurse -Force }
        Remove-Item -LiteralPath $zip -Force
        Remove-Item -LiteralPath $aberto -Recurse -Force
        if (-not (Test-Path -LiteralPath (Join-Path $destino $prova))) { throw "faltou $prova depois de abrir" }
        Anota $nome 'pronto'
    } catch { Anota $nome "FALHOU: $($_.Exception.Message)" }
}

function Acha($caminhos) { foreach ($c in $caminhos) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }; return $null }

if (-not (Test-Path -LiteralPath $Raiz)) { throw "Nao achei a pasta $Raiz" }
New-Item -ItemType Directory -Force -Path $Ferr, $Acervo, $Compl, $Agentes | Out-Null
$livre = [math]::Round((New-Object System.IO.DriveInfo((Resolve-Path -LiteralPath $Raiz).Path)).AvailableFreeSpace / 1GB)
Diz "Espaco livre: $livre GB"
if ($livre -lt 20) { throw 'Preciso de uns 20 GB livres no disco.' }

Diz ''; Diz '== Programas =='
$gh = 'https://github.com'
$godotPasta = Join-Path $Raiz 'Godot'
$godot = Acha @((Join-Path $godotPasta 'Godot_v4.8-stable_win64.exe'))
if (-not $godot) {
    $solto = Get-ChildItem -LiteralPath $Raiz -Recurse -Depth 3 -Filter 'Godot_v4.8-stable_win64.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($solto) { $godot = $solto.FullName }
}
if ($godot) { Anota 'Godot 4.8' 'ja estava pronto' }
else {
    Pega 'Godot 4.8' "$gh/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip" 'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001' $godotPasta 'Godot_v4.8-stable_win64.exe' ''
    $godot = Join-Path $godotPasta 'Godot_v4.8-stable_win64.exe'
}
$godotConsole = Join-Path (Split-Path $godot) 'Godot_v4.8-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $godotConsole)) { $godotConsole = $godot }

$blenderPasta = Join-Path $Ferr 'blender'
$pf = $env:ProgramFiles
$blender = Acha @("$pf\Blender Foundation\Blender 5.3\blender.exe", "$pf\Blender Foundation\Blender 5.2\blender.exe", (Join-Path $blenderPasta 'blender.exe'))
if ($blender) { Anota 'Blender' 'ja estava pronto' }
else {
    $sha = $null
    try {
        $lista = Join-Path $Ferr 'blender.sha256'
        Baixa 'https://download.blender.org/release/Blender5.3/blender-5.3.0.sha256' $lista $null
        $linha = Get-Content -LiteralPath $lista | Where-Object { $_ -match 'windows-x64\.zip' } | Select-Object -First 1
        $sha = ($linha -split '\s+')[0]
        Remove-Item -LiteralPath $lista
    } catch { $sha = $null }
    if ($sha) { Pega 'Blender 5.3' 'https://download.blender.org/release/Blender5.3/blender-5.3.0-windows-x64.zip' $sha $blenderPasta 'blender.exe' '*' }
    else { Anota 'Blender 5.3' 'FALHOU: nao consegui a lista de conferencia no site do Blender' }
    $blender = Join-Path $blenderPasta 'blender.exe'
}

Pega 'EffectCraft 0.26' "$gh/storytold/effectcraft/releases/download/v0.26.0/effectcraft-0.26.0-windows-x64-portable.zip" 'f644a1b66f91051e338f01370fb05932f6115dbfefb197f82d8fa6afa5bea20d' (Join-Path $Ferr 'effectcraft') 'effectcraft-cli.exe' '*'
Pega 'FFmpeg 9.1' "$gh/GyanD/codexffmpeg/releases/download/9.1/ffmpeg-9.1-essentials_build.zip" 'b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd' (Join-Path $Ferr 'ffmpeg') 'bin/ffmpeg.exe' '*'
Pega 'Material Maker 1.8' "$gh/RodZill4/material-maker/releases/download/1.8/material_maker_1_8_windows.zip" '4dc604a09b8f2143f429aaba42e0829a83137c4e8b0d91b79d610c542c5ee9ff' (Join-Path $Ferr 'material_maker') 'material_maker.exe' '*'

# OpenCode: o programa que faz os modelos gratuitos trabalharem nas tarefas da fila.
try {
    $oc = Join-Path $Ferr 'opencode'
    if (Test-Path -LiteralPath (Join-Path $oc 'opencode.exe')) { Anota 'OpenCode 1.19.6' 'ja estava pronto' }
    else {
        Diz 'Baixando OpenCode 1.19.6...'
        New-Item -ItemType Directory -Force -Path $Tmp, $oc | Out-Null
        $tgz = Join-Path $Tmp 'opencode.tgz'
        Baixa 'https://registry.npmjs.org/opencode-windows-x64/-/opencode-windows-x64-1.19.6.tgz' $tgz '193569560a6e3fbb2977737ac3a7b7a05b7f262dec9bef29974967ffdacb1d7a'
        $tar = "$env:SystemRoot\System32\tar.exe"; if (-not (Test-Path -LiteralPath $tar)) { $tar = 'tar' }
        & $tar -xzf $tgz -C $Tmp package/bin/opencode.exe
        if ($LASTEXITCODE -ne 0) { throw 'nao consegui abrir o pacote' }
        Move-Item -LiteralPath (Join-Path $Tmp 'package/bin/opencode.exe') -Destination $oc -Force
        Remove-Item -LiteralPath $tgz -Force
        Remove-Item -LiteralPath (Join-Path $Tmp 'package') -Recurse -Force
        Anota 'OpenCode 1.19.6' 'pronto'
    }
} catch { Anota 'OpenCode 1.19.6' "FALHOU: $($_.Exception.Message)" }

Diz ''; Diz '== Complementos do Godot (ficam guardados; entram no jogo so quando um agente precisar) =='
Pega 'Terrain3D 1.1.0' "$gh/TokisanGames/Terrain3D/releases/download/v1.1.0-stable/Terrain3D_v1.1.0-stable.zip" '51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243' (Join-Path $Compl 'terrain_3d') 'plugin.cfg' 'addons/terrain_3d'
Pega 'LimboAI 1.9.0' "$gh/limbonaut/limboai/releases/download/v1.9.0/limboai%2Bv1.9.0.gdextension-4.8.zip" 'c518d61e2d9e4e8a1224eb2f92181af6ad3f4f407948db5b584e9c1cc435da53' (Join-Path $Compl 'limboai') 'bin/limboai.gdextension' 'addons/limboai'
Pega 'ProtonScatter' 'https://codeload.github.com/HungryProton/scatter/zip/7198cc00078ebde61307578137c3f35223c6e438' $null (Join-Path $Compl 'proton_scatter') 'plugin.cfg' '*/addons/proton_scatter'
Pega 'Phantom Camera 0.9.4.2' 'https://codeload.github.com/ramokz/phantom-camera/zip/refs/tags/v0.9.4.2' $null (Join-Path $Compl 'phantom_camera') 'plugin.cfg' '*/addons/phantom_camera'

Diz ''; Diz '== Pecas CC0 =='
Pega 'Texturas de particulas' 'https://codeload.github.com/RPicster/Godot-particle-and-vfx-textures/zip/refs/heads/main' $null (Join-Path $Acervo 'particulas') 'LICENSE' '*'
Pega 'Animacoes Mesh2Motion' 'https://codeload.github.com/Mesh2Motion/mesh2motion-app/zip/342da14' $null (Join-Path $Acervo 'mesh2motion') 'fox/skeleton.glb' '*/static/assets'

# Caminhos para os agentes (PowerShell e Git Bash)
$dirs = @((Join-Path $Ferr 'ffmpeg\bin'), (Join-Path $Ferr 'effectcraft'))
$vars = [ordered]@{ GODOT = $godot; GODOT_CONSOLE = $godotConsole; BLENDER = $blender; EFFECTCRAFT = (Join-Path $Ferr 'effectcraft\effectcraft-cli.exe'); FFMPEG = (Join-Path $Ferr 'ffmpeg\bin\ffmpeg.exe'); OPENCODE = (Join-Path $Ferr 'opencode\opencode.exe'); LIO_POLYHAVEN = (Join-Path $Acervo 'polyhaven'); LIO_COMPLEMENTOS = $Compl; LIO_ACERVO = $Acervo }
$ps = @('# Feito por preparar_pc.ps1. Uso: . "<este arquivo>"'); $sh = @('# Feito por preparar_pc.ps1. Uso: source "<este arquivo>"')
foreach ($k in $vars.Keys) { $v = $vars[$k]; $ps += "`$env:$k = '$($v -replace "'", "''")'"; $sh += "export $k='$($v -replace '\\', '/')'" }
$ps += "`$env:PATH = '$($dirs -join ';');' + `$env:PATH"
$sh += 'export PATH="$(dirname "$(cygpath -u "$FFMPEG")"):$(dirname "$(cygpath -u "$EFFECTCRAFT")"):$PATH"'
$semBom = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText((Join-Path $Ferr 'ambiente.ps1'), ($ps -join "`r`n") + "`r`n", (New-Object System.Text.UTF8Encoding($true)))
[IO.File]::WriteAllText((Join-Path $Ferr 'ambiente.sh'), ($sh -join "`n") + "`n", $semBom)
New-Item -ItemType Directory -Force -Path $vars.LIO_POLYHAVEN | Out-Null

if (-not $SoFerramentas) {
    Diz ''; Diz '== Pastas dos agentes =='
    # O git escreve avisos na saida de erro; so o codigo de saida diz se falhou.
    $ErrorActionPreference = 'Continue'
    function RodaGit { & git -C $script:Onde @args | Out-Host; if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') falhou em $script:Onde" } }
    function Existe($ref) { & git -C $Repo rev-parse --verify --quiet $ref | Out-Null; return ($LASTEXITCODE -eq 0) }
    $script:Onde = $Repo
    RodaGit fetch origin --prune
    $equipe = Join-Path $Agentes 'equipe'
    if (Test-Path -LiteralPath (Join-Path $equipe '.git')) { Anota 'equipe' 'ja estava pronto' }
    else {
        if (Existe 'refs/heads/lio/equipe') { RodaGit worktree add $equipe lio/equipe }
        elseif (Existe 'refs/remotes/origin/lio/equipe') { RodaGit worktree add -b lio/equipe $equipe origin/lio/equipe }
        else {
            # Parte do ramo dos agentes, que traz o .gitattributes, e junta o jogo mais novo.
            RodaGit worktree add --no-track -b lio/equipe $equipe "origin/$RamoAgentes"
            $script:Onde = $equipe
            RodaGit merge --no-edit "origin/$RamoJogo"
        }
        Anota 'equipe' 'pronto'
    }
    foreach ($n in 'cenario', 'combate', 'criaturas', 'historia', 'operario') {
        $pasta = Join-Path $Agentes $n
        if (Test-Path -LiteralPath (Join-Path $pasta '.git')) { Anota $n 'ja estava pronto'; continue }
        $script:Onde = $Repo
        if (Existe "refs/heads/lio/$n") { RodaGit worktree add $pasta "lio/$n" }
        elseif (Existe "refs/remotes/origin/lio/$n") { RodaGit worktree add -b "lio/$n" $pasta "origin/lio/$n" }
        else { RodaGit worktree add --no-track -b "lio/$n" $pasta lio/equipe }
        Anota $n 'pronto'
    }
    $ErrorActionPreference = 'Stop'

    # As conversas abrem em $Raiz: copia as definicoes para la, para os agentes aparecerem pelo nome.
    $def = Join-Path $Raiz '.claude\agents'
    New-Item -ItemType Directory -Force -Path $def | Out-Null
    Copy-Item -Path (Join-Path $equipe '.claude/agents/*.md') -Destination $def -Force
    Anota 'Definicoes dos agentes' 'pronto'

    if (-not $SemImportar) {
        Diz ''; Diz '== Primeira abertura do Godot em cada pasta (uns minutos cada) =='
        foreach ($n in 'equipe', 'cenario', 'combate', 'criaturas', 'historia', 'operario') {
            $lio = Join-Path (Join-Path $Agentes $n) 'lio'
            if (Test-Path -Path (Join-Path $lio '.godot/imported/caminhante.glb-*.scn')) { Anota "Godot em $n" 'ja estava pronto'; continue }
            Diz "Importando $n..."
            $p = Start-Process -FilePath $godotConsole -ArgumentList '--headless', '--path', "`"$lio`"", '--import' -NoNewWindow -PassThru -Wait
            if (Test-Path -Path (Join-Path $lio '.godot/imported/caminhante.glb-*.scn')) { Anota "Godot em $n" 'pronto' } else { Anota "Godot em $n" "FALHOU: codigo $($p.ExitCode)" }
        }
    }
}

if ($AoLigar) {
    # Um atalho na pasta Inicializar do usuario. Para desfazer, apague o atalho.
    try {
        $w = New-Object -ComObject WScript.Shell
        $a = $w.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'Trabalhador do Lio.lnk'))
        $a.TargetPath = Join-Path $Agentes 'operario\ferramentas\agentes\ligar_trabalhador.cmd'
        $a.WorkingDirectory = Join-Path $Agentes 'operario'
        $a.WindowStyle = 7
        $a.Save()
        Anota 'Abrir com o Windows' 'pronto'
    } catch { Anota 'Abrir com o Windows' "FALHOU: $($_.Exception.Message)" }
}

Diz ''; Diz '== Resumo =='
$Resumo | ForEach-Object { Diz $_ }
if ($Resumo -match 'FALHOU') { exit 1 }
exit 0
