$ErrorActionPreference = "SilentlyContinue"
function Test-Server { try { (Invoke-RestMethod "http://127.0.0.1:8081/health" -TimeoutSec 5).status -eq "ok" } catch { $false } }
if (Test-Server) { Write-Host "CloudGX gia su: http://127.0.0.1:8081"; Start-Process "http://127.0.0.1:8081"; exit 0 }
$exe = "C:\Users\Kyrig\.unsloth\llama.cpp\build\bin\Release\llama-server.exe"
$m = "D:\LLM uncensured\CloudGX-Coder-30B-A3B_gguf\CloudGX-Coder-30B-A3B-v4-Q4_K_M.gguf"
if (-not (Test-Path $m)) { $m = "D:\LLM uncensured\CloudGX-Coder-30B-A3B_gguf\CloudGX-Coder-30B-A3B-Q4_K_M.gguf" }
Start-Process -FilePath $exe -ArgumentList "-m", "`"$m`"", "--n-gpu-layers", "99", "-c", "131072", "--cache-type-k", "q4_0", "--cache-type-v", "q4_0", "--cache-reuse", "256", "--parallel", "1", "--port", "8081"
for ($i=0; $i -lt 40; $i++) { Start-Sleep 15; if (Test-Server) { Write-Host "CloudGX SU: http://127.0.0.1:8081"; Start-Process "http://127.0.0.1:8081"; exit 0 } }
Write-Host "Timeout: controlla la finestra del server"
