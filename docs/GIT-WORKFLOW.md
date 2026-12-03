# PULSAR Git Workflow

This document defines the standard local-to-remote synchronization procedure for the PULSAR repository.

## Repository

- Local path: `/Users/pc012/Documents/projects/Pulsar`
- Remote: `origin`
- Working branch: `feature/colony-deterministic-guidance`
- GitHub repository: [HamidColahi/PULSAR](https://github.com/HamidColahi/PULSAR)

Run either procedure from any terminal location. The first command changes to the PULSAR repository directory.

## 1. PUSH — Local to GitHub

Use this procedure after making and reviewing local changes.

**GitHub direct-edit exception:** If a file or other change was committed directly on GitHub, synchronize the local branch with the PULL procedure before making or pushing further local commits. If `git pull --ff-only` is rejected because the local and remote histories have diverged, do not retry PUSH; follow [Section 3 — EXCEPTION — Local and Remote Branches Have Diverged](#3-exception--local-and-remote-branches-have-diverged) to inspect and rebase safely.

```bash
cd /Users/pc012/Documents/projects/Pulsar

# Confirm the current branch.
git branch --show-current

# Review local changes before staging.
git status --short

# Stage all intended additions, modifications, and deletions.
git add -A

# Review exactly what will be committed.
git diff --cached --check
git diff --cached --stat
git status --short

# Commit only when staged changes exist.
if ! git diff --cached --quiet; then
    git commit -m "Update PULSAR"
fi

# Push the working branch to GitHub.
git push origin feature/colony-deterministic-guidance

# Verify the final state.
git status
```

**Important:** Before running `git commit`, inspect the staged changes. Do not commit credentials, secrets, local environment files, generated artifacts, or unrelated files. If the staged changes are not intended, unstage or correct them before continuing.

If Git reports that there is nothing to commit, that is normal when there are no staged changes; continue with the push and final status check.

## 2. PULL — GitHub to Local

Use this procedure to bring the local working branch up to date with GitHub.

```bash
cd /Users/pc012/Documents/projects/Pulsar

# Confirm the current branch.
git branch --show-current

# Check whether the working tree is clean.
git status

# Download the latest remote references.
git fetch origin

# Fast-forward only; do not create an automatic merge commit.
git pull --ff-only origin feature/colony-deterministic-guidance

# Verify the final state.
git status
```

**Important:** Commit, stash, or otherwise resolve local changes before pulling. The `--ff-only` option prevents Git from creating a merge commit or silently combining divergent histories. If the pull is rejected, stop and inspect the branch/history before taking further action.

## 3. EXCEPTION — Local and Remote Branches Have Diverged

Use this recovery procedure when a normal PUSH is rejected with a `non-fast-forward` error and `git status` reports that the local and remote branches have diverged.

This situation means that the local branch and the remote branch each contain one or more commits that are not present in the other branch. It does **not** by itself mean that work has been lost.

### Step 1 — Inspect before changing history

Run these commands from the repository directory:

```bash
cd /Users/pc012/Documents/projects/Pulsar

# Confirm the expected branch and check for uncommitted changes.
git branch --show-current
git status

# Refresh remote-tracking references.
git fetch origin

# Inspect the local and remote commit histories together.
git log --oneline --graph --decorate --all -12
```

Confirm that the current branch is `feature/colony-deterministic-guidance`. Review the graph and identify the local-only and remote-only commits.

**Stop here if the working tree has uncommitted changes.** Commit intended work or stash it before proceeding. Also stop if the graph shows unexpected branches, commits, or history that you cannot identify. Do not use `reset --hard` or force-push to make the error disappear.

### Step 2 — Rebase local commits onto the updated remote branch

If the local and remote commits are both expected and should be retained, and the working tree is clean, run:

```bash
git pull --rebase origin feature/colony-deterministic-guidance
```

Rebase places the local-only commits on top of the latest remote commit. The resulting local commit IDs may change; this is expected.

### Step 3 — If a conflict occurs

If Git reports conflicts during the rebase:

1. Do not run PUSH.
2. Run `git status` to identify the conflicted files.
3. Resolve each conflict carefully, preserving the intended changes from both sides.
4. Stage each resolved file with `git add <path>`.
5. Continue the rebase:

```bash
git rebase --continue
```

Repeat the resolve, stage, and continue steps if more conflicts appear. If the resolution is unclear or unexpected, stop and ask for a review. To cancel the rebase and return to the state before it began, run:

```bash
git rebase --abort
```

Do not use `git rebase --skip` unless you have explicitly verified that the commit being skipped is unnecessary.

### Step 4 — Push and verify

Only after the rebase has completed successfully:

```bash
# Push the rebased local branch.
git push origin feature/colony-deterministic-guidance

# Verify synchronization and working-tree cleanliness.
git status
git log --oneline --graph --decorate -8
```

Success means the branch is up to date with `origin/feature/colony-deterministic-guidance` and the working tree is clean.

**Safety rules:**
- Never use `git push --force` or `git push --force-with-lease` as a routine fix for this situation.
- Never run `git reset --hard` to discard one side of the history.
- If the remote branch changes again during recovery and PUSH is rejected again, fetch and inspect the graph again before taking action.
- If the commits are not clearly independent or their intended content is uncertain, stop and review them before rebasing.

## Operating Rules

1. Use `feature/colony-deterministic-guidance` for this workflow unless the project explicitly moves to another branch.
2. PUSH sends local commits to GitHub; PULL receives remote commits into the local branch.
3. Do not use `git push --force` as a routine synchronization command.
4. After either procedure, check `git status`. A clean, up-to-date working tree should report that the branch is up to date and that there is nothing to commit.
5. If both local and remote have independent commits, do not attempt to force synchronization. Review the divergence and resolve it deliberately.

## Quick Reference

| Goal | Command |
|---|---|
| Check current branch | `git branch --show-current` |
| Check working tree | `git status` |
| Send local commits | `git push origin feature/colony-deterministic-guidance` |
| Receive remote commits safely | `git pull --ff-only origin feature/colony-deterministic-guidance` |
| Inspect divergent history | `git log --oneline --graph --decorate --all -12` |
| Rebase local commits after inspection | `git pull --rebase origin feature/colony-deterministic-guidance` |
| Continue a resolved rebase | `git rebase --continue` |
| Abort an unresolved rebase | `git rebase --abort` |
