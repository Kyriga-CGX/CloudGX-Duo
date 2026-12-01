# CloudGX Duo

Orchestrazione a due modelli: un main cloud ragiona e revisiona, CloudGX locale scrive codice e verifica.

## Come funziona

| Ruolo | Modello | Fa cosa |
|---|---|---|
| Orchestratore | main della sessione (es. Muse Spark 1.3) | routing, brief, revisione diff, gate finale |
| Operaio | `cloudgx/cloudgx-coder` (locale, 30B-A3B Q4) | scrive codice, esegue build/test, riporta output reale |

L orchestratore non scrive codice: dispatcha il subagent `cloudgx-coder`, poi legge il diff e pretende evidenza di build/test. Se la verifica fallisce rimanda indietro con feedback puntuale; solo con verde dichiara finito.

## Due modalita, uno switch

- **Singola**: agent `build` o `plan`, modello cloud. Il locale resta spento. Nulla cambia rispetto a prima.
- **Duo**: agent `duo`, che fissa il subagent sul modello locale.

Lo switch e la scelta dell agent in sessione, non un flag globale: i due modi convivono, e tutti gli intenti dell orchestrazione mind (costruire, design-ui, fixare, esplorare, decidere, rilasciare, scrivere, manutenere) restano validi in entrambi.

## Installazione

1. Copia i profili agent:
   - `duo-agent.md` in `~/.config/opencode/agents/duo.md`
   - `cloudgx-coder.md` in `~/.config/opencode/agents/cloudgx-coder.md`
2. Provider nel config (`providers`, formato V2):

```jsonc
"providers": {
  "cloudgx": {
    "name": "CloudGX locale",
    "package": "@opencode/ai/providers/openai-compatible",
    "settings": { "baseURL": "http://127.0.0.1:8081/v1", "apiKey": "local" },
    "models": {
      "cloudgx-coder": {
        "name": "CloudGX-Coder v4 (Q4_K_M, 128k KV-q4)",
        "modelID": "cloudgx-coder",
        "capabilities": { "tools": true, "input": ["text"], "output": ["text"] },
        "limit": { "context": 131072, "output": 8192 }
      }
    }
  }
}
```

3. Tastino del server, due vie:
   - **Dentro l app**: `/cloudgx` mostra lo stato dei modelli locali; `/cloudgx-image` spegne il coder e avvia ComfyUI. Entrambi in palette (Ctrl+P). Richiede il plugin qui sotto.
   - **Fuori dall app**: `Start-CloudGX.ps1` o il collegamento "CloudGX Server" sul Desktop. Se la 8081 non risponde avvia il GGUF v4 (128k, KV q4, slot singolo), altrimenti apre la chat.

### Plugin cloudgx

Copia `plugin/` in `~/.config/opencode/plugins/cloudgx/` (tre file: `rpc.ts`, `index.ts`, `tui.ts`).

- `rpc.ts` dichiara i metodi `status` e `start`.
- `index.ts` (server) li implementa e lancia `llama-server` con `spawn` in modalita detached.
- `tui.ts` registra il comando `/cloudgx` nella palette e negli slash command.

La parte TUI si carica solo aprendo l interfaccia, non nel servizio headless: se il comando non compare, riapri opencode.

## Errore noto e causa

`The request contains invalid parameters` da opencode significa che il provider e dichiarato due volte: una voce V1 in `provider` (senza `capabilities.tools`) e una V2 in `providers`. Tieni solo la V2. Verificato: con il duplicato rimosso il modello risponde e usa i tool.

## Regola d oro

Il locale scrive e verifica. L orchestratore revisiona e chiude. Nessun lavoro finito senza evidenza.

## Un solo modello per volta (VRAM contesa)

Su 20 GB non convivono il coder (17,3 GB) e un modello di immagini (~9 GB). Se restano accesi insieme, quello di immagini lavora fuori dalla VRAM e crolla.

Misurato il 2026-12-01 con Qwen-Image 2.1 Q4, 768x768, 12 step:

| Stato | Tempo per immagine |
|---|---|
| llama-server acceso insieme | oltre 40 minuti (mai finita) |
| llama-server spento | **55 secondi** |

Lo switch:

```powershell
# modalita immagine: spegne il coder, avvia ComfyUI
D:\CloudGX-Duo\Switch-GPU.ps1 -To image

# modalita coder: spegne ComfyUI, avvia llama-server
D:\CloudGX-Duo\Switch-GPU.ps1 -To coder

# cosa gira adesso, e quanta VRAM resta
D:\CloudGX-Duo\Switch-GPU.ps1 -To status
```

Regola operativa: chi produce il token adesso ha la GPU. Non si lancia una generazione mentre il coder sta servendo una sessione, e non si tiene ComfyUI su mentre si scrive codice col locale.



## Suite di valutazione del modello

`D:\finetune_test\eval\` contiene dieci casi fissi (identita, Unity, coding, ragionamento, onesta, lingua) con verifiche meccaniche: `must_contain` e `must_not_contain`.

```powershell
# con il coder attivo su :8081
python D:\finetune_test\eval\run_eval.py
```

Esce 0 solo se tutti i casi passano; scrive `risultato.json` con estratto delle risposte e tempi. Serve a giudicare un training in due minuti invece che a occhio, e a confrontare due versioni sullo stesso set.
