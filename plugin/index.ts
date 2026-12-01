import { Plugin } from "@opencode/plugin"
import { spawn, execFile } from "node:child_process"
import { existsSync } from "node:fs"
import { CloudGX } from "./rpc"

const LLAMA_PORT = 8081
const COMFY_PORT = 8188

const LLAMA_EXE = "C:/Users/Kyrig/.unsloth/llama.cpp/build/bin/Release/llama-server.exe"
const LLAMA_MODELS = [
  "D:/LLM uncensured/CloudGX-Coder-30B-A3B_gguf/CloudGX-Coder-30B-A3B-v4-Q4_K_M.gguf",
  "D:/LLM uncensured/CloudGX-Coder-30B-A3B_gguf/CloudGX-Coder-30B-A3B-Q4_K_M.gguf",
]

const COMFY_ROOT = "F:/OpenCode Project/Lastra/engine/ComfyUI"
const COMFY_PY = "F:/OpenCode Project/Lastra/engine/ComfyUI/venv/Scripts/python.exe"

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms))

async function up(port: number, path: string): Promise<boolean> {
  try {
    const res = await fetch(`http://127.0.0.1:${port}${path}`, { signal: AbortSignal.timeout(2500) })
    return res.ok
  } catch {
    return false
  }
}

const llamaUp = () => up(LLAMA_PORT, "/health")
const comfyUp = () => up(COMFY_PORT, "/system_stats")

function killByName(name: string): Promise<void> {
  return new Promise((resolve) => {
    if (process.platform !== "win32") return resolve()
    execFile("taskkill", ["/IM", name, "/F"], () => resolve())
  })
}

export default Plugin.define({
  id: "cloudgx",
  async setup(ctx) {
    if (!ctx.rpc?.register) return

    await ctx.rpc.register(CloudGX, {
      status: async () => {
        const llama = await llamaUp()
        const comfy = await comfyUp()
        if (llama) return { running: true, detail: "coder attivo su :8081" }
        if (comfy) return { running: true, detail: "immagini attive su :8188" }
        return { running: false, detail: "nessun modello locale attivo" }
      },

      start: async () => {
        if (await llamaUp()) return { running: true, detail: "coder gia attivo su :8081" }
        if (await comfyUp()) {
          return { running: false, detail: "prima spegni le immagini (modalita image), la VRAM non basta" }
        }

        const exe = LLAMA_EXE
        if (!existsSync(exe)) return { running: false, detail: `llama-server non trovato: ${exe}` }
        const model = LLAMA_MODELS.find((m) => existsSync(m))
        if (!model) return { running: false, detail: "GGUF CloudGX non trovato in D:" }

        const child = spawn(
          exe,
          [
            "-m", model,
            "--n-gpu-layers", "99",
            "-c", "131072",
            "--cache-type-k", "q4_0",
            "--cache-type-v", "q4_0",
            "--cache-reuse", "256",
            "--parallel", "1",
            "--port", String(LLAMA_PORT),
          ],
          { detached: true, stdio: "ignore", windowsHide: true },
        )
        child.unref()

        for (let i = 0; i < 36; i++) {
          await sleep(5000)
          if (await llamaUp()) return { running: true, detail: "coder avviato su :8081 (v4, 128k, KV q4)" }
        }
        return { running: false, detail: "avvio in corso, riprova tra poco" }
      },

      image: async () => {
        if (await comfyUp()) return { running: true, detail: "immagini gia attive su :8188" }

        // la VRAM non basta per entrambi: si spegne il coder
        if (await llamaUp()) {
          await killByName("llama-server.exe")
          await sleep(3000)
        }

        if (!existsSync(COMFY_PY)) {
          return { running: false, detail: `python di ComfyUI non trovato: ${COMFY_PY}` }
        }

        const child = spawn(
          COMFY_PY,
          ["main.py", "--listen", "127.0.0.1", "--port", String(COMFY_PORT), "--disable-auto-launch"],
          { cwd: COMFY_ROOT, detached: true, stdio: "ignore", windowsHide: true },
        )
        child.unref()

        for (let i = 0; i < 24; i++) {
          await sleep(5000)
          if (await comfyUp()) return { running: true, detail: "immagini avviate su :8188 (coder spento)" }
        }
        return { running: false, detail: "avvio in corso, riprova tra poco" }
      },
    })
  },
})
