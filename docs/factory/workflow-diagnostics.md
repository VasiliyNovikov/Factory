# Diagnose workflow runs

From the first GitHub lookup (including current-run metadata) through the
final report, follow the [shared findings rules](findings.md) and
[API evidence credential rules](github-app.md#api-evidence-credentials).
Use command-scoped `GH_TOKEN="$GITHUB_TOKEN"` for read-only Actions endpoints only.

[Workflow diagnostics](../../.github/workflows/workflow-diagnostics.yml) analyzes
only Factory's own run history. Neither the coordinator nor its tasks may execute
analyzed code. Diagnostics does not replace workers' live eligibility, verification,
or receipt checks.

## Scope and investigation

- Find evidenced fixes, optimizations, or improvements, including in successful runs.
- The first invocation records a boundary with **no analysis or findings issues**.
- Later windows run from the preceding default-branch scheduled/manual invocation
  to the current one, regardless of the preceding conclusion. Non-default dispatches
  do not set boundaries.
- Include the preceding diagnostics run; inspect the current one next time.
  Retries use the original invocation times.
- Include older runs updated in the window, looking back 90 days before its start
  for creation dates. Do not shorten the main interval.
- Inventory all workflows, branches, and outcomes, including only runs whose
  `head_repository.full_name` matches this repository.
- Record fork/unknown-origin runs as excluded. Do not fetch their logs, artifacts,
  revisions, or related PR code/diffs.
- Use parallel read-only native assessment tasks per workflow, with the same
  scope and token rules and the [model binding](#assessment-model-binding) below.
  Wait only until the shared investigation deadline, then consolidate available
  findings and report missing results as coverage gaps. Choose needed evidence
  from jobs, attempts, logs, code, and discussions; handle pagination and API limits.

Failed windows are not replayed automatically:
the boundary is the preceding invocation, not the last successful analysis.
Rerun the original invocation to retry. API failure is not empty history or initialization.

## Assessment model binding

The diagnostics coordinator and every assessment task select `default` from
[model configuration](../../.github/model-config.json) at `github.workflow_sha`.
Launch native tasks with explicit `default` profile parameters using the
[shared nested launch rule](../examples/ai-tools.md#nested-ai-invocations).
Use this binding for all diagnostics delegation, not CLI subagent defaults.

Give each task the assigned workflow/run attempts, applicable
contract and evidence references, shared investigation and child deadlines, and
this guide's assessment rules. Explicitly require read-only analysis: tasks must
not delegate further, execute analyzed code, edit the repository, change GitHub
state, or write to runner command files.
The task returns findings, evidence, and coverage gaps to the
coordinator; it must not run the coordinator's publication steps.

Run these tasks in parallel under the shared rule, with child deadlines before
the shared investigation cutoff.

Verify coordinator settings from `session.start` and each task's settings from
the agent-correlated runtime evidence described in the shared rule. Inspect the
complete available event history before final reporting and do not delegate
further after that check. Account for every native task against its assignment
and trusted profile: expected first-level assessment events are valid, while
unassigned tasks or further delegation by an assessor are coverage gaps for the
affected work. The coordinator's matching `session.start` alone does not bind
its children. Missing/incomplete history, unverified delegation, mismatched
settings, failed tasks, and incomplete results cannot establish full coverage.

## Expected versus observed outcomes

- Budget investigation within the remaining shared
  [invocation budget](../examples/ai-tools.md#invocation-budget).
  Set a shared investigation deadline that reserves time for consolidation,
  duplicate checks, issue creation and verification, and final reporting.
  Assessment tasks must return findings and coverage gaps by that deadline;
  stop further investigation then, even if coverage is incomplete.
- Keep the full history inventory, but bound detailed assessment. Group work by
  workflow and established contract revision, reusing shared contract evidence
  where valid. Prioritize failures/timeouts, distinct skips and handoffs, and the
  first runs after contract or model profile changes, including the first batch
  (such as a [multi-PR push](issue-implementation.md#native-push-updates)).
  Check invocation time and credits for changed profiles. Sample repetitive
  successes within the remaining investigation budget.
- For each assessed run/attempt, identify the workflow, prompt, and owning guidance
  revisions it actually used, plus the target revision when different. Determine
  expected behavior from those contracts, not today's default branch or an assumed
  meaning of `head_sha`. If the applicable contract cannot be established, report
  the evidence gap.
- Compare observed execution and relevant GitHub outcomes with those expectations,
  including successful runs, expected skips, and handoffs. Use jobs, logs, available
  summaries, and read-only GitHub evidence to assess required steps and receipts,
  actions taken or correctly avoided, and downstream results. Dispatch acceptance
  is not completed work; distinguish later state changes from the run's effects.
- Support conclusions with run-attempt, contract/target revision, and outcome links.
  Separate supported expected behavior, concrete discrepancies, unavailable evidence,
  and unexercised paths. A green exit or receipt proves only what it checks; missing
  evidence proves neither correct behavior nor a defect. Unexercised paths limit
  coverage, rather than automatically warranting findings.
- Keep retrospective evidence and gaps in run reporting, not accumulating
  deferred-verification checklists in source docs. Investigate actionable
  discrepancies through the existing findings path below, within the same history,
  origin, read-only-analysis, and publication boundaries.

### Self-review gaps

For assessed independent-review findings, explain why actionable issues survived
[internal self-review](issue-implementation.md#internal-self-review). Link each
[verified reviewed SHA](routing-policy.md#feedback-verification) to its
implementation attempt and internal task, then compare candidate, published, and
reviewed trees and both reviews' contracts, context, findings, dispositions, and
verified model settings; matching models guarantee neither matching coverage nor
findings. Distinguish misses or unfixed findings from later code/context changes,
absent/incomplete/exempt self-review, and disputed/invalid findings. Differing
results alone are not a new finding.

## Time-budget utilization

Within the same history window, eligibility rules, and investigation deadline,
treat roughly **50% average utilization** as a headroom goal, not a per-run cutoff
or reason to slow work.

- Group comparable workloads by workflow and executed contract. Resolve historical
  action `budget` or job/step `timeout-minutes`, including defaults/expressions,
  and measure at that boundary. AI timings exclude checkout, installation, and
  later receipts; job timings include setup/completion but not queueing. Do not
  mix boundaries or substitute today's limits or outer composite-action duration
  for missing invocation evidence.
- Report sample size, mean elapsed/budget, runtime spread, and near-limit/timeout
  counts with run-attempt links and the near-limit criterion. Separate verified
  substantive completions from skips, failures, cancellations, unfinished work,
  and unknown timings. Only verified completions justify reductions; green exits
  alone do not.
- Confirm timeouts with termination evidence, following the
  [shared log guidance](actions-logs.md); a cancellation or exit status alone is
  insufficient. Report timeouts separately as lower bounds on needed time.
  Distinguish AI-budget pressure from enclosing limits, hangs, and fixable failures;
  check job/runner headroom separately.
- Recommend resizing for persistent substantial underuse or recurring near-limit
  runs/timeouts, accounting for variability and all work within the boundary,
  including AI-owned checks, publication, and reporting. Sparse, mixed, or missing
  evidence does not justify resizing. Use the [findings path](#findings-and-reporting)
  with a proposed value and boundary, rationale, evidence, and the owning caller
  input or historical timeout plus shared budget guidance.

## Findings and reporting

- File on the first occurrence if the problem caused wrong, lost, duplicate, or
  incomplete work; wasted significant time or quota; crossed a security,
  permission, or approval safeguard; or showed that runs interpreted the same
  rule differently.
- Otherwise, mark the problem **held** in the run report with evidence links.
  This includes a reporting error that did not change the outcome. Carry
  forward unresolved holds and their links from the last available final report.
  File when the same underlying problem occurs in a different run, citing both
  runs. Retries of the same run and repeated mentions do not count.
- Include evidence links, impact, and `<!-- factory-diagnostics:RUN_ID:ATTEMPT -->`
  in each issue using this run's ID and attempt.

Include in the report:

- **Coverage and outcomes:** history window, selection rationale, per-workflow
  expected-versus-observed conclusions with evidence links, budget-utilization
  results and sizing decisions, per-workflow assessed/total run-attempt counts,
  exclusions, and self-review gap conclusions.
  Identify partially assessed and unassessed runs/attempts with links or clearly
  defined linked groups, explaining their coverage gaps.
- **Execution binding:** trusted workflow revision, installed CLI version, resolved
  coordinator and assessment-task model, reasoning effort, and context tier;
  assignments, root session/task IDs, terminal statuses, settings evidence, and
  delegation-check results. Record unexpected delegation and available agent
  settings with the originating session/task ID and affected work.
  Retain [API invocation evidence](github-app.md#api-evidence-credentials).
- **Status and failures:** distinguish initialization, completed analysis, and
  incomplete analysis. For initialization, report no assessments launched rather
  than verified execution. Unassessed runs/attempts, including sampling omissions,
  mean incomplete analysis; do not extrapolate a sample to the whole window.
  Unexpected delegation, mismatched or unverified settings, and unverified
  delegation checks are coverage gaps.

### Interrupted coordinators

The CLI's background-task drain is not the shared investigation deadline.
A service error can end the coordinator's turn while outstanding work is still
draining; waiting longer does not guarantee another turn or a final report.

Before launching assessments, append an explicitly **incomplete** checkpoint to
`GITHUB_STEP_SUMMARY` using the report fields above: retain known scope, assignments,
settings evidence, and pending work; leave unverified task completion, binding,
and publication unknown. Update it at consolidation and around publication,
recording intended findings before creation and verified issue links afterwards.
Preserve earlier evidence and make each checkpoint's phase clear. These are
partial reports, not proof that the final CLI response reached the log.

If the coordinator can still act after an error, request outstanding assessments
to stop, consolidate available evidence, and report the failure and coverage gaps
without claiming unverified cancellation or replaying mutations. On any earlier
step failure or job cancellation, the workflow also attempts an interruption
notice directly to its log and a separate step summary, without rerunning AI or
creating issues. The notice preserves failed/incomplete status; it cannot recover
missing assessment histories, verify process cleanup, or replace the AI-owned report.

Hard cancellation, runner loss, or summary-upload failure can prevent that notice
or checkpoint retention. A missing final report never establishes that no issues
were created; retries still require the [duplicate checks](findings.md#publication).
