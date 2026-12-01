# Runner host

Any Linux machine with systemd can host the runner ([workflow](../docs/spec/workflow.md#runner)). Every 30 minutes a systemd user timer runs `mandate tick --start`. For each session it starts, `mandate start` clones the project and runs Claude Code as the owner's App.

## What goes where

| Path | Holds |
|---|---|
| `~/.config/mandate/owners` | One GitHub owner per line |
| `~/.config/mandate/apps/<owner>.id` | The owner's App id |
| `~/.config/mandate/apps/<owner>.pem` | The owner's App private key, the only secret on the host |
| `~/.config/mandate/start` | Link to `bin/mandate-start` |
| `~/.config/mandate/logs/<session>.log` | Each session's output, start and end times and exit code, written by `mandate tick` |
| `~/.local/share/mandate/<session>/` | The session's clone, deleted when it ends |

`mandate token <owner>` mints installation tokens from the key and caches each one in `apps/.<owner>.token` until it has ten minutes left. Sessions get a fresh token for every `gh` call and every git fetch or push, because a session can outlive one token.

An owner without a key is still read with `gh`'s own login, but `mandate start` refuses to run a session for it, so no session works as the BDFL.

## Setup

1. Install git, gh, jq, yq, curl, openssl and Claude Code for a dedicated user, then sign in to Claude Code once with `claude`.
2. Clone this repository and run `runner/install.sh`.
3. In the App's settings on GitHub, generate a private key. Save it as `~/.config/mandate/apps/<owner>.pem` and the App id as `apps/<owner>.id`. Add the owner to `owners`.
4. Run `mandate tick`. It prints what it would start and starts nothing.
5. Keep user services running after logout with `loginctl enable-linger` (NixOS: `users.users.<name>.linger = true`), then `systemctl --user enable --now mandate-tick.timer`.

Stop the runner with `systemctl --user disable --now mandate-tick.timer`. Sessions already running finish.

## Limits

Sessions run Claude Code with permission prompts off, as the same user that holds the keys, so a session can read every App key on the host. Give the runner its own user and a host with nothing else on it.
