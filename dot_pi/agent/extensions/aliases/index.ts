import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

export default function (pi: ExtensionAPI) {
  // /clear → /new
  pi.registerCommand("clear", {
    description: "→ /new · Start a new session",
    handler: async (_args, ctx) => {
      await ctx.newSession();
    },
  });
  // /exit → /quit
  pi.registerCommand("exit", {
    description: "→ /quit · Quit pi",
    handler: async (_args, ctx) => {
      ctx.shutdown();
    },
  });
}
