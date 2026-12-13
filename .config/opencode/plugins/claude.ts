import { Plugin } from "@opencode/plugin"
import { spawn } from "node:child_process"

// Delega trabalho pesado (análise, review, refatoração) ao Claude Code em modo headless (`claude -p`).
// Por padrão é somente leitura; com `write: true` o Claude pode editar arquivos do projeto.

const READ_ONLY_TOOLS = [
  "Read",
  "Grep",
  "Glob",
  "WebSearch",
  "WebFetch",
  "Bash(git diff:*)",
  "Bash(git log:*)",
  "Bash(git show:*)",
  "Bash(git status:*)",
  "Bash(git blame:*)",
  "Bash(ls:*)",
]

type Input = { prompt: string; write?: boolean; session_id?: string }

function runClaude(args: string[], cwd: string, signal: AbortSignal) {
  return new Promise<{ code: number | null; stdout: string; stderr: string }>((resolve, reject) => {
    const child = spawn("claude", args, { cwd, signal, stdio: ["ignore", "pipe", "pipe"] })
    let stdout = ""
    let stderr = ""
    child.stdout.on("data", (d) => (stdout += d))
    child.stderr.on("data", (d) => (stderr += d))
    child.on("error", reject)
    child.on("close", (code) => resolve({ code, stdout, stderr }))
  })
}

export default Plugin.define({
  id: "claude",
  async setup(ctx) {
    const cwd = ctx.location.directory
    await ctx.tool.transform((editor) => {
      editor.add({
        name: "claude",
        description:
          "Delegate a heavy task to Claude Code, a stronger coding agent that reads the whole project on its own. " +
          "Use it for deep analysis, code review, architecture questions, hard bugs or large refactors, " +
          "and whenever the user asks for Claude. Give it a complete, self-contained prompt (it does not see this conversation). " +
          "Returns Claude's final answer and a session_id that can be passed back to continue the same Claude session.",
        input: {
          type: "object",
          properties: {
            prompt: { type: "string", description: "Full task for Claude: relevant files, goal and expected output" },
            write: { type: "boolean", description: "Allow Claude to edit files. Keep false for analysis and reviews" },
            session_id: { type: "string", description: "session_id from a previous call, to continue that Claude session" },
          },
          required: ["prompt"],
          additionalProperties: false,
        },
        options: { codemode: false },
        execute: async (input, context) => {
          const { prompt, write, session_id } = input as Input
          const args = ["-p", prompt, "--output-format", "json"]
          if (write) args.push("--permission-mode", "acceptEdits")
          else args.push("--allowedTools", ...READ_ONLY_TOOLS, "--disallowedTools", "Edit", "Write", "NotebookEdit")
          if (session_id) args.push("--resume", session_id)

          await context.progress({ title: write ? "Claude Code (edição)" : "Claude Code (leitura)" })
          const { code, stdout, stderr } = await runClaude(args, cwd, context.signal)

          let res: { result?: string; session_id?: string; is_error?: boolean }
          try {
            res = JSON.parse(stdout)
          } catch {
            return { content: `Claude Code falhou (exit ${code}):\n${stderr || stdout}` }
          }
          return { content: `${res.is_error ? "[erro] " : ""}${res.result ?? ""}\n\nsession_id: ${res.session_id}` }
        },
      })
    })
  },
})
