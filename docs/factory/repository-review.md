# Review the whole repository

From the first GitHub lookup through the final report, follow the
[shared findings rules](findings.md).
[Repository review](../../.github/workflows/repository-review.yml) has no Actions
access; run-history analysis belongs to [diagnostics](workflow-diagnostics.md).

## Review scope

- Review the full `TARGET_ROOT` snapshot of `TARGET_REPOSITORY` at
  `github.workflow_sha` from scratch. Preserve target project instructions.
- Record the reviewed commit and get its file list and count from the Git tree:
  `git -C "$TARGET_ROOT" ls-tree -r --full-tree --name-only -z <reviewed-commit>`.
- Account for every file, including exclusions, as fully read, partially read,
  or unread/unreadable. The counts must add up to the tree total.
- Count only content actually inspected. Listings, samples, filtered or
  truncated output, planned reads, and successful exits are not full reads.
  Read missing content or report incomplete analysis with the remaining
  paths/ranges and reasons.
- If read evidence is missing or folded, report that limit: it proves neither
  full coverage nor that a read never happened.
- Report distinct, evidenced, actionable improvements, not speculation, style
  churn, or unnecessary refactoring. Follow the [test-value policy](../../AGENTS.md#test-value-and-verification).
- Apply the [shared improvement loop](../../AGENTS.md#improvement-loop) to the source
  assessment and recommendations, using the [simplicity criteria](pr-review.md#simplicity).
- Look for ways to aggressively simplify workflow prompts and agent guides.
  For example, replace a checklist with its goal and constraints, consolidate
  overlapping rules in the guide that owns them, or drop whole procedures
  the model can infer. Explain why each proposal should work in most cases,
  what could go wrong, and how it would show up in a run. Accept the risk
  of occasional mistakes only if they're visible, reversible, and cheap to fix.
  [Workflow diagnostics](workflow-diagnostics.md#expected-versus-observed-outcomes)
  can suggest fixes but may miss failures.
- Run code, tests, or focused experiments when useful to verify a concrete
  question, including copied/adapted snippets and synthetic-input probes.
  Apply the [check safeguards](review-checks.md), including to required dependency
  installs. Ordinary queries over fetched evidence remain allowed.
- Use authenticated coordinator reads to gather relevant evidence, not to test
  access. Name the credential role and operation behind each access claim:
  one App's result does not establish another's access. Without authorized
  evidence from the role in question, report its access as unverified. Do not
  probe unrelated jobs, switch credentials, or request broader permissions.
- Before publishing, check the current default revision. If it advanced, confirm
  each finding still applies; do not claim coverage of newer commits.

## GitHub and Copilot feature research

Alongside the full-source review, investigate new or changed GitHub and GitHub
Copilot capabilities that could simplify Factory:

- Use current official [documentation](https://docs.github.com/) and
  [GitHub announcements](https://github.blog/changelog/). Cite source URLs,
  retrieval dates, and publication/update dates when available.
- Ground each opportunity in the reviewed source: identify the complexity it
  removes, behavior and safety contracts it preserves, and migration costs or
  trade-offs. Newness alone is not a benefit.
- Check applicability to Factory's product/CLI/API surface, release status,
  plan/policy, authentication, and permissions. Distinguish documented support,
  observed availability, and assumptions; an announcement for another surface
  does not establish support in Factory.

## Findings and duplicate prevention

Before selecting each proposal for publication, even in a batch:

- Judge the change as if implemented. It must not expand permissions, change
  token roles, or weaken approvals, safety checks, required evidence, or
  receipts. Shortening a receipt rule is fine; losing proof of what was posted
  or where is not. Don't rely on triage to ask the owner for an exception.
- Finish inspecting the evidence the proposal depends on. Read relevant issue
  and PR bodies, comments, reviews, and inline replies in full. Establish what
  prior work covered, what was decided and why, including later explanations.
  Retrieval, excerpts, and summaries cannot replace inspection. If parsing,
  filtering, or rendering fails, recover and inspect the primary content from
  saved data or another authorized representation.

If either check fails or is unfinished, defer that proposal and report the
safeguard at risk or the missing evidence. Still publish other findings that
pass both checks under the [shared publication rules](findings.md#publication).
Include impact, source permalinks with lines at the reviewed commit, and the
producing run attempt URL in each issue.

## Reporting and verification

Report **completed with findings** or **completed with no new findings** only
after verifying the entire review, including feature research. The review is
**incomplete** if required inspection remains unfinished or you published a
finding before it passed both checks, even if later reads support it.

Include:

- Target repository and reviewed commit link, separately from the Factory
  tooling revision; exact-tree tracked-file total and reconciled full/partial/unread
  counts, with remaining paths/ranges, exclusions, and evidence gaps. Tie coverage
  claims to the invocation's read operations and returned content/ranges,
  not just a list of intended reads.
- Prior-work inspection: if you saw only an excerpt, even from a successful
  fetch, inspect the rest or report a partial read. Identify what remains
  unread and which conclusions depend on it. Count inspected conversation
  comments, reviews, and inline replies separately. Record processing failures
  and recovery.
- Feature research: dated sources, capabilities considered, applicability, and
  decisions. Missing research is not evidence that no opportunity exists.
- For each check or experiment, report the inputs, observed result, and limits.
  Credit the [credential and runner command-file exclusions](review-checks.md)
  only when that invocation shows they were applied. If they were missing or
  unverified, say so alongside the result.

Later coverage checks must reconcile reported counts and completion claims with
the exact reviewed tree and retained read evidence. Local report writes, `cat`,
or comparisons do not prove coverage accuracy.
