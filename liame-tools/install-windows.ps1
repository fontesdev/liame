# Liame - instalador para Windows
# Uso: botao direito > "Executar com o PowerShell" (pede admin sozinho), ou:
#   powershell -ExecutionPolicy Bypass -File install-windows.ps1 [-Setup caminho\liame-setup.exe] [-Password "xxx"]
param(
    [string]$Setup = "",
    [string]$Password = ""
)

$ErrorActionPreference = "Stop"

# Reabre como administrador se necessario
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $argList = "-ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($Setup) { $argList += " -Setup `"$Setup`"" }
    if ($Password) { $argList += " -Password `"$Password`"" }
    Start-Process powershell -Verb RunAs -ArgumentList $argList
    exit
}

if (-not $Setup) {
    $Setup = Get-ChildItem -Path $PSScriptRoot -Filter "*.exe" |
        Where-Object { $_.Name -match "^(liame|rustdesk)-.*\.exe$" } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Setup -or -not (Test-Path $Setup)) {
    Write-Host "Nao encontrei o instalador do Liame ao lado deste script." -ForegroundColor Red
    Read-Host "Enter para sair"; exit 1
}

$exe = Join-Path $env:ProgramFiles "Liame\Liame.exe"

Write-Host "A instalar o Liame (servico de sistema, arranca com o Windows)..." -ForegroundColor Cyan
Start-Process -FilePath $Setup -ArgumentList "--silent-install" -Wait
for ($i = 0; $i -lt 30 -and -not (Test-Path $exe); $i++) { Start-Sleep -Seconds 1 }
if (-not (Test-Path $exe)) {
    Write-Host "A instalacao falhou: $exe nao existe." -ForegroundColor Red
    Read-Host "Enter para sair"; exit 1
}

# Espera o servico arrancar antes de falar com ele
for ($i = 0; $i -lt 30; $i++) {
    $svc = Get-Service -Name "Liame" -ErrorAction SilentlyContinue
    if ($svc -and $svc.Status -eq "Running") { break }
    Start-Sleep -Seconds 1
}
Start-Sleep -Seconds 3

if (-not $Password) {
    $sec = Read-Host "Password de acesso a este PC" -AsSecureString
    $Password = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
}

$out = & $exe --password $Password | Out-String
if ($out -notmatch "Done") {
    Write-Host "Nao consegui definir a password: $out" -ForegroundColor Red
    Read-Host "Enter para sair"; exit 1
}

$id = (& $exe --get-id | Out-String).Trim()
Write-Host ""
Write-Host "Liame instalado." -ForegroundColor Green
Write-Host "ID deste PC: $id" -ForegroundColor Yellow
Read-Host "Enter para sair"
