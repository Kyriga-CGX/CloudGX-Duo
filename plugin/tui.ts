import { Plugin } from "@opencode/plugin/tui"
import { CloudGX } from "./rpc"

export default Plugin.define({
  id: "cloudgx.tui",
  async setup(context) {
    context.keymap.layer(() => ({
      mode: "global",
      priority: 10,
      commands: [
        {
          id: "cloudgx.server",
          title: "CloudGX: stato dei modelli locali",
          group: "CloudGX",
          palette: true,
          slash: { name: "cloudgx", aliases: ["gx"], arguments: false },
          suggested: true,
          run: async () => {
            try {
              const rpc = context.client.rpc(CloudGX)
              const now = await rpc.status({})
              context.ui.toast.show({
                title: "CloudGX",
                message: now.detail,
                variant: now.running ? "success" : "warning",
                duration: 4500,
              })
            } catch (error) {
              context.ui.toast.show({
                title: "CloudGX",
                message: `Errore: ${error instanceof Error ? error.message : String(error)}`,
                variant: "error",
                duration: 6000,
              })
            }
          },
        },
        {
          id: "cloudgx.image",
          title: "CloudGX: passa alle immagini (spegne il coder)",
          group: "CloudGX",
          palette: true,
          slash: { name: "cloudgx-image", aliases: ["gxi"], arguments: false },
          run: async () => {
            try {
              const rpc = context.client.rpc(CloudGX)
              context.ui.toast.show({
                title: "CloudGX",
                message: "Spengo il coder e avvio ComfyUI. Un minuto.",
                variant: "info",
                duration: 4000,
              })
              const res = await rpc.image({})
              context.ui.toast.show({
                title: "CloudGX",
                message: res.detail,
                variant: res.running ? "success" : "warning",
                duration: 6000,
              })
            } catch (error) {
              context.ui.toast.show({
                title: "CloudGX",
                message: `Errore: ${error instanceof Error ? error.message : String(error)}`,
                variant: "error",
                duration: 6000,
              })
            }
          },
        },
        {
          id: "cloudgx.agents",
          title: "Agenti: scegli singolo o duo",
          group: "CloudGX",
          palette: true,
          slash: { name: "duo", aliases: ["agenti"], arguments: false },
          suggested: true,
          run: async () => {
            context.ui.toast.show({
              title: "Singolo o duo",
              message:
                "Shift+Tab cambia agent: build = un modello, duo = Muse + CloudGX locale. Il modello della sessione resta quello scelto: per il duo vero usa Muse come main.",
              variant: "info",
              duration: 8000,
            });
            context.keymap.dispatch("agent.list");
          },
        },
      ],
    }))
  },
})
