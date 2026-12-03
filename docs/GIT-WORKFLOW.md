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
