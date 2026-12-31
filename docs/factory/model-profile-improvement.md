# Improve Factory model profiles

Before the first GitHub lookup, including optional run-history probes, follow
the [shared findings rules](findings.md) and [credential rules](#permissions-and-trust).

[Model profile improvement](../../.github/workflows/model-profile-improvement.yml)
evaluates every Factory workflow for justified profile changes.
By default, prioritize intelligence, then speed, then cost.
For simpler work that runs often, such as routing, prefer a faster or cheaper
model that meets the workflow's quality bar: small per-run savings add up.
Unlimited tokens do not remove availability, context, rate, reliability, or
deadline constraints.

## Assess and verify

- Evaluate the current remote default revision of `TARGET_REPOSITORY`, read with
  `gh`, not the setup snapshot. Keep tooling, model configuration, and policy
  pinned to `FACTORY_ROOT`; read target project guidance at the evaluated revision.
- Discover models available to this run's Copilot identity through a verified,
  non-interactive interface of the installed CLI, such as the
  [SDK's JSON-RPC interface](https://github.com/github/copilot-sdk/blob/a2b2c18eb5a20417fc613eaaa93199f55ad22ea4/nodejs/src/client.ts).
  Choose the method using current help or official docs, not invented flags,
  an interactive picker, or provider catalogs. Bound and clean up subprocesses
  on success or failure; discovery must not start model sessions or send prompts.
- Research current primary sources from GitHub and providers of current and
  serious candidate models, including OpenAI and Anthropic. Start with
  [Copilot models](https://docs.github.com/en/copilot/reference/ai-models/supported-models),
  [OpenAI reasoning](https://developers.openai.com/api/docs/guides/reasoning), and
  [Anthropic effort](https://platform.claude.com/docs/en/build-with-claude/effort).
  Earlier assessments can point to sources but cannot replace reading them in
  this run. The live CLI catalog reports availability and capabilities, not
  provider guidance.
  Cite URLs, retrieval dates, and publication/update dates when available.
  Distinguish provider advice, measured results, and inference.
- For optional timing evidence, follow the
  [shared invocation-budget boundary](../examples/ai-tools.md#invocation-budget).
  Intervals such as `updated_at - run_started_at` are run-level proxies; the
  outer AI step includes installation. Report each at its own boundary, not
  as invocation time. Compare only verified invocation elapsed time with the
  AI budget from that same attempt's executed contract. Without both, neither
  utilization nor model-related deadline pressure can be inferred.
- Assess **every workflow and AI invocation** individually, including implicit
  `default`, shared-profile consumers, and this evaluator's bootstrap `review`
  profile. Record current settings, deadlines, and owning guidance; explicitly
  identify workflows without AI. Explain retain/change decisions against task
  quality, tool use, reasoning, context, and completion reliability.
- Propose only focused profile, caller-wiring, and related documentation changes;
  new profiles are allowed. Preserve unrelated behavior and safety checks.
  Newer models, larger windows, and maximum effort are not inherently better.
  Repository-wide prompt/provider guidance is separate work.
- Use a small representative comparison when it resolves a real uncertainty.
  Give candidates the same fixed evidence and grade only the decisions they
  propose in their replies. Even in disposable repositories, give them neither
  write tasks (including saving results) nor tools that can make changes.
  If you cannot verify this before launch, omit the comparison and report the gap.
- Verify proposed settings against the profile schema, wrapper, and live catalog:
  policy-enabled model IDs, tool calls, supported reasoning or Fusion tier values,
  boolean context selection, and positive evidence for any long-context tier.
  The wrapper forwards `reasoningEffort` as `--reasoning-effort`, or `--fusion-tier` for
  [Fusion profiles](../examples/ai-tools.md#opt-in-fusion-profiles); other models
  without configurable reasoning need a separate wrapper change. Provider API
  options do not establish CLI support.
- Check caller compatibility by inspection only, even when Factory and target
  revisions match. Never run `scripts/check.sh` or other analyzed code, including
  copies of the launcher. Report what remains untested.
  Check all profile references, including implicit `default`, direct `scripts/ai.sh`
  calls, shared callers, and proposed wiring. They must resolve, with valid YAML
  and unchanged permissions, triggers, and deadlines. Follow the
  [test-value policy](../../AGENTS.md#test-value-and-verification).

## Publish and report

- **Before opening the first issue**, finish discovery, complete all required
  research, and record a decision for every workflow and AI invocation, even
  when keeping the current model. Then recheck the default SHA. If it changed,
  reread affected configuration, callers, and guidance and reassess which
  decisions still apply before publishing. Never claim unread revisions.
- If required research is missing or unverified, open no issues. Mark the
  report **partial**, name the unanswered question, and keep independently
  supported decisions.
- Keep coupled profile/caller changes in one issue. Include context,
  before/after settings, affected workflows and rationale, source
  permalinks at the evaluated SHA, dated evidence, compatibility checks and limits,
  dependencies (or "none"), and the run-attempt URL.

Include in the report:

- **Outcome:** empty or failed discovery, missing capabilities, and research
  gaps are partial results, not evidence that no change is needed.
- **Evidence:** host run-attempt link, trusted `FACTORY_REPOSITORY@FACTORY_SHA`,
  target repository and exact evaluated SHA, CLI version, discovery time, model IDs
  and policy/capability evidence, dated sources, unavailable models, conflicts, gaps,
  and API invocation evidence (endpoint/operation, credential role, and outcome,
  including the first optional lookup). Use role/variable names, never token values;
  distinguish any credential deviation from later compliant calls.
  Report discovery and inference bindings separately for each client launch.
  Without evidence from that launch, mark the binding unverified. Neither a
  tool shell's environment nor a later prompt verifies discovery.
- **Optional timing sample:** Count successful and failed reads by operation
  (run metadata, job lists, logs). Report verified skips, such as attempts with
  no eligible step, separately from failed lookups. Only verified invocation
  times count toward sample sizes and statistics; exclude failed log reads and
  logs without the budget notice. Reconcile read counts with per-workflow sample
  sizes by explaining skips and other exclusions. Mark unsupported counts and
  outcomes unknown.
- **Catalog compatibility:** Report how many profiles you checked and how many
  had a listed model. Limit each capability claim to profiles with supporting
  catalog evidence. Name the profiles using each unlisted ID. Absence alone
  leaves their capabilities and live behavior unverified, not failed.
- **Decisions:** a row per workflow/invocation with current
  profile/model/reasoning/context settings, retain or proposed settings,
  rationale/evidence, and constraints. Explicitly identify workflows without AI.
  In each profile rationale, cite the verified invocation time and budget or
  mark AI utilization and model-related deadline pressure unverified there.
  Other evidence can still justify retaining or changing the profile.
- **Follow-up:** checks actually run and their limits.

Research and capability checks do not prove comparative quality or model-request success.
Verify credential use and failed-read handling in an eligible evaluator invocation,
including optional run-history reads when exercised. Report unexercised paths
and unavailable outcomes.

## Permissions and trust

- Keep ambient App `GH_TOKEN` for every GitHub operation, including Actions
  run/job/log reads and permission probes. The built-in token has no Actions
  access here. Report failed reads and evidence gaps.
- Use the built-in token only for configured model discovery and inference.
  Launch each client subprocess with `COPILOT_GITHUB_TOKEN="$GITHUB_TOKEN"`.
  Selecting another variable such as `COPILOT_SDK_AUTH_TOKEN` instead is a
  deviation even with the same token.
- Outside configured setup, run the installed CLI and temporary code only for
  read-only discovery and the non-mutating comparisons above. Use `RUNNER_TEMP`
  for code, data, and candidate configurations. Never execute analyzed/downloaded
  source, install project dependencies, or benchmark candidates with write access.
