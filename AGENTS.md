# Repository guidance

## Working style

- Prefer small, focused changes without sacrificing correctness, quality, clarity,
  or maintainability. Use clear names and structure; avoid unrelated edits,
  duplication, and needless abstractions.
- Keep tightly coupled work together. Split code, docs, workflows, or tasks only
  when it improves understanding, review, or independent delivery.
- Give issues and PRs a bounded scope, verifiable acceptance criteria, and explicit
  dependencies. Use native sub-issues for independent work; the parent tracks the
  outcome instead of duplicating child work in a PR.
- Keep decisions in the component that owns them. Reuse existing logic and
  contracts rather than spreading implementation details across boundaries.
- Prefer existing tools and native GitHub features. If an AI worker can make a
  decision and verify the result, leave it to the worker. Add scripts, workflow
  steps, or other orchestration only for work the AI can't do itself (such as
  payload-only filters before startup) or for critical performance or complexity
  needs. Saving AI sessions, time, or tokens alone isn't enough. Keep required
  safety checks, receipts, and offline checks. Remove unnecessary mechanisms
  rather than renaming them.

## AI-led work

- State goals, when to act, hold, or skip, constraints, and verifiable outcomes. Let
  capable models choose how to meet them with the available tools and context;
  design for future improvements without weakening permissions, safety checks,
  or result verification.
- Every AI session has a time budget. Follow the shared
  [invocation-budget guidance](docs/examples/ai-tools.md#invocation-budget),
  including its subtask, verification, and reporting requirements.
  When delegating, also follow the
  [shared nested launch rule](docs/examples/ai-tools.md#nested-ai-invocations).
- Do not expand already-clear requests; add only missing context or decisions
  needed to act and verify. Keep detailed requirements in the owning guidance
  document and link to it instead of repeating them; prompts supply only the task
  and run-specific context.
- Prescribe procedures only for a required contract, safety boundary, or known
  failure.
- Strengthen shared rules when review reveals a gap, rather than adding a checklist
  per scenario. Consolidate overlaps without weakening required checks.
- When changing prompts or agent instructions (including workflow prompts, this
  file, and Factory guides), research current official recommendations for the
  affected models/providers rather than relying on memory. For shared Factory
  guidance, cover OpenAI and Anthropic plus other applicable providers. Assess the
  change against that research, distinguishing general advice from model-specific
  recommendations. In the PR or change report, link sources and summarize relevant
  conclusions and justified deviations; report unavailable research or unresolved
  conflicts without claiming verification. Provider advice never overrides
  repository permissions, token boundaries, trust rules, decision markers, or
  verification contracts.

### Improvement loop

During implementation, internal review, PR review, and repository review,
repeatedly challenge the current candidate and recommendations against the
principles above: can they be simpler, more concise, easier for people to read,
more AI-led, or clearer about what must be achieved rather than prescribing how?
Do this even when the result already seems good.

Act on concrete, beneficial improvements within the assignment and your role:
implementers refine the candidate; reviewers refine their assessment and
recommendations, not the reviewed source. Reassess after each refinement, including
whether the proposed improvement itself adds avoidable complexity. Preserve
intended behavior, quality, required evidence, and safety contracts; brevity alone
is not an improvement.

Apply the same loop to drafts before publishing issue/PR conversation comments,
PR review comments, or replies, including triage and implementation responses.

Stop refining when no concrete worthwhile improvement remains. Do not manufacture
edits or findings, impose fixed pass counts, expand scope, or add orchestration for
this loop. Stay within the [invocation budget](docs/examples/ai-tools.md#invocation-budget),
reserving time for verification and reporting. If required assessment or work
within your role remains unfinished at that boundary, report what is incomplete
rather than claiming a clean result.

## Writing docs and comments

- Be brief by default and use plain language in docs, issue/PR bodies, comments,
  and reviews. Include only useful scope, evidence, decisions, blockers, or next
  steps; avoid repeated context and process narration. Keep documentation aligned
  with the code and workflows.
- When adding a Factory workflow, include its [README](README.md) section and
  Mermaid diagram in the same PR; use judgment for CI-only checks.
- Durable docs, guides, and prompts describe current behavior and decisions; put
  change history (superseded approaches, change-specific issue/PR/run/commit
  references, per-change verification evidence) in PR descriptions, comments, or
  commit messages. Preserve README milestones, owning-guide links, durable
  verification requirements and limits, and required evidence links and markers
  in issue/PR bodies, comments, and reports.
- Lead with the outcome or request. Start AI-written PR descriptions, issue
  bodies, triage assessments, and other longer comments, reviews, or reports with
  a `## TL;DR` section: one or two short, plain-language sentences before supporting
  detail. Already-brief replies do not need a separate summary.
- When follow-up is in question, end the prose of an AI-written report,
  assessment, or decision with the recommended next step and who takes it, or
  say that nothing remains. If the owner must act, explain how Factory resumes
  afterward. A recommendation does not authorize extra work, new issues, or
  other changes.
- Retain required links, markers, checked revisions, verification results, and
  failure details. Concision must not hide uncertainty.
- Verify counts, rates, and timings against the source data. Say what each
  includes and excludes, and label proxies. Flag any figure you can't verify,
  or omit it if optional.
- Use descriptive headings and focused bullets when they help scanning. Group
  related conditions under a shared bullet; do not force short replies into a
  template.

## Repository map

This is an agentic software factory scaffold, with no application code or
toolchain yet. [README.md](README.md) tracks completed CI milestones.
Run `./scripts/check.sh` for [offline launcher checks](docs/examples/ai-tools.md#offline-checks)
under the [verification policy](#test-value-and-verification); live workflow
tests remain deferred.

Use the owning guide for each workflow's behavior, permissions, and verification:

| Area | Guidance |
|---|---|
| Factory host, target identity, and checkout separation | [Target context](docs/factory/target-context.md) |
| App identities and credentials | [GitHub App setup](docs/factory/github-app.md) |
| External requests and owner decisions | [Participant approval](docs/factory/participant-approval.md) |
| Event routing and dispatch | [Factory router](docs/factory/factory-router.md) |
| Shared worker eligibility and dispatch | [Routing policy](docs/factory/routing-policy.md) |
| Periodic lifecycle recovery | [Factory maintenance](docs/factory/factory-maintenance.md) |
| PR assessments | [PR review](docs/factory/pr-review.md) |
| Readiness and label handoff | [Issue triage](docs/factory/issue-triage.md) |
| Code, feedback, base merges, and sub-issues | [Issue implementation](docs/factory/issue-implementation.md) |
| Run-history analysis | [Workflow diagnostics](docs/factory/workflow-diagnostics.md) |
| Full source analysis | [Repository review](docs/factory/repository-review.md) |
| Model selection and improvement findings | [Model profile improvement](docs/factory/model-profile-improvement.md) |
| Recurring owner feedback and guidance findings | [Owner feedback learning](docs/factory/owner-feedback.md) |

Participant approval is AI-owned: non-owner (external) requests need scoped owner
approval; verified configured automation's own work is exempt under the shared
policy. Router/triage may request approval; this is not a pre-Copilot gate.
Workers recheck each request.

`$/.github/actions/target-context` checks out Factory tooling at `github.workflow_sha`.
Target code and project guidance stay separate. Only the Factory-local target is
enabled. Manual jobs skip non-default refs.
Eligible submitted reviews are the router exception: they run PR-merge-revision
code before merge, with the [documented risk](docs/factory/factory-router.md#accepted-risk-router-changes-can-run-before-merge).

Workflows share [`.github/actions/ai`](docs/examples/ai-tools.md#shared-factory-action)
from the pinned Factory checkout for installation and invocation. Target checkout,
credentials, Git identity, prompts, and receipt checks stay in callers.

[AI setup](docs/examples/ai-tools.md), [PR creation](docs/examples/create-pull-request.md),
and [issue creation](docs/examples/create-issue.md) are reusable documentation
snippets, not installed workflows.

## GitHub CLI pagination

For `gh api` REST reads with `-f`/`--raw-field` or `-F`/`--field`, pass
`--method GET` from the first request. [Fields otherwise select POST](https://cli.github.com/manual/gh_api).

When using `gh api --paginate --slurp`, filter the collected pages with external
`jq`. Do not combine `--slurp` with gh's `--jq` or `--template`; these options are
incompatible.

### GraphQL reads

Follow GitHub's [node limit](https://docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api#node-limit)
and [cursor pagination](https://docs.github.com/en/graphql/guides/using-pagination-in-the-graphql-api).

- For file-backed queries, use `gh api graphql -F query=@path`; `-F/--field`
  [reads the file](https://cli.github.com/manual/gh_api), while `-f/--raw-field`
  sends literal query text (`-f query='...'`) without loading `@path`.
- On every refresh, pass the query and all required variables with their
  declared types. `@include` skips fields, not variable checks. For
  `$includePR: Boolean!` and `$pr: Int!`, use `-F includePR=false -F pr=0`
  for issue-only reads. To include the PR, pass its actual number:
  `-F includePR=true -F pr="$pr_number"`.
- `Actor` exposes `login`, not `id`. For an actor's node ID, use an inline
  fragment from the first query: `author { login ... on Node { id } }`.
- Omit the unsupported `viewerCanComment` field on `Issue` and `PullRequest`
  from the first query onward. `viewerCanUpdate` checks edits, not comments.
  A schema error is a failed read, not a permission denial.
  Before commenting, check the
  [job's token permissions](docs/factory/github-app.md#use-the-app-in-a-workflow)
  and current restrictions such as `locked`. Don't infer App token grants
  from the repository's `viewerPermission` or REST `permissions`.
  Hold if access is unclear; never make a test write.
- Reuse verified schema information instead of unnecessary introspection. When
  discovery is needed, cap each introspection collection field (such as
  `__Type.fields` or `__Type.inputFields`) at two selections per request, including
  across aliased lookups, from the first request. Split larger probes into
  separate requests. These observed repetition limits are independent of the
  500,000-node connection limit.
- Keep every query, including the first, within 500,000 worst-case nodes across
  all nested and sibling connections, with `first`/`last` bounds of 1-100.
- Capture headers on every read (e.g. `gh api graphql --include`; parse the
  JSON body separately). Check `errors` even on HTTP 200. Apply
  [GitHub's retry timing](https://docs.github.com/en/graphql/overview/rate-limits-and-query-limits-for-the-graphql-api#exceeding-the-rate-limit)
  from the first rate-limit response. Honor `Retry-After` (seconds). With
  `x-ratelimit-remaining: 0`, also wait until after `x-ratelimit-reset` (UTC
  epoch seconds) before any GraphQL call. Neither REST `/rate_limit` nor a
  smaller query shortens the wait. For secondary limits, wait at least a minute
  if neither delay applies; cap retries and back off exponentially on repeats.
- Keep the same authorized identity. Retry only if the wait, full pagination,
  verification, and reporting fit the [invocation budget](docs/examples/ai-tools.md#invocation-budget).
  Otherwise hold dependent work and identify the missing history. Report the
  original failure and any recovery.
- Read all required bodies, discussions, reviews, inline replies, and edit/deletion
  histories. Verify every required connection reaches its terminal page using its
  own cursor, including each object's nested connections. `gh api graphql --paginate`
  [follows only the first `pageInfo`](https://github.com/cli/cli/blob/v2.101.0/pkg/cmd/api/pagination.go);
  a successful command does not prove complete pagination.
- Request `id` and `lastEditedAt` for every required issue or PR body, comment,
  review, and inline reply. Only an explicit `lastEditedAt: null` in a successful
  response with no conflicting evidence verifies an empty history for that ID.
  Fully paginate `userContentEdits` only for IDs with a `lastEditedAt` timestamp.
- Preserve the owning guide's evidence, freshness, and approval requirements.
  A failed read, missing identity, or other gap or conflict in required evidence
  blocks dependent work. None proves inactivity or justifies a skip.

## GitHub issue creation

When a Factory workflow is allowed to create issues:

- Before retrying uncertain creation, reconcile the attempt with fresh, fully
  paginated issue reads in all states. Search indexing alone cannot prove nothing
  was created. Never retry blindly or treat API errors as empty results.
- Verify each created issue's repository, `FACTORY_LOGIN` author, body, and URL
  through fresh reads. Keep the owning guide's additional checks, including
  creation labels and native relationships; leave later automation updates alone.

For repository review, workflow diagnostics, model profile improvement, and owner
feedback learning, also follow these findings-publication rules:

- Before each finding, reconcile issues and PRs in **all states**, including prior
  attempts, assessments, and other Factory findings. Paginate and inspect relevant
  discussions, resolutions, and adopted guidance; search alone is insufficient.
  Link covered work in the report without editing, commenting on, reopening, or
  replacing it.
- Hold a finding that would reverse an adopted decision until you have read the
  decision's rationale in full and have evidence that justifies reversing it.
  Cite both in the finding and explain what changed. Later reads can inform the
  report, not justify an issue already filed.
- For closed or rejected work, explain the materially new evidence; another
  occurrence is not enough. No new actionable finding means no new issue.
- Create issues **without labels** for normal [triage](docs/factory/issue-triage.md).
  Verify initially empty labels through fresh API reads; do not self-triage or
  change later labels or triage updates.

## GitHub Actions logs

For Actions-log reads in any Factory workflow, follow the
[shared log guidance](docs/factory/actions-logs.md) from the first needed read.
The calling workflow's guide still owns source eligibility, token selection,
permissions, and verification.

## Test value and verification

- The owning worker's execution permissions govern verification, including project
  checks and dependency installation. Shared check guidance grants no additional
  permissions. If verification would require prohibited source execution or
  dependency installation, use permitted evidence for the assessment and report
  runtime-dependent uncertainty instead.
- Before adding or requesting a test, name the requirement or credible regression,
  its observable outcome, and the gap in existing coverage. Use the smallest
  useful check with existing tools, not tests or dependencies for their own sake.
- Treat failures that surface immediately and visibly at runtime and are reported
  by [workflow diagnostics](docs/factory/workflow-diagnostics.md) as existing
  coverage; do not add or request checks solely to catch them earlier. Checks
  remain appropriate for silent or wrong-but-successful behavior, required safety,
  permission, and token boundaries, and failures diagnostics cannot detect or that
  are costly before detection.
- Test behavior or required contracts, not incidental wording, copied logic, or
  mock setup. Tests should catch the regression and survive harmless refactoring.
- Use static checks when the representation is the contract, such as a schema,
  protocol token, or permission. Mocked tests should exercise production logic
  and check outputs, side effects, or rejected operations.
- Preserve required checks and useful regression/safety coverage. Guidance-only
  changes may use direct inspection instead of wording-test suites.
- Missing-test findings must name the uncovered risk, observable behavior, and
  coverage gap.
- State what verification proves and its limits. Source assertions and mocks
  do not prove AI adherence or live end-to-end GitHub behavior.
