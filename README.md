# rex-agent-fork

**English** · [한국어](README.ko.md)

A [Rex](https://www.superlogical.com/rex) config module that forks the coding agent running in a Rex tab with one key. In a tab running Claude Code, Codex or agy, press <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> and pick where the fork goes: the agent forks the conversation open in that tab with its own fork command. A Claude Code conversation can also be handed to another agent installed on the machine. No LLM sits in between, so there is nothing to wait for, and the agent keeps working if it was busy.

To choose where the fork opens by talking to Claude, or to hand over work in progress, use the Claude Code skill [rex-fork](https://github.com/litriggy/rex-fork). The two work side by side.

## Install

```sh
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/litriggy/rex-agent-fork/main/agent_fork.lua \
  -o ~/.config/rex/agent_fork.lua
grep -q 'require("agent_fork")' ~/.config/rex/init.lua 2>/dev/null || cat >> ~/.config/rex/init.lua <<'EOF'

local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
EOF
rex config check && rex config reload
```

[INSTALL.md](INSTALL.md) covers the requirements, installing from a clone, checking the install, using it from an iPad, updating, uninstalling and troubleshooting.

## Usage

In a tab running an agent, <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> opens this list in the command palette:

| Item | What it does |
|---|---|
| Fork (agent) in a new tab | Forks into a new tab of this session. The top item. |
| Fork (agent) in a new Rex session | Makes a new session and forks there. |
| Hand off to another agent | Claude Code tabs only. Lists the installed agents; the one you pick starts in a new tab with the conversation. |
| More options… | Choose one of the above, then the name, and how many (1–4) or what to tell the agent. |

If the tab can't be forked, the list says why. Codex and agy, for example, have no conversation to fork before their first message.

Keys can also act at once, without the list:

```lua
rex.bind("ctrl+shift+cmd+a", agent_fork.menu_key{ start = "agent" })  -- start at picking an agent
rex.bind("ctrl+shift+cmd+f", agent_fork.key())                        -- fork into a new tab
rex.bind("ctrl+shift+cmd+c", agent_fork.key{ agent = "codex" })       -- hand off to Codex
```

`key{}` takes `count` (1–8), `focus` (default `true`), `label`, `session = true` (a new Rex session), `agent` (who to hand off to) and `note` (what to ask it).

From the command palette, run **Fork Agent…**, **Fork Agent into New Tab** or **Fork Agent into New Session**. From a shell, name the agent's block with `-b`, an ID from `rex block ls`:

```sh
rex do agent_fork -b <block ID>
rex do agent_fork -b <block ID> agent=codex note="fix the failing tests first"
rex do agent_fork_menu list=true    # the agents, which are installed, and the language
```

## Language

The list, the messages and the first message of a handoff are in Korean or English: whichever comes first in the preferred languages of the Mac running the Rex server (System Settings > General > Language & Region), and English if neither is there. The iPad app shows the same language. The language is chosen when Rex loads the config, so run `rex config reload` after changing it. To choose one yourself, put this above the `require` line in `init.lua`:

```lua
AGENT_FORK_LANG = "en"   -- or "ko"
```

The text is in the `STRINGS` table of [agent_fork.lua](agent_fork.lua).

## Forking

The module recognizes the agent from the program running in the tab, then runs that agent's fork command in a new tab, in the folder where the agent was started.

| Agent | Fork command | Checked |
|---|---|---|
| Claude Code | `claude --resume <ID> --fork-session` | Tested |
| Codex | `codex fork <ID>` | In its [source](https://github.com/openai/codex/blob/main/codex-rs/cli/src/main.rs); not run with a real Codex |
| agy | ACP `session/fork`, then `agy --conversation <new ID>` | Tested with agy 1.6.0 |

`<ID>` is the conversation open in that tab. agy has no command-line fork, so the new tab briefly runs agy's [ACP](https://agentclientprotocol.com/) server (`agy acp`) to copy the conversation, then opens the copy; this needs `jq`. Gemini CLI can only resume, and no outside fork command could be confirmed for Copilot CLI, Cursor Agent or opencode.

## Handing off to another agent

From Claude Code tabs only. Other agents can't load a Claude Code conversation, so the new tab writes it as Markdown (what you and Claude said, with a line per tool call) to `$TMPDIR/rex-agent-fork/…/conversation.md`, readable only by you. It then starts the agent in the same folder and asks it to read the file. Without a note, the agent sums up the work and waits for you, so it doesn't edit files the Claude session may still be working on. With a note, from **More options…** or `note`, it carries on with that request. The Claude session stays as it was.

A handoff sends the conversation to that agent and the service it uses.

The list shows only agents whose command is installed:

| Name | Command | Checked |
|---|---|---|
| `agy` | `agy --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | Starts with agy 1.6.0; reading the file not checked |
| `codex` | `codex "$HANDOFF_PROMPT"` | In its [source](https://github.com/openai/codex/blob/main/codex-rs/tui/src/cli.rs), not run |
| `gemini` | `gemini --include-directories "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | In its [docs](https://geminicli.com/docs/cli/cli-reference), not run |
| `copilot` | `copilot --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | Unconfirmed |
| `cursor-agent` | `cursor-agent "$HANDOFF_PROMPT"` | Unconfirmed |
| `opencode` | `opencode --prompt "$HANDOFF_PROMPT"` | Unconfirmed |

If a command line doesn't work, change it as below.

## Adding, changing or hiding agents

Add lines below the `require` line in `init.lua`. The fields are described at the top of [agent_fork.lua](agent_fork.lua).

```lua
agent_fork.agents.aider = { title = "Aider", run = 'aider --read "$HANDOFF_FILE"' }   -- take handoffs
agent_fork.agents.codex.run = 'codex --profile work "$HANDOFF_PROMPT"'               -- change one
agent_fork.agents.gemini = nil                                                       -- hide one
agent_fork.agents.mine = {                                                           -- fork one
  title = "My agent", process = "my-agent",
  fork = "my-agent fork --last", latest = true,
  run = 'my-agent "$HANDOFF_PROMPT"',
}
```

A handoff command line gets `$HANDOFF_PROMPT` (the first message), `$HANDOFF_FILE` (the conversation as Markdown), `$HANDOFF_DIR` (its folder), `$HANDOFF_CWD` (the Claude session's folder) and `$HANDOFF_SESSION` (its ID). A fork command line gets `$FORK_SESSION`, the ID of the tab's conversation. To change the first message, set `agent_fork.prompt`, `agent_fork.request` and `agent_fork.request_with_note`, using `{file}`, `{cwd}`, `{request}` and `{note}`.

## Limitations

- The conversation's ID is read from files the agents don't document (`~/.claude/sessions/<pid>.json`, the session file Codex keeps open, agy's log), and a handoff reads Claude Code's transcript format. A new version of an agent can change these; the list then says it couldn't find the conversation's ID.
- In folders where Claude Code doesn't remember trust, such as your home folder, every Claude fork shows the folder trust prompt: answer it in the new tab. An agy fork in a folder agy doesn't trust shows agy's trust prompt.
- A handoff carries only the conversation, not permissions given to Claude, background tasks or full tool output. A fork taken mid-task ends in the middle of the running step.
- Only agents running on the Rex server's machine are found, not ones in an ssh session.

## License

MIT
