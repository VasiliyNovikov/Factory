#!/usr/bin/env bash
set -euo pipefail

# The push router inspects this evidence. The implementation worker reads it
# again under its own identity; neither viewer-specific fields nor CI belong here.
: "${GH_TOKEN:?repository token is required}"
[[ $1 =~ ^[1-9][0-9]*$ && $2 =~ ^[1-9][0-9]*$ ]] || { echo 'Expected ISSUE PR' >&2; exit 1; }
issue=$1 pr=$2
read_context() {
  gh api graphql -f owner="$TARGET_OWNER" -f name="$TARGET_NAME" -f branch="factory/issue-$issue" \
    -F issue="$issue" -F pr="$pr" -F threads="$1" -F replies="$2" -F query=@- <<'GRAPHQL'
  query($owner: String!, $name: String!, $branch: String!, $issue: Int!, $pr: Int!, $threads: Int!, $replies: Int!) {
    repository(owner: $owner, name: $name) {
      nameWithOwner owner { id login }
      defaultBranchRef { name target { oid } }
      pullRequests(headRefName: $branch, first: 1) { nodes { number } pageInfo { hasNextPage } }
      issue(number: $issue) {
        number state title ...Content parent { id } subIssues(first: 1) { totalCount pageInfo { hasNextPage } }
        labels(first: 100) { nodes { name } pageInfo { hasNextPage } }
        comments(first: 100) { nodes { ...Content url } pageInfo { hasNextPage } }
        timelineItems(first: 100, itemTypes: [COMMENT_DELETED_EVENT, RENAMED_TITLE_EVENT]) {
          nodes { ...Events } pageInfo { hasNextPage }
        }
      }
      pullRequest(number: $pr) {
        number state title ...Content headRepository { nameWithOwner }
        headRefName baseRefName baseRef { target { oid } }
        headRef { target { oid ... on Commit {
          tree { oid } parents(first: 3) { nodes { oid } pageInfo { hasNextPage } }
        } } }
        labels(first: 100) { nodes { name } pageInfo { hasNextPage } }
        comments(first: 100) { nodes { ...Content url } pageInfo { hasNextPage } }
        reviews(first: 100) { nodes { ...Content url state submittedAt } pageInfo { hasNextPage } }
        reviewThreads(first: $threads) {
          nodes {
            id isResolved resolvedBy { login }
            comments(first: $replies) { nodes { ...Content url } pageInfo { hasNextPage } }
          }
          pageInfo { hasNextPage }
        }
        timelineItems(first: 100, itemTypes: [COMMENT_DELETED_EVENT, RENAMED_TITLE_EVENT]) {
          nodes { ...Events } pageInfo { hasNextPage }
        }
      }
    }
  }
  fragment Identity on Actor { __typename login ... on Node { id } }
  fragment Content on Comment {
    id author { ...Identity } body createdAt lastEditedAt editor { ...Identity }
    ... on Minimizable { isMinimized }
    userContentEdits(first: 50) {
      nodes { id editedAt editor { ...Identity } diff deletedAt deletedBy { ...Identity } }
      pageInfo { hasNextPage }
    }
  }
  fragment Events on Node {
    ... on CommentDeletedEvent { actor { ...Identity } deletedCommentAuthor { ...Identity } createdAt }
    ... on RenamedTitleEvent { actor { ...Identity } previousTitle currentTitle createdAt }
  }
GRAPHQL
}

# GitHub charges for nested connection bounds even on small PRs.
snapshot=$(read_context 30 10)
if jq -e '.data.repository.pullRequest.reviewThreads |
    .pageInfo.hasNextPage or any(.nodes[]?; .comments.pageInfo.hasNextPage)' <<< "$snapshot" > /dev/null; then
  snapshot=$(read_context 100 50)
fi

# Keep branch names and approval evidence stable. The worker checks the live
# revisions separately: the head changes on update and the base can advance.
digest=$(jq -ceS '
  .data.repository | del(.pullRequest.headRef, .pullRequest.baseRef, .defaultBranchRef.target)
' <<< "$snapshot" | sha256sum)
jq -ce --arg digest "${digest%% *}" '
  .data.repository | select(.issue and .pullRequest) |
  if [.pullRequests.nodes[].number] == [.pullRequest.number] and
     (.defaultBranchRef.target.oid | type == "string" and test("^[0-9a-f]{40}\\z")) and
     .pullRequest.baseRef.target.oid == .defaultBranchRef.target.oid and
     .issue.parent == null and .issue.subIssues.totalCount == 0 and
     all(.. | objects | select(has("pageInfo")); .pageInfo.hasNextPage == false)
  then . + {base_context: $digest} else . end
' <<< "$snapshot"
