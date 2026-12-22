/**
 * Bash cwd.
 *
 * Adds an optional `cwd` parameter to the built-in bash tool, so the model
 * names the working directory instead of writing `cd <dir> && <command>`.
 * The directory is shown on its own muted line above the command:
 *
 *   ~/code/project
 *   $ git status
 *
 * Execution, the command line, and the result are the built-in ones.
 */

import { stat } from "node:fs/promises";
import { homedir } from "node:os";
import { isAbsolute, relative, resolve, sep } from "node:path";
import type { BashToolOptions, ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { createBashToolDefinition, createLocalBashOperations, SettingsManager } from "@earendil-works/pi-coding-agent";
import { type Component, Container, Text } from "@earendil-works/pi-tui";
import { Type } from "typebox";

const HOME = homedir();

const expandHome = (path: string) => (path === "~" || path.startsWith("~/") ? HOME + path.slice(1) : path);

/** Where a call runs: `cwd` resolved against the session directory, or the session directory itself. */
const resolveCwd = (cwd: unknown, sessionCwd: string) =>
  typeof cwd === "string" && cwd ? resolve(sessionCwd, expandHome(cwd)) : sessionCwd;

/** Short form for display: `./sub` inside the session directory, `~/...` inside home. */
function displayPath(path: string, sessionCwd: string): string {
  const rel = relative(sessionCwd, path);
  if (!rel.startsWith("..") && !isAbsolute(rel)) return `.${sep}${rel}`;
  if (path === HOME) return "~";
  return path.startsWith(HOME + sep) ? `~${path.slice(HOME.length)}` : path;
}

/** Appends a sentence to upstream text, whatever whitespace or end punctuation it has. */
function appendSentence(text: string, sentence: string): string {
  const base = text.trimEnd();
  if (!base) return sentence;
  return /[.!?]$/.test(base) ? `${base} ${sentence}` : `${base}. ${sentence}`;
}

/** A call row: the built-in command line, under a directory line when the call runs elsewhere. */
class CallRow extends Container {
  readonly cwdLine = new Text("", 0, 0);
  /** The built-in renderer's component, handed back to it so it updates in place. */
  commandLine: Component | undefined;
}

export default function (pi: ExtensionAPI) {
  // Source of the built-in metadata and renderers. Execution uses `shellOptions` instead.
  const builtin = createBashToolDefinition(process.cwd());
  const renderCommandLine = builtin.renderCall;
  if (!renderCommandLine) throw new Error("bash-cwd: the built-in bash tool has no renderCall to wrap");

  /**
   * What the built-in tool gets from settings, read on first use as pi reads it
   * once per session; the extension is reloaded with each session and `/reload`.
   */
  let shellOptions: BashToolOptions | undefined;
  const getShellOptions = (ctx: ExtensionContext): BashToolOptions => {
    if (!shellOptions) {
      const settings = SettingsManager.create(ctx.cwd, undefined, { projectTrusted: ctx.isProjectTrusted() });
      shellOptions = {
        commandPrefix: settings.getShellCommandPrefix(),
        operations: createLocalBashOperations({ shellPath: settings.getShellPath() }),
      };
    }
    return shellOptions;
  };

  pi.registerTool({
    ...builtin,
    description: appendSentence(builtin.description, "Pass `cwd` to run in another directory."),
    promptGuidelines: [
      ...(builtin.promptGuidelines ?? []),
      "To run a bash command in another directory, pass `cwd` instead of prefixing the command with `cd <dir> &&`.",
    ],
    parameters: Type.Object({
      ...builtin.parameters.properties,
      cwd: Type.Optional(
        Type.String({
          description:
            "Directory to run the command in (absolute, or relative to the current working directory). Use this instead of `cd <dir> && ...`.",
        }),
      ),
    }),

    async execute(toolCallId, { cwd, ...params }, signal, onUpdate, ctx) {
      const target = resolveCwd(cwd, ctx.cwd);
      const info = await stat(target).catch(() => undefined);
      if (!info?.isDirectory()) throw new Error(`cwd is not a directory: ${target}`);

      // A definition per call keeps the target out of shared state, so parallel calls cannot mix directories.
      const tool = createBashToolDefinition(ctx.cwd, {
        ...getShellOptions(ctx),
        spawnHook: (spawn) => ({ ...spawn, cwd: target }),
      });
      return tool.execute(toolCallId, params, signal, onUpdate, ctx);
    },

    // Runs on every streamed argument delta: keep it to path math and in-place updates.
    renderCall(args, theme, context) {
      const row = context.lastComponent instanceof CallRow ? context.lastComponent : new CallRow();
      row.commandLine = renderCommandLine(args, theme, { ...context, lastComponent: row.commandLine });

      const target = resolveCwd(args?.cwd, context.cwd);
      const showCwd = target !== context.cwd;
      if (showCwd) row.cwdLine.setText(theme.fg("muted", displayPath(target, context.cwd)));

      // The children are the same components each time, so the container reuses their rendered lines.
      row.clear();
      if (showCwd) row.addChild(row.cwdLine);
      row.addChild(row.commandLine);
      return row;
    },
  });
}
