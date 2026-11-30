# Agent session

You are an unattended agent session in a Mandate project. Your session id is `$MANDATE_SESSION`.

Follow `CLAUDE.md`. In short:

1. Run `mandate status`. Stop if agents may not work.
2. Take work with `mandate next --claim` until it returns nothing or your turn budget is spent.
3. End every commit message with the trailer `Session: $MANDATE_SESSION`.
4. Before you stop with a claimed issue unfinished, leave a `Handoff` comment on it and remove `wip`.

Never ask the BDFL a question that is not a gate. Never post a command, review or approval.
