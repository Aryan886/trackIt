# TrackIt

Offline Flutter Android app that replaces a site engineer's paper diary. [SPEC.md](SPEC.md) is the source of truth for users, scope, data model and milestones: when a decision changes any of these, update SPEC.md in the same branch.

## Workflow

Pick the path by the task.

### Feature or behaviour change

Any task with an open question about what to build or how it should behave.

1. **Grill:** run `/grill-me` until every open question about the change has an answer. Fold answers that change scope into SPEC.md.
2. **Branch:** `feat/<short-name>` off `main`.
3. **Test first:** run `/tdd` against [TESTING.md](TESTING.md). If TESTING.md does not exist yet, run `/engineering:testing-strategy` once to write it, then continue.
4. **Simplify:** once the tests are green, run `/simplify` for modular, readable code. Tests stay green.
5. **Review:** run `/code-review` against `main`. Fix every confirmed finding before the PR.
6. **PR** to `main`.

### Bug or broken feature

Run `/diagnosing-bugs`: reproduce, find the cause, capture it in a failing test, fix. Expected behaviour comes from SPEC.md, so skip grilling. Work on `fix/<short-name>`, then do Review and PR (steps 5–6).

### Small change

A typo, rename, copy tweak or one-line fix with no open question: make the change directly, with the tests still passing.

### Design and copy

- **Screen design feedback:** `/design:design-critique`.
- **App icon and brand:** `/design:design`.
- **UX copy** (labels, errors, empty states, buttons): `/design:ux-copy`. Strings go in the ARB files.
