// Kilo Code plugin: send every tool call to _tools/check.py (through hook_shim.py) before it runs; throw on deny.
// Installed by install.py --target kilo as .kilo/plugin/guard.ts. No rule lives here: hook_shim.py and check.py
// hold them all. Fails open: if python is missing or the shim errors, the call goes through and the pre-commit
// floor still catches what it can. Plugin API per kilo.ai/docs/automate/extending/plugins (fetched 2026-12-08);
// not run end to end here (CAPABILITIES.md).
import { spawnSync } from "node:child_process"

export const Guard = async ({ directory }: { directory: string }) => ({
  "tool.execute.before": async (input: { tool: string }, output: { args: Record<string, unknown> }) => {
    const res = spawnSync("python", ["-I", "_tools/hook_shim.py", "--tool", "kilo", "--event", "pre"], {
      cwd: directory,
      input: JSON.stringify({ tool: input.tool, args: output.args }),
      encoding: "utf-8",
      timeout: 10000,
    })
    if (res.status !== 0 || !res.stdout) return
    try {
      const out = JSON.parse(res.stdout)
      if (out.decision === "deny") throw new Error(out.reason)
    } catch (e) {
      if (e instanceof SyntaxError) return
      throw e
    }
  },
})
