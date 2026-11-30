# CloudGX Duo — orchestrazione a due modelli

Main (cloud, es. Muse Spark) ragiona e orchestra, CloudGX locale scrive codice e verifica.

## Le due modalita

- **Singolo**: usa l agent che vuoi col modello cloud. Niente cambia.
- **Duo**: seleziona l agent `duo`. Lui non scrive codice: smista tutto al subagent `cloudgx-coder` (fissato sul locale), poi revisiona con build e test veri prima di chiudere.

Lo switch e la scelta dell agent in sessione, non un flag globale: i due modi convivono.

## Pezzi

- `duo-agent.md` — profilo orchestratore (va in `~/.config/opencode/agents/duo.md`)
- `cloudgx-coder.md` — profilo operaio locale (va in `~/.config/opencode/agents/cloudgx-coder.md`)
- provider `cloudgx` in opencode.json: OpenAI-compatible verso `http://127.0.0.1:8081/v1`, capabilities tools attive, limite 131072/8192
- `Start-CloudGX.ps1` — il tastino: se il server e giu lo avvia (Q4_K_M, 128k, KV q4, slot singolo), se e su apre la chat

## Server locale

Doppio click su "CloudGX Server" sul Desktop, oppure `Start-CloudGX.ps1`. Se la 8081 non risponde, lo script avvia il GGUF v4 e aspetta il pronto.

## Regola d oro

Il locale scrive e verifica (build/test con output reale). L orchestratore revisiona e chiude. Mai lavoro finito senza evidenza.
