param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('duo', 'singolo', 'stato')]
  [string]$Modo
)

$ErrorActionPreference = 'Stop'
$config = Join-Path $HOME '.config\opencode\opencode.json'

if (-not (Test-Path $config)) { Write-Host "config non trovata: $config"; exit 1 }

$json = Get-Content $config -Raw -Encoding UTF8 | ConvertFrom-Json

if ($Modo -eq 'stato') {
  $cur = $json.default_agent
  if (-not $cur) { $cur = 'build (implicito)' }
  Write-Host "Agente di default: $cur"
  Write-Host "Modello di default: $($json.model)"
  exit 0
}

if ($Modo -eq 'duo') {
  $json | Add-Member -NotePropertyName default_agent -NotePropertyValue 'duo' -Force
  if (-not $json.model) {
    $json | Add-Member -NotePropertyName model -NotePropertyValue 'opencode-go/muse-spark-1.3-contributor' -Force
  }
  Write-Host "Modo DUO: le sessioni nuove partono con l orchestratore (Muse) + CloudGX locale."
} else {
  $json | Add-Member -NotePropertyName default_agent -NotePropertyValue 'build' -Force
  Write-Host "Modo SINGOLO: le sessioni nuove partono con build."
}

$json | ConvertTo-Json -Depth 20 | Set-Content $config -Encoding UTF8
Write-Host "Scritto in $config"
Write-Host "Riapri opencode: la riga in basso mostra l agente attivo."
