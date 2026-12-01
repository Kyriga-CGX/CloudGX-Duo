param(
  [Parameter(Mandatory = $true)][string]$Testo,
  [string]$Voce = "it",
  [string]$Out = ""
)

$exe = 'D:\LLM uncensured\Parco\piper\bin\piper\piper.exe'
$parco = 'D:\LLM uncensured\Parco'

$voci = @{
  'it' = Join-Path $parco 'piper\it\it_IT\riccardo\x_low\it_IT-riccardo-x_low.onnx'
  'en' = Join-Path $parco 'piper\en\en_US\lessac\medium\en_US-lessac-medium.onnx'
}

if (-not $voci.ContainsKey($Voce)) {
  Write-Host "Voce sconosciuta: $Voce. Disponibili: $($voci.Keys -join ', ')"
  exit 1
}

$model = $voci[$Voce]
if (-not (Test-Path $model)) { Write-Host "Modello voce assente: $model"; exit 1 }
if (-not (Test-Path $exe)) { Write-Host "piper.exe assente: $exe"; exit 1 }

if (-not $Out) {
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $Out = Join-Path $parco "out\voice-$Voce-$stamp.wav"
}

$start = Get-Date

# piper scrive il progresso su stderr: qui e' rumore, non errore
$ErrorActionPreference = 'Continue'
$Testo | & $exe -m $model -f $Out 2>$null | Out-Null
$ErrorActionPreference = 'Stop'

$secs = [math]::Round(((Get-Date) - $start).TotalSeconds, 2)

if (Test-Path $Out) {
  $kb = [math]::Round((Get-Item $Out).Length / 1KB, 1)
  Write-Host "Voce $Voce generata in $secs s -> $Out ($kb KB)"
} else {
  Write-Host "Generazione fallita"
  exit 1
}
