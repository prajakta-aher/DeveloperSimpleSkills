#!/usr/bin/env bash
# List the latest open, non-draft PRs that nobody has approved or requested changes on,
# in repos you own or were added to as a collaborator.
# Usage: pending_reviews.sh [count]   (default 10)
set -euo pipefail

usage() { echo "Usage: /pending-reviews [count]   (count: positive integer, default 10)" >&2; exit 2; }

[[ $# -le 1 ]] || usage
N="${1:-10}"
[[ "$N" =~ ^[1-9][0-9]*$ ]] || usage

gh auth status >/dev/null 2>&1 || { echo "gh is not logged in. Run: gh auth login" >&2; exit 1; }

# Caps: 10 most recently updated repos, 20 newest open PRs per repo. No pagination.
QUERY='
{
  viewer {
    repositories(first: 10, isArchived: false,
                 orderBy: {field: UPDATED_AT, direction: DESC},
                 affiliations: [OWNER, COLLABORATOR]) {
      nodes {
        nameWithOwner
        pullRequests(states: OPEN, first: 20, orderBy: {field: CREATED_AT, direction: DESC}) {
          nodes {
            number title url isDraft createdAt
            author { login }
            reviews(states: [APPROVED, CHANGES_REQUESTED]) { totalCount }
          }
        }
      }
    }
  }
}'

# Flatten, keep unreviewed non-drafts, newest first, take N, print one line per PR + footer.
JQ='
[ .data.viewer.repositories.nodes[]
  | .nameWithOwner as $repo
  | .pullRequests.nodes[]
  | select(.isDraft | not)
  | select(.reviews.totalCount == 0)
  | . + {repo: $repo} ]
| sort_by(.createdAt) | reverse
| . as $all
| if ($all | length) == 0 then "No PRs awaiting review."
  else
    ( $all[:'"$N"'][]
      | "\(.repo)#\(.number) \(.title[0:70]) (by \(.author.login // "ghost"), \(((now - (.createdAt | fromdateiso8601)) / 86400) | floor)d ago) \(.url)" ),
    "Showing \([($all | length), '"$N"'] | min) of \($all | length) PRs awaiting review"
  end'

gh api graphql -f query="$QUERY" --jq "$JQ"
