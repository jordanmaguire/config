---
name: jm-flaky-spec
description: Run the user's steps for investigating and fixing a flaky spec. Triggers on "/jm-flaky-spec".
disable-model-invocation: true
---

# jm-flaky-spec

I will pass you a link to a GitHub CI run.

- Find the cause of the flaky test
- Create a new branch and worktree
- Fix the test
- Commit the fix
- Push the fix, use the jm-deliver skill to get into a PR
