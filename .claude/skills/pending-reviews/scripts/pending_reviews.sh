#!/usr/bin/env bash
# List the latest open PRs (drafts included) that nobody has approved yet,
# in repos you own or were added to as a collaborator.
# Keeps only PRs that nobody has reviewed except the given GitHub logins (and the PR author,
# whose replies to review threads show up as reviews). No logins: only PRs with no reviews.
# Usage: pending_reviews.sh [count] [login ...]   (count default 10; a leading @ is allowed)
set -euo pipefail

usage() { echo "Usage: /pending-reviews [count] [username ...]   (count: positive integer, default 10)" >&2; exit 2; }

N=10
if [[ $# -gt 0 && "$1" =~ ^[0-9]+$ ]]; then N="$1"; shift; fi
[[ "$N" =~ ^[1-9][0-9]*$ ]] || usage

# GitHub logins to filter on, lowercased, as a jq array literal; matched against latestReviews author.login.
LOGINS="["
for u in "$@"; do
  u="${u#@}"
  [[ "$u" =~ ^[A-Za-z0-9-]+$ ]] || { echo "Not a GitHub username: $u" >&2; usage; }
  LOGINS+="\"$(printf '%s' "$u" | tr '[:upper:]' '[:lower:]')\","
done
LOGINS="${LOGINS%,}]"

gh auth status >/dev/null 2>&1 || { echo "gh is not logged in. Run: gh auth login" >&2; exit 1; }

# Caps: 10 most recently updated repos, 20 newest open PRs per repo. No pagination.
QUERY='
{
  viewer {
    repositories(first: 10, isArchived: false,
                 orderBy: {field: UPDATED_AT, direction: ASC},
                 affiliations: [OWNER, COLLABORATOR]) {
      nodes {
        nameWithOwner
        pullRequests(states: OPEN, first: 20, orderBy: {field: CREATED_AT, direction: ASC}) {
          nodes {
            number title url isDraft createdAt
            author { login }
            reviews(states: [APPROVED]) { totalCount }
            latestReviews(first: 100) { nodes { author { login } } }
          }
        }
      }
    }
  }
}'

# Flatten, keep unapproved PRs whose reviewers are all among the given logins (or the author), newest first, take N, print one line per PR + footer.
JQ='
[ .data.viewer.repositories.nodes[]
  | .nameWithOwner as $repo
  | .pullRequests.nodes[]
  | select(.reviews.totalCount == 0)
  | '"$LOGINS"' as $logins
  | ((.author.login // "") | ascii_downcase) as $author
  | select([.latestReviews.nodes[] | (.author.login // "") | ascii_downcase]
           | all(.[]; . == $author or IN($logins[])))
  | . + {repo: $repo} ]
| sort_by(.createdAt) | reverse
| . as $all
| if ($all | length) == 0 then "No PRs awaiting review."
  else
    ( $all[:'"$N"'][]
      | "\(.repo)#\(.number) \(if .isDraft then "[draft] " else "" end)\(.title[0:70]) (by \(.author.login // "ghost"), \(((now - (.createdAt | fromdateiso8601)) / 86400) | floor)d ago) \(.url)" ),
    "Showing \([($all | length), '"$N"'] | min) of \($all | length) PRs awaiting review"
  end'

gh api graphql -f query="$QUERY" --jq "$JQ"
