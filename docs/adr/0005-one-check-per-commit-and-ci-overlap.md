---
status: accepted
date: 2026-12-10
---

# One local check per commit, and the next ticket while CI runs

One ticket of about 400 changed lines took about 90 minutes from start to merge in a project on the reference profile. The verify command took about 5 minutes there and the end-to-end tests about 1 minute:

| Part | Time |
|---|---|
| Implementer: code, tests, the verify command several times, the end-to-end tests twice | about 57 minutes |
| Reviewer: reading, then the verify command again | about 8 minutes |
| Coordinator: the verify command and the end-to-end tests again, before the push | about 8 minutes |
| CI on GitHub, queue included | about 10 to 15 minutes |

The same commit went through the same checks three times, because ADR-0003 asked the implementer and the coordinator to run them, and the reviewer ran the verify command as well. While CI ran, nothing else happened. The owner asked for tickets to go faster, possibly with several subagents at once.

## Decision

**The checks run once per commit, and the result is recorded.**
- The script `scripts/cek-lokal.sh` runs `verifyCommand`, then `e2eCommand`. When both pass on a clean working tree, it writes the commit hash into a file inside the git folder (`jalankan-tiket/cek-lokal`, per worktree), so the record is never committed.
- `cek-lokal.sh --status` runs nothing. It says `PASS` only when the record names the current commit and the working tree is clean.
- The implementer's final check is the one that counts. The reviewer and the coordinator read the record and run the checks only when it does not match, for example after a merge of `main`.
- This keeps ADR-0003's rule that nothing is pushed before both checks pass on this machine. It drops the repeat runs of the same commit.

**The implementer runs only the tests it touches while it works.** The stack profile names the commands for single test files and single end-to-end specs. The whole suite runs once, at the final check.

**The next ticket starts while CI runs.** CI runs on GitHub, so the working tree and the local checks are free meanwhile.
- At most two tickets are in flight: one whose PR is in CI, and one being worked on. PRs still merge one at a time, so `main` still moves in a straight line.
- A ticket blocked by the PR in CI waits for its merge.
- The implementer merges `origin/main` before its final check, and the coordinator merges it again before the push when `main` moved after that.
- This needs a coordinator that can run the CI watch in the background and be told when it ends. Without that, the coordinator works as before.

**Several implementers at once stay out, for now.**
- The reference profile drops and recreates one test database per run, and its end-to-end tests use one port. Two worktrees that ran their checks at the same time would break each other's runs. Each worktree would need its own database and port, which is a change to every project's files.
- Independent tickets of one milestone often add database migrations or edit the same schema file. Run in parallel, the second PR has to be merged and checked again.
- CI minutes and laptop CPU would be spent twice as fast, and most milestones are chains of "Blocked by" links, so few tickets could run side by side.

  A later ADR can revisit this when a stack profile gives each worktree its own test database and port.

**Waits on GitHub.** Claude Code refuses a `sleep` that runs on its own, so a wait goes in front of the write it delays, such as `sleep 30 && gh issue create …`.

## Consequences

- A ticket saves the two repeat runs (about 15 minutes on the reference profile) and most of the full-suite runs inside the implementer's loop. The CI wait overlaps the next ticket whenever the frontier holds one that does not depend on the PR in CI.
- The record proves a pass only on this machine and for this commit. CI still runs the checks on GitHub, and a branch protection or ruleset still requires that run to be green.
- When the next ticket's PR is ready while the previous PR is still in CI, the coordinator waits. Only one PR is in CI at a time.
- A red CI run on the previous PR waits until the subagent working on the next ticket returns, because the working tree belongs to one ticket at a time.
- The change lives in the plugin only. Projects need no migration: `kitVersion` stays where it is.
