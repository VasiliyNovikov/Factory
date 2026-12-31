# Learn from owner feedback

From the first GitHub lookup through the final report, follow the
[shared findings rules](findings.md). Only production uses the Factory App
and creates issues. The [staged shadow](#staged-shadow-experiment) is read-only.

[Owner feedback learning](../../.github/workflows/owner-feedback.yml) looks for
recurring owner preferences that reveal gaps in instructions, docs, or prompts.

No Actions access. Read-only queries are allowed; use `RUNNER_TEMP` for temporary
data. Never execute analyzed or downloaded code. Install no dependencies outside
configured setup.

## Assess

- Verify the human owner's account ID from live target metadata; report ambiguity.
  Names, quotations, bot summaries, and others' edits do not establish authorship.
- Cover feedback created or edited in the **90 days ending at analysis start**:
  issue/PR bodies, discussions, submitted reviews, and inline comments/replies,
  including others' targets and older/closed/merged work. Search results and parent
  timestamps alone cannot prove coverage.
- Include verified owner edits regardless of who wrote the original. Compare
  each owner-edited version with the one immediately before it and attribute
  only what changed. If the history is inconclusive, say what cannot be attributed.
- Attribute replies, thread resolutions (`resolvedBy`), and PR merges (`mergedBy`)
  separately. Credit the owner with a resolution only if the resolver's account
  ID matches the verified owner ID. Report an unverifiable resolver as unknown.
- Read full relevant discussions, threads, and edit/deletion histories, including
  older context and later replies, under the [pagination rules](../../AGENTS.md#github-cli-pagination).
  If a read shows only excerpts, inspect the omitted relevant text before calling
  the discussion fully read.
- Save each verified page and its cursor or terminal status in `RUNNER_TEMP`
  as it arrives, for this run only. After a failure, reuse still-current pages
  and refresh stale or uncertain evidence. Resume each unfinished connection,
  including nested histories, from its last verified cursor.
- Fit reads and retries within the [invocation budget](../examples/ai-tools.md#invocation-budget)
  and the installation's [shared GraphQL quota](https://docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api),
  not just per-query limits. Use GraphQL response headers even on errors;
  REST `/rate_limit` can disagree. Recheck the estimated cost of remaining
  work against the lowest point balance whose reset time hasn't passed.
  Honor retry delays and leave room for verification and reporting.
- Read current remote default guidance and linked decisions/outcomes in
  `TARGET_REPOSITORY` with `gh`, not the setup snapshot. Keep active tooling and
  policy in `FACTORY_ROOT`; read target project instructions at the evaluated revision.
- Require **two independent owner examples** and a durable, still-actionable gap.
  Check contrary evidence/resolutions; exclude one-off, superseded, or addressed
  requests. Repeated replies and edited versions of one request count as one source;
  quotations are not independent examples. Do not duplicate already-clear rules.
- Follow [provider-research guidance](../../AGENTS.md#ai-led-work), citing retrieval
  and available publication/update dates.

## Publish

- Before each finding, reread cited feedback and recheck the default SHA; reconcile
  edits, deletions, and drift. Incomplete recurrence, applicability, or duplicate
  evidence blocks publication of that finding. Report remaining coverage gaps;
  do not claim unread revisions.
- When provider research applies, cite current sources with dates in the draft
  finding and explain why they support the proposed change. General advice can
  suffice if you show why it applies to the affected models. If required evidence
  is missing, withhold that finding and name the gap in the run report rather
  than deferring the research to implementation.
- For each cohesive finding, include the preference, original feedback links
  and dates, context and contrary evidence, gap, owning files and source
  permalinks at the evaluated SHA, dependencies (or "none"), and run-attempt URL.

## Report

- Host run-attempt URL, trusted `FACTORY_REPOSITORY@FACTORY_SHA`, target repository
  and evaluated default SHA, owner ID, UTC window, discovery methods, terminal
  pages, counts by surface, coverage of both owner-authored material and owner
  edits to others' content, and unavailable history.
- On every production run, report the root session's `maxPromptTokens` from
  `${COPILOT_HOME:-$HOME/.copilot}/session-state/<root-session-id>/events.jsonl`
  or say it's unavailable. Operators choose the [comparison baseline](#compile-and-try)
  later, and production does not upload the file.
- Report discussion coverage separately from discovery counts and terminal pages.
  Link each partially read discussion and say what remains unread and how that
  limits the conclusion.
- Patterns, supporting/contrary feedback, guidance assessment, provider evidence
  and limits, and checks. Improvement claims need comparative evidence.

## Staged shadow experiment

**Preview only. Do not make any GitHub mutation.** The manual, default-branch
[caller](../../.github/workflows/owner-feedback-shadow.yml) shares production's
`owner-feedback` concurrency and calls the [gh-aw analysis](../../.github/workflows/owner-feedback-shadow.md)
at the same commit.

Use only the built-in token for repository reads and inference, including in
native tasks. Do not pass or inherit repository secrets, use environments, or
add App or writable fallback credentials. Only `activation` and `conclusion`, not the agent,
get `id-token: write`. [OIDC](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-cloud-providers#adding-permissions-settings)
lets them authenticate to external services, not write to the repository.

The caller supplies the `review` profile pinned at `github.workflow_sha`. Match
production's model, effort, context and tool exclusions. Do not use aliases,
routing, fallback models or extra sessions. The [wrapper](../../scripts/owner-feedback-shadow.cjs)
runs the native harness under `timeout` and shares one 30-minute `AI_DEADLINE_UTC`
with [native tasks](../examples/ai-tools.md#nested-ai-invocations).

### Assess and preview

Follow [Assess](#assess) for the 90 days ending at `SHADOW_WINDOW_END`.
Save pages and cursors in gh-aw's temporary folder instead of `RUNNER_TEMP`.
Use target guidance at `SHADOW_TARGET_SHA`. Verify that default SHA before
analysis and recheck it and cited feedback before finishing.
`min-integrity: none` permits reading all authors, not bypassing
[participant approval](participant-approval.md). Use only configured research
domains. Report denied or filtered reads as gaps, never empty results.

Before staging a finding, apply the evidence, all-state reconciliation and
finding-body requirements in [Publish](#publish) and the
[shared publication rules](findings.md#publication).

Follow [Report](#report) and the [shared retention rules](findings.md#final-reports-and-retention).
Include the caller attempt, inputs, deadline, duration, network/API failures
and the root session's actual CLI and profile settings. Report each task's ID,
assignment and final status.
After the report and all tasks are complete:

- Stage at most one new, unlabeled `create_issue` preview if the revision
  still matches and the finding meets all evidence requirements.
- End with `report_incomplete` for drift, failures or missing evidence, even
  alongside a supported preview. Use `noop` only for complete coverage with no finding.

Keep threat detection on and diagnostic issue writers off.

### Compile and try

Use **gh-aw v1.4.8** and regenerate the lock file rather than editing it.
In Factory, compile offline: even with `--no-check-update`, gh-aw
[checks the CLI release age anonymously](https://github.com/github/gh-aw/blob/8320375318b28229673a6b518c5208d774f7f30c/docs/src/content/docs/reference/engines.md?plain=1#L132-L150).
Verify the pinned Copilot CLI release meets the three-day minimum separately
with the [worker's authorized API credential](github-app.md#api-evidence-credentials).

```sh
gh aw compile owner-feedback-shadow --action-mode release \
  --action-tag 8320375318b28229673a6b518c5208d774f7f30c --no-check-update
./scripts/check.sh
```

After merge, run **Owner feedback shadow** with the live default's full
`expected_sha` and a non-future `window_end` (`YYYY-MM-DDTHH:MM:SSZ`). For a
matched comparison, use a retained production run's revision and analysis start.
Its [reported](#report) `maxPromptTokens` must match the shadow root session's
`events.jsonl` value; a matching `contextTier` alone is insufficient. Recheck
both `engine.env` limits when the profile or CLI changes.

Inspect the full live attempt and artifacts for read-only access, no inherited
secrets or unintended writes, and complete provenance and reports. Check the
root session's settings against the pinned profile and each task's full result
against its assignment and revision. Missing records or usage are gaps, not
evidence of success or savings.
Compare findings, coverage, duration and usage with the baseline. Measure setup,
detection, rendering and artifacts separately from analysis.

Neither offline checks nor previews verify live publication, authorship, labels
or recovery. A trusted publisher with a cross-job deadline and any migration
require a separate decision.
