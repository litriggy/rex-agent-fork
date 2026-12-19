# Installing rex-agent-fork

**English** · [한국어](INSTALL.ko.md)

## 1. Requirements

| What | Check | Notes |
|---|---|---|
| Rex | `echo $TERM_PROGRAM` in a Rex terminal prints `rex` | Tested with Rex 1.0.1 on macOS, and the list with Rex for iOS 1.0.3 |
| An agent to fork | `claude --version`, for example | Tested with Claude Code 2.1.351–2.1.352 and agy 1.6.0. Codex needs a version with `codex fork <session ID>` |
| `jq` | `jq --version` | For handoffs and agy forks. Recent macOS has `/usr/bin/jq`; otherwise `brew install jq` |
| `lsof` | `ls /usr/sbin/lsof` | Part of macOS. Finds the conversation Codex or agy has open |

The new tab starts the agent in a new shell that reads your shell's startup files (`~/.zshrc` for zsh), so any agent that runs in a new terminal will run there.

## 2. Install

Rex reads `~/.config/rex/init.lua`. If you set `XDG_CONFIG_HOME` or `REX_CONFIG`, the `path:` line of `rex config check` names the file Rex reads: use its folder instead of `~/.config/rex` below.

Download the file:

```sh
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/litriggy/rex-agent-fork/main/agent_fork.lua \
  -o ~/.config/rex/agent_fork.lua
```

Or link a clone, to update with `git pull`:

```sh
git clone https://github.com/litriggy/rex-agent-fork.git ~/rex-agent-fork
mkdir -p ~/.config/rex
ln -s ~/rex-agent-fork/agent_fork.lua ~/.config/rex/agent_fork.lua
```

Then add these two lines to `init.lua`, creating the file if there is none:

```lua
local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
```

Bind the key with this function, not the action name `"agent_fork_menu"`. Rex sends a key bound to a function to the terminal on screen, so the tab you are looking at is the one forked. <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> isn't one of Rex for Mac's default shortcuts; if your `init.lua` already uses it, pick another key.

Rex doesn't notice when its config changes, so check and reload it:

```sh
rex config check     # no errors, and actions: 3
rex config reload
```

## 3. Check

1. `rex keymap` shows `shift+cmd+f  client.key.forward`.
2. `rex do agent_fork_menu list=true` lists the agents, with `found` for each installed one, and `lang`, the language in use.
3. In a tab running Claude Code, press <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> and choose **Fork Claude in a new tab**. A new tab opens with Claude Code continuing the conversation. If it asks whether to trust the folder, answer it in that tab.

## 4. iPad

Nothing is installed on the iPad. Rex for iOS has no server of its own: it runs actions from the config of the server that owns the session ([Rex docs](https://www.superlogical.com/rex/docs/reference/lua)), so the module, the agents, `jq` and `lsof` only need to be on the Mac running that server.

1. Pair the iPad app with the Mac: in Rex for Mac, Settings > Server > Pair from Another Device ([Rex docs](https://www.superlogical.com/rex/docs/reference/mac-settings)).
2. On the iPad, open a tab running an agent and press <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> on its keyboard.
3. The fork opens on the Mac's Rex server, and the agent runs on the Mac.

The list appears in every Rex app connected to the server, including the Mac's. The first answer closes it everywhere, and cancelling in one app cancels it in all. An app that is already showing a question doesn't get a new one ([Rex docs](https://www.superlogical.com/rex/docs/customize/custom-ui)).

## 5. Update

Run the `curl` again, or `git -C ~/rex-agent-fork pull`, then `rex config reload`.

## 6. Uninstall

1. Remove the lines you added to `init.lua`.
2. `rm ~/.config/rex/agent_fork.lua`, and `rm -rf ~/rex-agent-fork` if you cloned it.
3. `rex config reload`.

Handoff files stay in `$TMPDIR/rex-agent-fork/`. To remove them: `rm -rf "$TMPDIR/rex-agent-fork"`.

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| `rex config check` says `module agent_fork not found` | Put `agent_fork.lua` in the same folder as `init.lua`. |
| The key does nothing | Check that you ran `rex config reload` and that `rex keymap` shows the key as `client.key.forward`. An app still showing an earlier list, on any device, gets no new one: close it and press again. |
| The list doesn't show on the iPad | Check that the iPad app is connected to the Rex server of the Mac where the module is installed, and close any list still open on it. Older app versions that can't show questions don't show it either. |
| Another tab is forked | Bind the key with `agent_fork.menu_key()` or `agent_fork.key()`, not an action name. |
| `No agent found running in this tab` | Press it in a tab running an agent. To fork another agent, add it as in [Adding, changing or hiding agents](README.md#adding-changing-or-hiding-agents), with `process` and `fork`. |
| `Couldn't find the ID of the … conversation` | Codex and agy start a conversation with the first message: send one and try again. If it still happens, the agent may have changed where it keeps the ID. |
| `… has no command for forking from outside` | That agent can't be forked from outside. Use the fork command in its own screen. |
| The fork tab says `Forking agy needs jq.` | Install `jq` (see 1). |
| The fork tab says `Command "…" not found` | Check that the command runs in a new Rex terminal: `rex new fork-check --interactive --keep-open -- agy --version`, open the `fork-check` session to see the output, then `rex kill fork-check`. |
| The fork tab says `agy couldn't fork` or `agy acp didn't answer.` | agy's reason and the last lines from `agy acp` are shown with it. Check that you're signed in to agy. |
| The handoff list has no agents | `rex do agent_fork_menu list=true` shows what was found. If an agent is installed somewhere unusual, set its full path in `agent_fork.agents.<name>.bin`. |
| The fork tab says `The command failed` | A command that fails within 10 seconds leaves the tab open with its exit code. 127 means the shell couldn't find the command; check it as in the `Command "…" not found` row. |
| The agent stops at a sign-in screen | Sign in to that agent once. |
| The list is in the wrong language | Set `AGENT_FORK_LANG` above the `require` line, as in [Language](README.md#language), then `rex config reload`. |
