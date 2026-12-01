param(
  [switch]$Lista,
  [string]$Locale,
  [string]$Orchestratore
)

$ErrorActionPreference = 'Stop'
$configPath = Join-Path $HOME '.config\opencode\opencode.json'
$agentsDir = Join-Path $HOME '.config\opencode\agents'
$coderPath = Join-Path $agentsDir 'cloudgx-coder.md'
$duoPath = Join-Path $agentsDir 'duo.md'

if (-not (Test-Path $configPath)) { Write-Host "config non trovata"; exit 1 }
$json = Get-Content $configPath -Raw -Encoding UTF8 | ConvertFrom-Json

function Get-LocalModels {
  $models = $json.providers.cloudgx.models
  if (-not $models) { return @() }
  return $models.PSObject.Properties.Name
}

function Get-Current([string]$path) {
  if (-not (Test-Path $path)) { return '(assente)' }
  $line = Select-String -Path $path -Pattern '^model:' | Select-Object -First 1
  if ($line) { return ($line.Line -replace '^model:\s*', '').Trim() }
  return '(assente)'
}

function Set-Model([string]$path, [string]$value) {
  $text = Get-Content $path -Raw -Encoding UTF8
  if ($text -match '(?m)^model:.*$') {
    $text = [regex]::Replace($text, '(?m)^model:.*$', "model: $value")
  } else {
    $text = $text -replace '(?s)^---\r?\n', "---`nmodel: $value`n"
  }
  Set-Content -Path $path -Value $text -Encoding UTF8
}

if ($Lista -or (-not $Locale -and -not $Orchestratore)) {
  Write-Host "MODELLO LOCALE (operaio) in uso: $(Get-Current $coderPath)"
  Write-Host "MODELLO ORCHESTRATORE in uso:    $(Get-Current $duoPath)"
  Write-Host ""
  Write-Host "Modelli locali dichiarati nel provider cloudgx:"
  $i = 1
  foreach ($m in Get-LocalModels) {
    Write-Host ("  [{0}] cloudgx/{1}" -f $i, $m)
    $i++
  }
  Write-Host ""
  Write-Host "Cambiare l'operaio:  Scegli-Modelli.ps1 -Locale <nome>"
  Write-Host "Cambiare il cervello: Scegli-Modelli.ps1 -Orchestratore <provider/modello>"
  exit 0
}

if ($Locale) {
  $available = Get-LocalModels
  if ($available -notcontains $Locale) {
    Write-Host "Modello locale '$Locale' non dichiarato. Disponibili: $($available -join ', ')"
    exit 1
  }
  Set-Model $coderPath "cloudgx/$Locale"
  Write-Host "Operaio impostato: cloudgx/$Locale"
}

if ($Orchestratore) {
  Set-Model $duoPath $Orchestratore
  Write-Host "Orchestratore impostato: $Orchestratore"
  $json | Add-Member -NotePropertyName model -NotePropertyValue $Orchestratore -Force
  $json | ConvertTo-Json -Depth 20 | Set-Content $configPath -Encoding UTF8
}

Write-Host ""
Write-Host "Adesso: $(Get-Current $coderPath) + $(Get-Current $duoPath)"
Write-Host "Serve una sessione nuova perche' la coppia sia quella attiva."
