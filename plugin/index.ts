import { Plugin } from "@opencode/plugin"
import { spawn } from "node:child_process"
import { existsSync } from "node:fs"
import { CloudGX } from "./rpc"

const BASE = "http://127.0.0.1:8081"
const EXE = "C:/Users/Kyrig/.unsloth/llama.cpp/build/bin/Release/llama-server.exe"
const MODELS = [
  "D:/LLM uncensured/CloudGX-Coder-30B-A3B_gguf/CloudGX-Coder-30B-A3B-v4-Q4_K_M.gguf",
  "D:/LLM uncensured/CloudGX-Coder-30B-A3B_gguf/CloudGX-Coder-30B-A3B-Q4_K_M.gguf",
]

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms))

async function isUp(): Promise<boolean> {
  try {
    const res = await fetch(`${BASE}/health`, { signal: AbortSignal.timeout(2500) })
    return res.ok
  } catch {
    return false
  }
}

export default Plugin.define({
  id: "cloudgx",
  async setup(ctx) {
    if (!ctx.rpc?.register) return

    await ctx.rpc.register(CloudGX, {
      status: async () => {
        const up = await isUp()
        return { running: up, detail: up ? "attivo su :8081" : "spento" }
      },
      start: async () => {
        if (await isUp()) return { running: true, detail: "gia attivo su :8081" }
        if (!existsSync(EXE)) return { running: false, detail: `llama-server non trovato: ${EXE}` }
        const model = MODELS.find((m) => existsSync(m))
        if (!model) return { running: false, detail: "GGUF CloudGX non trovato in D:" }

        const child = spawn(
          EXE,
          [
            "-m", model,
            "--n-gpu-layers", "99",
            "-c", "131072",
            "--cache-type-k", "q4_0",
            "--cache-type-v", "q4_0",
            "--cache-reuse", "256",
            "--parallel", "1",
            "--port", "8081",
          ],
          { detached: true, stdio: "ignore", windowsHide: true },
        )
        child.unref()

        for (let i = 0; i < 36; i++) {
          await sleep(5000)
          if (await isUp()) return { running: true, detail: "avviato su :8081 (v4, 128k, KV q4)" }
        }
        return { running: false, detail: "avvio in corso, riprova tra poco" }
      },
    })
  },
})
