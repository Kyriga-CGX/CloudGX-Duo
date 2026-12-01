
## Prossimi esperimenti (decisi 2026-12-01)
- Tiered attivo: locale ~80% (ordinario, gameplay, test), cloud ~20% (architettura, ambiguo, review).
- Misura A/B rimandata: giudizio dall uso reale nei prossimi giorni.
- Da esplorare: altri LLM in cascata e generazione mesh/3D tipo Tripo3D su server esterno.


## Evidenza che ha corretto il disegno (2026-12-01)
Fonte: arXiv 2603.03406, Review Beats Planning (coder 14B + reasoner 32B, 4-bit, GPU consumer).
- Plan-then-code: 75.6% vs coder solo 78.0% (-2.4pp). Pianificare prima PEGGIORA.
- Review-then-fix: 87.8% (+9.8pp). Con un retry: 90.2% (+12.2pp).
- Il guadagno scala con la ricchezza della specifica: +9.8pp su spec ricche, +2.3pp su spec povere.
- Gate affidabile = esecuzione (test), non confidence del modello (FrugalGPT: falsi positivi sul difficile).
Conseguenza applicata: il codice lo scrive sempre il locale; il cloud non pianifica prima, revisiona dopo; brief con firma, casi limite, comando di verifica; almeno un retry.

## 2026-12-01 — tecnica adottata
- **Mutua esclusione GPU**: coder e immagini non convivono. `Switch-GPU.ps1 -To image|coder|status`.
- Evidenza: stessa immagine 55s con VRAM libera contro >40 min con llama-server acceso.
- Vale per ogni programma pesante futuro (mesh, video, upscale): prima si spegne l'altro.
