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
