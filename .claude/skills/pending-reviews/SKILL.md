---
name: pending-reviews
description: "List the latest open GitHub PRs nobody has approved yet, in repos I own or collaborate on, that nobody except the given GitHub users has reviewed. Usage: /pending-reviews [count] [username ...]"
argument-hint: "[count] [username ...]"
---
Run `bash .claude/skills/pending-reviews/scripts/pending_reviews.sh $ARGUMENTS` once, from the project root.
Show the output as-is, one PR per line. Don't run any other commands unless asked about a specific PR.
