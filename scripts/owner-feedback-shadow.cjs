const { spawnSync } = require("node:child_process");
const { join } = require("node:path");

const { model, reasoningEffort, longContext } = JSON.parse(process.env.SHADOW_REVIEW);
if (!model || model !== process.env.COPILOT_MODEL ||
    !reasoningEffort || typeof longContext !== "boolean") {
  throw new Error("The shadow must use the caller's verified review profile.");
}

const minutes = 30;
const deadline = new Date(Date.now() + minutes * 60_000).toISOString();
console.log(`Invocation budget: ${minutes} minutes; finish by ${deadline}.`);

const [cli, ...args] = process.argv.slice(2);
const result = spawnSync("timeout", [
  "--verbose", "--kill-after=30s", `${minutes}m`,
  process.execPath, join(__dirname, "copilot_harness.cjs"),
  cli, "--reasoning-effort", reasoningEffort,
  "--context", longContext ? "long_context" : "default",
  ...args,
], {
  stdio: "inherit",
  env: { ...process.env, AI_BUDGET_MINUTES: String(minutes), AI_DEADLINE_UTC: deadline },
});
if (result.error) throw result.error;
if (result.signal) console.error(`Shadow harness terminated by ${result.signal}`);
process.exit(result.status ?? 1);
