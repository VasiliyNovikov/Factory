# Learn from owner feedback

From the first GitHub lookup through the final report, follow the
[shared findings rules](findings.md).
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
- Report discussion coverage separately from discovery counts and terminal pages.
  Link each partially read discussion and say what remains unread and how that
  limits the conclusion.
- Patterns, supporting/contrary feedback, guidance assessment, provider evidence
  and limits, and checks. Improvement claims need comparative evidence.
