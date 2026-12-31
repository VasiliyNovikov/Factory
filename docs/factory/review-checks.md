# Local checks during reviews

[PR review](pr-review.md#local-checks) and
[repository review](repository-review.md#review-scope), plus
[implementation self-review](issue-implementation.md#internal-reviewer-contract),
set what may run. All use these safeguards:

- Before running a check, inspect the exact check and the code it invokes at
  the reviewed revision. If the tool record doesn't already show those source
  reads, omit the check and report what's missing. Matching patches, file lists,
  passing results, and later reads don't establish prior inspection.
- For each runtime claim, verify that the experiment reproduced the reviewed
  revision's relevant settings and inputs or show why any differences don't
  affect that claim. Otherwise, report only what the fixture showed and what
  remains uncertain.
- Reject credential access, destructive actions, and external mutations.
  Unsafe or inconclusive checks and checks needing GitHub authentication are
  evidence gaps; never supply tokens.
- Prefer existing tools. Use temporary workspaces and clean up afterwards.
  Preserve the checkout (including its Git object database), guidance, and
  reviewed source. Checks such as `git merge-tree --write-tree` can write
  objects without changing the worktree or index. Confine object writes to
  independent, disposable storage under the exclusions below, or omit the
  check if it is optional.
- For read-only history inspection in a bare clone, explicitly select its Git
  directory for every command with `git --git-dir="$bare_repo" ...` or
  command-scoped `GIT_DIR`, not implicit discovery via `cd` or `git -C` alone.
  This works with `safe.bareRepository=explicit`; do not weaken that setting.
  Read the exact reviewed commit. A normal clone or linked worktree also works
  for read-only inspection. A worktree linked to the target shares its object
  database and does not isolate writes.
- Use `env -u` to remove `GH_TOKEN`, `GITHUB_TOKEN`,
  `COPILOT_GITHUB_TOKEN`, `GITHUB_OUTPUT`, `GITHUB_ENV`, `GITHUB_PATH`,
  `GITHUB_STATE`, `GITHUB_STEP_SUMMARY`, `GITHUB_ARTIFACTS`, and
  `GITHUB_ARTIFACTS_LIST` from every check and its descendants.
  This includes static validators, copied/adapted snippets, synthetic probes,
  and permitted dependency downloads and installs.
  Reading a diff for context is inspection. Read-only validators such as
  `git diff --check` require the same ten exclusions as checks that write.
  Omit an optional check rather than run it without them.
  Never pass credentials or command-file paths through arguments or files, or
  reintroduce them inside a check.
- Keep ordinary source/evidence reads, authenticated GitHub operations, model
  access, publication, and reporting in the coordinator. Do not source the
  check shell or strip the coordinator's environment globally.

For example, this prints a test message from a check shell:

```sh
(
  exec env -u GH_TOKEN -u GITHUB_TOKEN -u COPILOT_GITHUB_TOKEN \
    -u GITHUB_OUTPUT -u GITHUB_ENV -u GITHUB_PATH -u GITHUB_STATE \
    -u GITHUB_STEP_SUMMARY -u GITHUB_ARTIFACTS -u GITHUB_ARTIFACTS_LIST \
    bash -euo pipefail -c 'printf "%s\n" "test"'
)
```

The `printf` command is only a placeholder. Replace it with the inspected checks
for the review and run from the source workspace; all ten exclusions remain
required. The subshell keeps `exec` from replacing the coordinator.
For compound commands, pipelines, and installation steps, strip variables from
the entire shell, not just the first command or pipeline stage.

Removing variables prevents accidental inheritance, not same-runner access to
credentials or runner files. These are behavioral rules, not a sandbox.
