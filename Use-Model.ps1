param(
  [string]$Nome
)

$ErrorActionPreference = 'Stop'
$regPath = 'D:\CloudGX-Duo\models.json'
$exe = 'C:\Users\Kyrig\.unsloth\llama.cpp\build\bin\Release\llama-server.exe'

if (-not (Test-Path $regPath)) { Write-Host "registro non trovato: $regPath"; exit 1 }
$reg = Get-Content $regPath -Raw -Encoding UTF8 | ConvertFrom-Json
$llms = $reg.modelli | Where-Object { -not $_.tipo -or $_.tipo -eq "llm" }
$port = if ($reg.port) { $reg.port } else { 8081 }

function Test-Up([int]$p) {
  try { (Invoke-RestMethod "http://127.0.0.1:$p/health" -TimeoutSec 3) | Out-Null; $true } catch { $false }
}

function Get-Currento([int]$p) {
  try { (Invoke-RestMethod "http://127.0.0.1:$p/v1/models" -TimeoutSec 5).data.id } catch { $null }
}

if (-not $Nome -or $Nome -eq 'lista') {
  $cur = Get-Currento $port
  Write-Host "Modelli nel parco (porta $port):"
  foreach ($m in $llms) {
    $mark = if ($cur -and $cur -like "*$($m.id)*") { '  <== in uso' } elseif ($cur -and $cur -eq $m.gguf) { '  <== in uso' } else { '' }
    Write-Host ("  {0,-12} {1,-34} {2,5} GB  {3}" -f $m.id, $m.nome, $m.vram_gb, $m.mestiere)$mark
  }
  if ($cur) { Write-Host ""; Write-Host "Caricato adesso: $([System.IO.Path]::GetFileName($cur))" }
  Write-Host ""
  Write-Host "Cambiare: Use-Model.ps1 -Nome <id>"
  exit 0
}

$target = $llms | Where-Object { $_.id -eq $Nome }
if (-not $target) {
  Write-Host "Modello '$Nome' non in registro. Id disponibili: $(($llms | ForEach-Object { $_.id }) -join ', ')"
  exit 1
}

if (-not (Test-Path $target.gguf)) {
  Write-Host "GGUF non trovato: $($target.gguf)"
  exit 1
}

$cur = Get-Currento $port
if ($cur -eq $target.gguf) {
  Write-Host "$($target.id) e' gia caricato su :$port"
  exit 0
}

Write-Host "Scarico il modello corrente e carico $($target.id) ($($target.vram_gb) GB)..."
Get-Process llama-server -ErrorAction SilentlyContinue | Stop-Process -Force
for ($i = 0; $i -lt 20; $i++) { if (-not (Test-Up $port)) { break }; Start-Sleep 1 }

$start = Get-Date
Start-Process -FilePath $exe -ArgumentList @(
  '-m', "`"$($target.gguf)`"",
  '--n-gpu-layers', '99',
  '-c', "$($target.ctx)",
  '--cache-type-k', "$($target.kv)",
  '--cache-type-v', "$($target.kv)",
  '--cache-reuse', '256',
  '--parallel', '1',
  '--port', "$port"
) -WindowStyle Hidden

$ok = $false
for ($i = 0; $i -lt 120; $i++) {
  Start-Sleep 2
  if (Test-Up $port) { $ok = $true; break }
}

$secs = [math]::Round(((Get-Date) - $start).TotalSeconds, 1)
if ($ok) {
  Write-Host "PRONTO: $($target.nome) su :$port in $secs s"
} else {
  Write-Host "TIMEOUT dopo $secs s: controlla il processo llama-server"
  exit 1
}
