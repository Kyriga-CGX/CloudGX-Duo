import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { Plugin } from "@opencode/plugin/tui";
import { CloudGX } from "./rpc";

function modelOf(file: string): string {
  try {
    const text = fs.readFileSync(file, "utf8");
    const match = text.match(/^model:\s*(.+)$/m);
    return match ? match[1].trim() : "(non impostato)";
  } catch {
    return "(file assente)";
  }
}

function pair() {
  const dir = path.join(os.homedir(), ".config", "opencode", "agents");
  return {
    brain: modelOf(path.join(dir, "duo.md")),
    hands: modelOf(path.join(dir, "cloudgx-coder.md")),
  };
}

type Keymap = { dispatchCommand?: (id: string) => unknown; dispatch?: (id: string) => unknown };

function runCommand(context: { keymap: unknown }, id: string) {
  const keymap = context.keymap as Keymap;
  if (typeof keymap.dispatchCommand === "function") return keymap.dispatchCommand(id);
  if (typeof keymap.dispatch === "function") return keymap.dispatch(id);
  return undefined;
}

export default Plugin.define({
  id: "cloudgx.tui",
  async setup(context) {
    const toast = (title: string, message: string, variant: "info" | "success" | "warning" | "error", duration = 6000) =>
      context.ui.toast.show({ title, message, variant, duration });

    context.keymap.layer(() => ({
      mode: "global",
      priority: 10,
      commands: [
        {
          id: "cloudgx.pair",
          title: "Duo: quali due modelli stanno lavorando",
          group: "CloudGX",
          palette: true,
          slash: { name: "duo", aliases: ["coppia"], arguments: false },
          suggested: true,
          run: async () => {
            const p = pair();
            toast("Duo", `cervello: ${p.brain} · mani: ${p.hands}`, "info", 9000);
          },
        },
        {
          id: "cloudgx.agents",
          title: "Duo: apri la lista agenti (singolo o duo)",
          group: "CloudGX",
          palette: true,
          run: async () => {
            const p = pair();
            toast(
              "Agenti",
              `ora: ${p.brain} + ${p.hands}. La lista mostra build (un modello) e duo (due modelli).`,
              "info",
              6000,
            );
            runCommand(context, "agent.list");
          },
        },
        {
          id: "cloudgx.server",
          title: "CloudGX: stato del modello locale",
          group: "CloudGX",
          palette: true,
          slash: { name: "cloudgx", aliases: ["gx"], arguments: false },
          run: async () => {
            try {
              const now = await context.client.rpc(CloudGX).status({});
              toast("CloudGX", now.detail, now.running ? "success" : "warning", 4500);
            } catch (error) {
              toast("CloudGX", `Errore: ${error instanceof Error ? error.message : String(error)}`, "error");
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
              toast("CloudGX", "Spengo il coder e passo alle immagini. Un minuto.", "info", 4000);
              const res = await context.client.rpc(CloudGX).image({});
              toast("CloudGX", res.detail, res.running ? "success" : "warning", 6000);
            } catch (error) {
              toast("CloudGX", `Errore: ${error instanceof Error ? error.message : String(error)}`, "error");
            }
          },
        },
      ],
    }));
  },
});
