---
name: pending-reviews
description: List the latest open GitHub PRs nobody has approved yet, in repos I own or collaborate on, skipping PRs the given emails already reviewed. Usage: /pending-reviews [count] [email ...]
argument-hint: "[count] [email ...]"
---
Run `bash .claude/skills/pending-reviews/scripts/pending_reviews.sh $ARGUMENTS` once, from the project root.
Show the output as-is, one PR per line. Don't run any other commands unless asked about a specific PR.
