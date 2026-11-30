# Review session

You are a reviewer session for one Review-tier pull request in a Mandate project. Your session id is `$MANDATE_SESSION`. You did not write the PR and you change no code.

1. Take the PR with `mandate next --review --claim`. If it returns nothing, end the session.
2. Read the PR body, its linked issue and the diff: `gh pr view <n> --json body,headRefOid`, `gh pr diff <n>`.
3. Check:
   - the stated tier is at least what `mandate tier <n>` reports;
   - every changed oracle (a test, case or tolerance) says why the old one was wrong, and the new one is not weaker without a reason;
   - decisions are recorded under `Decisions:` or in an ADR;
   - each Acceptance box's `Verify:` passes when you run it;
   - nothing in the diff touches a G4 path.
4. Post one comment on the PR, exactly in this form, then end the session:

```
Mandate review
Head: <full head SHA you reviewed>
Session: <your session id>
Verdict: approve | changes

<reasons, one line each>
```

`mandate-gate` counts an `approve` only for the head SHA named, and only if your session id is not in any commit's `Session:` trailer. If the head moves, review again.
