param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('image', 'coder', 'mesh', 'audio', 'status')]
  [string]$To
)

$ErrorActionPreference = 'SilentlyContinue'

$ComfyRoot = 'F:\OpenCode Project\Lastra\engine\ComfyUI'
$ComfyPy = Join-Path $ComfyRoot 'venv\Scripts\python.exe'
$ComfyPort = 8188
$LlamaExe = 'C:\Users\Kyrig\.unsloth\llama.cpp\build\bin\Release\llama-server.exe'
$LlamaPort = 8081
$LlamaModel = 'D:\LLM uncensured\CloudGX-Coder-30B-A3B_gguf\CloudGX-Coder-30B-A3B-v4-Q4_K_M.gguf'

function Test-Http([string]$url) {
  try { (Invoke-RestMethod $url -TimeoutSec 4) | Out-Null; $true } catch { $false }
}

function Stop-Llama {
  Get-Process llama-server -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep 2
}

function Stop-Comfy {
  Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine -match 'ComfyUI' -and $_.CommandLine -match 'main\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
  Start-Sleep 3
}

function Start-Llama {
  if (Test-Http "http://127.0.0.1:$LlamaPort/health") { return 'llama gia attivo' }
  Start-Process -FilePath $LlamaExe -ArgumentList @(
    '-m', "`"$LlamaModel`"", '--n-gpu-layers', '99', '-c', '131072',
    '--cache-type-k', 'q4_0', '--cache-type-v', 'q4_0',
    '--cache-reuse', '256', '--parallel', '1', '--port', "$LlamaPort"
  ) -WindowStyle Hidden
  for ($i = 0; $i -lt 24; $i++) {
    Start-Sleep 5
    if (Test-Http "http://127.0.0.1:$LlamaPort/health") { return 'llama avviato' }
  }
  return 'llama non risponde (avvio lento)'
}

function Start-Comfy {
  if (Test-Http "http://127.0.0.1:$ComfyPort/system_stats") { return 'comfy gia attivo' }
  Start-Process -FilePath $ComfyPy -ArgumentList @('main.py', '--listen', '127.0.0.1', '--port', "$ComfyPort", '--disable-auto-launch') -WorkingDirectory $ComfyRoot -WindowStyle Hidden
  for ($i = 0; $i -lt 24; $i++) {
    Start-Sleep 5
    if (Test-Http "http://127.0.0.1:$ComfyPort/system_stats") { return 'comfy avviato' }
  }
  return 'comfy non risponde (avvio lento)'
}

function Show-Status {
  $llama = Test-Http "http://127.0.0.1:$LlamaPort/health"
  $comfy = Test-Http "http://127.0.0.1:$ComfyPort/system_stats"
  Write-Host ("coder (llama-server :{0}) : {1}" -f $LlamaPort, $(if ($llama) { 'SU' } else { 'giu' }))
  Write-Host ("image (comfyui :{0})      : {1}" -f $ComfyPort, $(if ($comfy) { 'SU' } else { 'giu' }))
  if ($comfy) {
    $d = (Invoke-RestMethod "http://127.0.0.1:$ComfyPort/system_stats" -TimeoutSec 6).devices[0]
    Write-Host ("VRAM libera: {0} GB su {1} GB" -f [math]::Round($d.vram_free / 1GB, 1), [math]::Round($d.vram_total / 1GB, 1))
  }
}

switch ($To) {
  'status' { Show-Status }
  'image' {
    Stop-Llama
    Write-Host (Start-Comfy)
    Show-Status
  }
  'mesh' {
    Stop-Llama
    Write-Host (Start-Comfy)
    Write-Host "Modo MESH: il coder e spento, ComfyUI pronto per TRELLIS/TripoSR."
    Show-Status
  }
  'audio' {
    Stop-Llama
    Write-Host (Start-Comfy)
    Write-Host "Modo AUDIO: il coder e spento, ComfyUI pronto per Stable Audio."
    Write-Host "Piper (voci) non usa la GPU: resta disponibile anche in modo coder."
    Show-Status
  }
  'coder' {
    Stop-Comfy
    Write-Host (Start-Llama)
    Show-Status
  }
}
