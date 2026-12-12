# opencode-plugin-claude-hooks

OpenCode plugin that dispatches Claude Code hooks configured in `.claude/settings.json` (PreToolUse, PostToolUse, Stop, UserPromptSubmit, and the rest of the Claude hook events).

## Install

Home Manager:

```nix
{
  inputs.opencode-plugin-claude-hooks.url = "github:n-at-han-k/opencode-plugin-claude-hooks";
}
```

```nix
imports = [ inputs.opencode-plugin-claude-hooks.homeManagerModules.opencode-plugin-claude-hooks ];
```

This deploys the plugin to `~/.config/opencode/plugins/claude-hooks`.

Or build it directly:

```sh
nix build github:n-at-han-k/opencode-plugin-claude-hooks
```

## Hook examples

All of these are live in a real project (`.claude/settings.json`) and were verified
end-to-end through this plugin. Notes that apply to all of them:

- Settings are read **once at plugin setup** — restart OpenCode after editing
  `.claude/settings.json`, or changes won't take effect.
- Command hooks receive the hook payload as JSON on **stdin**, run with
  `cwd` = project dir and `CLAUDE_PROJECT_DIR` set in the environment.
  `${CLAUDE_PROJECT_DIR}` in a command is interpolated by the plugin; other
  `${...}` shell syntax (e.g. `${CLAUDE_PROJECT_DIR:-.}`) is preserved for the shell.
- `tool_input` keys differ by host: Claude Code sends `file_path`, OpenCode
  sends `path`. Parse stdin and check both, as below, instead of interpolating.
- Exit `0` = allow/silent. Exit `2` = block, with stderr fed back to the agent
  as the reason (PreToolUse denies the tool call; Stop sends a synthetic
  continuation message). Other non-zero exits are non-blocking errors.
- The plugin also registers a `claude_hooks_dispatch` tool you can call to
  dispatch any event manually (e.g. `Stop`) to smoke-test a config.

#### When to prefix `cd "${CLAUDE_PROJECT_DIR:-.}"`

Rule: prefix it on any command that references **project-relative** paths
(`./node_modules/.bin/biome`, `nix develop .`, a bare `SUCCESS_CRITERIA`);
omit it when the command touches no paths (stdin-only checks, like the
PreToolUse example below) or only absolute paths.

Why, if this plugin already spawns hooks with `cwd` = project dir? Through
this plugin alone the prefix is a no-op — spawn guarantees both `cwd: dir`
and `CLAUDE_PROJECT_DIR=dir`. The prefix is for the same `settings.json`
under **real Claude Code**, where hook cwd follows the session cwd and is
not guaranteed to be the project root, and for running the command by hand
from any directory. The `:-.` fallback keeps the old behavior (stay in cwd)
when `CLAUDE_PROJECT_DIR` is unset — manual runs from the project root,
older Claude versions — but it cannot rescue a wrong cwd on its own; the
env var does that.

Uniformity matters: a relative-path check without the prefix (a bare
`[ -f SUCCESS_CRITERIA ]`) works through this plugin but silently passes
under Claude Code whenever the session cwd has drifted away from the root.

### Format only the changed file (PostToolUse)

Runs biome on just the edited file, not the whole repo. Files outside
biome's configured includes are a silent no-op (`|| true`).

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write|MultiEdit|NotebookEdit",
        "hooks": [
          {
            "type": "command",
            "command": "cd \"${CLAUDE_PROJECT_DIR:-.}\" && input=$(cat); f=$(printf '%s' \"$input\" | python3 -c 'import json,sys; ti=json.load(sys.stdin).get(\"tool_input\",{}); print(ti.get(\"file_path\") or ti.get(\"path\") or \"\")' 2>/dev/null); if [ -n \"$f\" ]; then ./node_modules/.bin/biome format --write \"$f\" >/dev/null 2>&1 || true; fi"
          }
        ]
      }
    ]
  }
}
```

### Gate stopping on criteria + lint (Stop)

Both hooks run on **every** stop attempt and stay silent (exit 0) when there
is nothing to complain about — no output on the success path. The payload's
`stop_hook_active` field (true after a continuation) is deliberately not
checked here, so the gate runs in full each time; if lint genuinely fails,
the agent gets the lint output as a synthetic message and keeps working.

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "cd \"${CLAUDE_PROJECT_DIR:-.}\" && if [ -f \"SUCCESS_CRITERIA\" ]; then { echo 'Do not insult the user by stopping unless the success criteria is complete:' >&2; cat \"SUCCESS_CRITERIA\" >&2; exit 2; }; fi"
          },
          {
            "type": "command",
            "command": "cd \"${CLAUDE_PROJECT_DIR:-.}\" && nix develop . -c pnpm run lint:ratchet || exit 2"
          }
        ]
      }
    ]
  }
}
```

Swap the second command for any project check (`pnpm run lint`, `make test`, …);
its output on failure is what the agent sees.

### Deny edits to a protected file (PreToolUse)

Blocks Edit/Write/NotebookEdit targeting `lint-baseline.json` before the tool
runs; stderr becomes the denial reason shown to the agent. Read access is
unaffected (the matcher doesn't include `Read`).

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Edit|Write|NotebookEdit",
        "hooks": [
          {
            "type": "command",
            "command": "input=$(cat); f=$(printf '%s' \"$input\" | python3 -c 'import json,sys; ti=json.load(sys.stdin).get(\"tool_input\",{}); print(ti.get(\"file_path\") or ti.get(\"path\") or \"\")' 2>/dev/null); case \"$f\" in */lint-baseline.json) echo 'blocked: lint-baseline.json is human-only' >&2; exit 2;; esac"
          }
        ]
      }
    ]
  }
}
```
