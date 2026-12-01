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
          title: "CloudGX: accendi o controlla il server locale",
          group: "CloudGX",
          palette: true,
          slash: { name: "cloudgx", aliases: ["gx"], arguments: false },
          suggested: true,
          run: async () => {
            try {
              const rpc = context.client.rpc(CloudGX)
              const now = await rpc.status({})
              if (now.running) {
                context.ui.toast.show({
                  title: "CloudGX",
                  message: "Server gia attivo su :8081 (v4, 128k, KV q4).",
                  variant: "success",
                  duration: 4000,
                })
                return
              }
              context.ui.toast.show({
                title: "CloudGX",
                message: "Server spento: lo avvio, servono fino a 3 minuti.",
                variant: "info",
                duration: 4000,
              })
              const started = await rpc.start({})
              context.ui.toast.show({
                title: "CloudGX",
                message: started.detail,
                variant: started.running ? "success" : "warning",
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
      ],
    }))
  },
})
