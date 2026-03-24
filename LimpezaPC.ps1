# ============================================================
#  LimpezaPC.ps1 - Limpeza de Ficheiros Temporarios Windows
#  Executa como Administrador para melhores resultados
# ============================================================

#Requires -Version 5.0

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host ""
    Write-Host "  [AVISO] Execute este script como Administrador" -ForegroundColor Yellow
    Write-Host "  Algumas pastas nao poderao ser limpas sem permissoes elevadas." -ForegroundColor Yellow
    Write-Host ""
}

# ============================================================
# CONFIGURACAO
# ============================================================
$confirmarAntesDeDeletar = $true
$mostrarFicheirosDetalhados = $false
$logPath = "$env:USERPROFILE\Desktop\LimpezaPC_Log.txt"

# ============================================================
# FUNCOES AUXILIARES
# ============================================================

function Escrever-Titulo {
    param([string]$texto)
    Write-Host ""
    Write-Host "  ============================================" -ForegroundColor Cyan
    Write-Host "   $texto" -ForegroundColor Cyan
    Write-Host "  ============================================" -ForegroundColor Cyan
}

function Escrever-Secao {
    param([string]$texto)
    Write-Host ""
    Write-Host "  >> $texto" -ForegroundColor White
    Write-Host "  --------------------------------------------" -ForegroundColor DarkGray
}

function Obter-TamanhoLegivel {
    param([long]$bytes)
    if ($bytes -ge 1GB) { return "{0:N2} GB" -f ($bytes / 1GB) }
    elseif ($bytes -ge 1MB) { return "{0:N2} MB" -f ($bytes / 1MB) }
    elseif ($bytes -ge 1KB) { return "{0:N2} KB" -f ($bytes / 1KB) }
    else { return "$bytes Bytes" }
}

function Limpar-Pasta {
    param(
        [string]$caminho,
        [string]$descricao,
        [int]$diasMinimos = 0
    )

    if (-not (Test-Path $caminho)) {
        Write-Host "    [--] Pasta nao existe: $descricao" -ForegroundColor DarkGray
        return 0
    }

    try {
        if ($diasMinimos -gt 0) {
            $filtro = Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { -not $_.PSIsContainer -and $_.LastWriteTime -lt (Get-Date).AddDays(-$diasMinimos) }
        } else {
            $filtro = Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { -not $_.PSIsContainer }
        }

        $totalBytes = ($filtro | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        if (-not $totalBytes) { $totalBytes = 0 }
        $totalFicheiros = $filtro.Count

        if ($totalFicheiros -eq 0) {
            Write-Host "    [OK] $descricao - Ja esta limpa" -ForegroundColor Green
            return 0
        }

        $tamanho = Obter-TamanhoLegivel $totalBytes
        Write-Host "    [->] $descricao" -ForegroundColor Yellow
        Write-Host "         $totalFicheiros ficheiro(s) | $tamanho" -ForegroundColor DarkYellow

        $apagar = $true
        if ($confirmarAntesDeDeletar) {
            $resposta = Read-Host "         Apagar estes ficheiros? (S/N) [Enter = Sim]"
            if ($resposta -eq "N" -or $resposta -eq "n") {
                $apagar = $false
            }
        }

        if ($apagar) {
            $filtro | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
            Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.PSIsContainer } |
                Sort-Object FullName -Descending |
                Remove-Item -Force -Recurse -ErrorAction SilentlyContinue

            Write-Host "         [OK] $tamanho libertado!" -ForegroundColor Green
            return $totalBytes
        } else {
            Write-Host "         [--] Ignorado." -ForegroundColor DarkGray
            return 0
        }

    } catch {
        Write-Host "    [ERRO] $descricao - $($_.Exception.Message)" -ForegroundColor Red
        return 0
    }
}

# ============================================================
# INICIO
# ============================================================
Clear-Host

Write-Host ""
Write-Host "  ============================================" -ForegroundColor Cyan
Write-Host "   LIMPEZA DE FICHEIROS TEMPORARIOS WINDOWS" -ForegroundColor Cyan
Write-Host "   Iniciado: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')" -ForegroundColor Cyan
Write-Host "  ============================================" -ForegroundColor Cyan
Write-Host ""

$totalLivertado = 0
$log = @()
$log += "=== LimpezaPC.ps1 - $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss') ==="
$log += "Utilizador: $env:USERNAME | Maquina: $env:COMPUTERNAME"
$log += ""

# ============================================================
# 1. TEMP DO UTILIZADOR
# ============================================================
Escrever-Secao "Ficheiros Temporarios do Utilizador (%TEMP%)"
$totalLivertado += Limpar-Pasta -caminho $env:TEMP -descricao "Pasta TEMP do utilizador"

# ============================================================
# 2. TEMP DO SISTEMA
# ============================================================
Escrever-Secao "Ficheiros Temporarios do Sistema"
$totalLivertado += Limpar-Pasta -caminho "$env:SystemRoot\Temp" -descricao "Pasta TEMP do Windows"

# ============================================================
# 3. PREFETCH
# ============================================================
Escrever-Secao "Prefetch do Windows"
$totalLivertado += Limpar-Pasta -caminho "$env:SystemRoot\Prefetch" -descricao "Ficheiros Prefetch (mais de 30 dias)" -diasMinimos 30

# ============================================================
# 4. CACHE DE MINIATURAS
# ============================================================
Escrever-Secao "Cache de Miniaturas (Thumbnails)"
$totalLivertado += Limpar-Pasta -caminho "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" -descricao "Cache de Miniaturas do Explorer"

# ============================================================
# 5. WINDOWS UPDATE
# ============================================================
Escrever-Secao "Cache do Windows Update"
Write-Host "    [->] A parar servico Windows Update temporariamente..." -ForegroundColor Yellow
try {
    Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue | Out-Null
    $totalLivertado += Limpar-Pasta -caminho "$env:SystemRoot\SoftwareDistribution\Download" -descricao "Downloads do Windows Update"
    Start-Service -Name wuauserv -ErrorAction SilentlyContinue | Out-Null
    Write-Host "    [OK] Servico Windows Update reiniciado." -ForegroundColor Green
} catch {
    Write-Host "    [ERRO] Nao foi possivel gerir o servico Windows Update." -ForegroundColor Red
}

# ============================================================
# 6. LIXEIRA
# ============================================================
Escrever-Secao "Lixeira do Sistema"
Write-Host "    [->] A verificar Lixeira..." -ForegroundColor Yellow
try {
    $shell = New-Object -ComObject Shell.Application
    $lixeira = $shell.Namespace(0xA)
    $lixeiraItems = $lixeira.Items()
    $lixeiraSize = ($lixeiraItems | ForEach-Object { $_.Size } | Measure-Object -Sum).Sum
    if (-not $lixeiraSize) { $lixeiraSize = 0 }

    if ($lixeiraSize -gt 0) {
        Write-Host "         $(Obter-TamanhoLegivel $lixeiraSize) na Lixeira" -ForegroundColor DarkYellow
        $apagar = $true
        if ($confirmarAntesDeDeletar) {
            $resposta = Read-Host "         Esvaziar a Lixeira? (S/N) [Enter = Sim]"
            if ($resposta -eq "N" -or $resposta -eq "n") { $apagar = $false }
        }
        if ($apagar) {
            Clear-RecycleBin -Force -ErrorAction SilentlyContinue
            Write-Host "         [OK] Lixeira esvaziada!" -ForegroundColor Green
            $totalLivertado += $lixeiraSize
        }
    } else {
        Write-Host "    [OK] Lixeira ja esta vazia." -ForegroundColor Green
    }
} catch {
    Write-Host "    [ERRO] Nao foi possivel aceder a Lixeira." -ForegroundColor Red
}

# ============================================================
# 7. CACHE DOS BROWSERS (SEM historico)
# ============================================================
Escrever-Secao "Cache dos Navegadores Web (historico preservado)"

$totalLivertado += Limpar-Pasta `
    -caminho "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache" `
    -descricao "Cache Google Chrome"

$totalLivertado += Limpar-Pasta `
    -caminho "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Code Cache" `
    -descricao "Code Cache Google Chrome"

$totalLivertado += Limpar-Pasta `
    -caminho "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache" `
    -descricao "Cache Microsoft Edge"

$totalLivertado += Limpar-Pasta `
    -caminho "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache" `
    -descricao "Code Cache Microsoft Edge"

$firefoxProfiles = "$env:APPDATA\Mozilla\Firefox\Profiles"
if (Test-Path $firefoxProfiles) {
    Get-ChildItem -Path $firefoxProfiles -Directory | ForEach-Object {
        $totalLivertado += Limpar-Pasta `
            -caminho "$($_.FullName)\cache2" `
            -descricao "Cache Firefox ($($_.Name))"
    }
}

# ============================================================
# 8. LOGS DO WINDOWS
# ============================================================
Escrever-Secao "Ficheiros de Log do Sistema"
$totalLivertado += Limpar-Pasta -caminho "$env:SystemRoot\Logs" -descricao "Logs do Windows (mais de 30 dias)" -diasMinimos 30
$totalLivertado += Limpar-Pasta -caminho "$env:LOCALAPPDATA\Temp" -descricao "Temp local do utilizador"

# ============================================================
# 9. FICHEIROS .TMP E .BAK EM DOCUMENTOS
# ============================================================
Escrever-Secao "Ficheiros Temporarios em Documentos (.tmp, .bak)"
$docsPath = [Environment]::GetFolderPath("MyDocuments")
try {
    $tmpFiles = Get-ChildItem -Path $docsPath -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { -not $_.PSIsContainer -and ($_.Extension -eq ".tmp" -or $_.Extension -eq ".bak") -and $_.LastWriteTime -lt (Get-Date).AddDays(-7) }

    $tmpSize = ($tmpFiles | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    if (-not $tmpSize) { $tmpSize = 0 }

    if ($tmpFiles.Count -gt 0) {
        Write-Host "    [->] Ficheiros .tmp/.bak em Documentos (mais de 7 dias)" -ForegroundColor Yellow
        Write-Host "         $($tmpFiles.Count) ficheiro(s) | $(Obter-TamanhoLegivel $tmpSize)" -ForegroundColor DarkYellow
        $apagar = $true
        if ($confirmarAntesDeDeletar) {
            $resposta = Read-Host "         Apagar? (S/N) [Enter = Sim]"
            if ($resposta -eq "N" -or $resposta -eq "n") { $apagar = $false }
        }
        if ($apagar) {
            $tmpFiles | Remove-Item -Force -ErrorAction SilentlyContinue
            Write-Host "         [OK] $(Obter-TamanhoLegivel $tmpSize) libertado!" -ForegroundColor Green
            $totalLivertado += $tmpSize
        }
    } else {
        Write-Host "    [OK] Sem ficheiros .tmp/.bak para limpar." -ForegroundColor Green
    }
} catch {
    Write-Host "    [ERRO] Erro ao analisar Documentos." -ForegroundColor Red
}

# ============================================================
# 10. DISK CLEANUP NATIVO
# ============================================================
Escrever-Secao "Limpeza de Disco Nativa do Windows (Disk Cleanup)"
Write-Host "    [->] Deseja executar o Disk Cleanup do Windows?" -ForegroundColor Yellow
Write-Host "         Inclui ficheiros de sistema, atualizacoes antigas, etc." -ForegroundColor DarkGray
$resposta = Read-Host "         Executar Disk Cleanup? (S/N) [Enter = Nao]"
if ($resposta -eq "S" -or $resposta -eq "s") {
    Write-Host "         A executar Disk Cleanup..." -ForegroundColor Cyan
    $sageset = 64
    $regPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches"
    $categorias = @(
        "Active Setup Temp Folders","Downloaded Program Files","Internet Cache Files",
        "Memory Dump Files","Old ChkDsk Files","Recycle Bin",
        "Setup Log Files","Temporary Files","Temporary Setup Files","Update Cleanup"
    )
    foreach ($cat in $categorias) {
        $catPath = "$regPath\$cat"
        if (Test-Path $catPath) {
            try { Set-ItemProperty -Path $catPath -Name "StateFlags$sageset" -Value 2 -ErrorAction SilentlyContinue } catch {}
        }
    }
    Start-Process -FilePath "cleanmgr.exe" -ArgumentList "/sagerun:$sageset" -Wait -ErrorAction SilentlyContinue
    Write-Host "         [OK] Disk Cleanup concluido!" -ForegroundColor Green
} else {
    Write-Host "         [--] Disk Cleanup ignorado." -ForegroundColor DarkGray
}

# ============================================================
# RELATORIO FINAL
# ============================================================
Escrever-Titulo "RELATORIO FINAL"

$tamanhoTotal = Obter-TamanhoLegivel $totalLivertado

Write-Host ""
Write-Host "  +--------------------------------------------+" -ForegroundColor Green
Write-Host "  |                                            |" -ForegroundColor Green
Write-Host ("  |  Espaco Libertado Total: {0,-18}|" -f $tamanhoTotal) -ForegroundColor Green
Write-Host "  |                                            |" -ForegroundColor Green
Write-Host "  +--------------------------------------------+" -ForegroundColor Green
Write-Host ""
Write-Host "  Concluido: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')" -ForegroundColor DarkGray

$log += "Espaco Total Libertado: $tamanhoTotal"
$log += "Concluido: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')"
$log | Out-File -FilePath $logPath -Encoding UTF8 -ErrorAction SilentlyContinue

if (Test-Path $logPath) {
    Write-Host "  Log guardado em: $logPath" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "  Recomendacao: Reinicie o PC para aplicar todas as alteracoes." -ForegroundColor DarkCyan
Write-Host ""

$restart = Read-Host "  Reiniciar o PC agora? (S/N) [Enter = Nao]"
if ($restart -eq "S" -or $restart -eq "s") {
    Write-Host "  A reiniciar em 10 segundos... (Ctrl+C para cancelar)" -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    Restart-Computer -Force
}
