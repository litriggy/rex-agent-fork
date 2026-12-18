# rex-agent-fork

Rex 터미널에서 돌고 있는 코딩 에이전트를 키 하나로 포크하는 Rex 설정 모듈이에요. 에이전트가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 누르면 명령 팔레트에 짧은 목록이 떠요. 맨 위 항목을 고르면 그 탭의 에이전트가 자기 포크 기능으로 새 탭에 포크돼요. Claude Code 탭이면 Claude로, Codex 탭이면 Codex로, agy 탭이면 agy로, 그 탭에 열려 있는 대화를 포크해요. Claude Code 대화는 이 컴퓨터에 설치된 다른 에이전트에게 넘길 수도 있어요. LLM을 거치지 않으니 기다릴 게 없고, 에이전트가 작업 중이어도 멈추지 않아요.

A Rex config module that forks the coding agent running in a Rex tab with one key. <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> opens a short list in the command palette; the top item forks the tab's agent into a new tab with the agent's own fork feature: Claude Code forks as Claude Code, Codex as Codex and agy as agy, each from the conversation open in that tab. A Claude Code conversation can also be handed to another agent installed on this machine. No LLM round trip, and the agent keeps working if it was busy.

어디에 띄울지 대화로 정하거나 하던 작업을 포크에 넘기려면 Claude Code 스킬 [rex-fork](https://github.com/litriggy/rex-fork)를 쓰세요. 둘은 함께 써도 돼요.
To decide through the conversation where the fork opens, or to hand off work in progress, use the Claude Code skill [rex-fork](https://github.com/litriggy/rex-fork). The two work side by side.

## 설치 / Install

설치 방법, 설치 확인, iPad에서 쓰기, 업데이트, 삭제, 문제 해결은 [INSTALL.md](INSTALL.md)에 있어요. See [INSTALL.md](INSTALL.md) for the full guide, including use from an iPad.

빠른 설치 / Quick install:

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

## 쓰는 법 / Usage

에이전트가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 누르면 이런 목록이 떠요. / In a tab running an agent, <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> opens:

| 항목 / Item | 동작 / What it does |
|---|---|
| 새 탭에서 (에이전트) 포크 | 이 세션의 새 탭에 포크. 맨 위 항목이에요. / Fork into a new tab of this session; the top item. |
| 새 Rex 세션에서 (에이전트) 포크 | 세션을 새로 만들어 포크 / Fork into a new Rex session. |
| 다른 에이전트에게 넘기기 | Claude Code 탭에서만 나와요. 설치된 에이전트를 찾아 목록으로 보여 주고, 고른 에이전트가 대화 기록을 넘겨받아 새 탭에서 시작해요. / Claude Code tabs only: lists the installed agents, and the one you pick starts in a new tab with the conversation. |
| 세부 설정… | 위 가운데 하나를 고른 뒤 이름, 그리고 개수(1–4)나 에이전트에게 할 말을 정해요. / Choose one of the above, then the name, and how many (1–4) or what to tell the agent. |

포크할 수 없는 탭에서 누르면 팔레트에 이유가 떠요. 예를 들어 Codex나 agy를 켜기만 하고 아직 메시지를 보내지 않았다면 포크할 대화가 없어요. 새 탭에서 포크 명령이 10초 안에 실패하면 탭이 닫히지 않고 이유를 보여 준 뒤 Enter를 기다려요. / If the tab can't be forked, the palette says why; for example, a Codex or agy that hasn't had a message yet has no conversation to fork. If the fork command fails within 10 seconds in the new tab, the tab stays open, shows why, and waits for Enter.

목록 없이 바로 실행하는 키도 둘 수 있어요. / Keys can also act at once, without the list:

```lua
rex.bind("ctrl+shift+cmd+a", agent_fork.menu_key{ start = "agent" })  -- 에이전트 고르기부터 / pick an agent first
rex.bind("ctrl+shift+cmd+f", agent_fork.key())                        -- 새 탭에 바로 포크 / fork into a new tab
rex.bind("ctrl+shift+cmd+c", agent_fork.key{ agent = "codex" })       -- Codex에게 바로 넘기기 / hand off to Codex
```

`key{ ... }` 옵션 / options: `count`(1–8), `focus`(기본 true / default true), `label`, `session = true`(새 Rex 세션 / a new Rex session), `agent`(넘길 에이전트 이름 / an agent to hand off to), `note`(그 에이전트에게 할 말 / what to ask it).

명령 팔레트에서는 `에이전트 포크…`, `에이전트 포크: 새 탭`, `에이전트 포크: 새 세션`으로, 셸에서는 `rex do`로 실행해요. 셸에서는 에이전트가 돌고 있는 블록을 `-b`로 지정해요(`rex block ls`의 ID). / From the palette, run `에이전트 포크…`, `에이전트 포크: 새 탭` or `에이전트 포크: 새 세션`. From a shell, name the agent's block with `-b`:

```sh
rex do agent_fork -b <블록 ID>                                   # 새 탭에 포크 / fork into a new tab
rex do agent_fork -b <블록 ID> agent=codex note="남은 테스트부터 고쳐 줘"
rex do agent_fork_menu list=true                                 # 에이전트와 설치 여부 / agents and whether they're installed
```

Rex 1.0.1에는 앱의 우클릭 메뉴에 항목을 넣는 기능이 없어요. 마우스로는 명령 팔레트를 쓰세요. / Rex 1.0.1 has no way to add items to the app's right-click menus; use the command palette instead.

## 포크 / Forking

탭에서 돌고 있는 프로그램을 보고 어떤 에이전트인지 알아낸 다음, 그 에이전트의 포크 명령을 새 탭에서 그 에이전트가 실행된 폴더로 실행해요. 밖에서 포크할 수 있는 에이전트는 아래와 같아요.

The module recognises the agent from the program running in the tab, then runs that agent's fork command in a new tab, in the folder the agent was started in. Agents that can be forked from outside:

| 에이전트 / Agent | 포크 명령 / Fork command | 무엇을 포크하나 / What it forks | 확인 / Checked |
|---|---|---|---|
| Claude Code | `claude --resume <ID> --fork-session` | 그 탭의 대화 / the tab's conversation | 실행해서 확인 / tested |
| Codex | `codex fork <ID>` | 그 탭의 대화 / the tab's conversation | [소스](https://github.com/openai/codex/blob/main/codex-rs/cli/src/main.rs)에서 확인. 진짜 Codex로는 실행 안 해 봤고, ID 찾기는 가짜 프로세스로 시험 / checked in its source; not run with a real Codex, ID lookup tested with fake processes |
| agy | ACP `session/fork`, 그다음 `agy --conversation <새 ID>` | 그 탭의 대화 / the tab's conversation | agy 1.6.0에서 실행해서 확인. 포크가 앞 대화 내용을 기억했어요 / tested with agy 1.6.0; the fork remembered the earlier message |

Gemini CLI는 공식 문서에 이어 하기(`--resume`)만 있고 포크는 없어요. Copilot CLI, Cursor Agent, opencode는 밖에서 포크하는 명령을 확인하지 못했어요.

Gemini CLI's docs have resuming (`--resume`) but no fork. For Copilot CLI, Cursor Agent and opencode, no such command could be confirmed.

### 탭의 대화 찾기 / Finding the tab's conversation

포크할 대화는 그 탭의 에이전트 프로세스에서 알아내요. / The conversation to fork is learned from the agent process in the tab:

| 에이전트 / Agent | 어디서 읽나 / Where the ID comes from |
|---|---|
| Claude Code | Claude Code가 프로세스마다 남기는 `~/.claude/sessions/<pid>.json` / the file Claude Code keeps for each process |
| Codex | Codex가 쓰고 있는 세션 파일 `~/.codex/sessions/<날짜>/rollout-<시각>-<ID>.jsonl`. Codex는 첫 메시지 때 이 파일을 만들고 끝날 때까지 열어 둬요([소스](https://github.com/openai/codex/blob/main/codex-rs/rollout/src/recorder.rs)). 모듈은 `lsof`로 Codex와 그 자식 프로세스가 연 파일에서 찾아요. 첫 줄(`session_meta`)에 하위 에이전트나 내부 작업이라고 적힌 파일은 빼고, 여럿이 남으면 가장 최근에 쓴 것을 골라요. / The session file Codex is writing. Codex creates it with the first message and keeps it open until it exits ([source](https://github.com/openai/codex/blob/main/codex-rs/rollout/src/recorder.rs)); the module finds it with `lsof` among the files Codex and its child processes have open, leaves out files whose first line (`session_meta`) marks a sub-agent or an internal task, and takes the one written last if several remain. |
| agy | agy가 프로세스마다 열어 두는 로그 `~/.gemini/antigravity-cli/log/cli-<시각>.log`에서 `Created conversation <ID>`, `Resuming conversation <ID>`, `Streaming conversation <ID>` 같은 줄 가운데 마지막 것 / the last such line in the log file each agy process keeps open |

agy에는 밖에서 포크하는 명령줄 옵션이 없고 화면 안의 [`/fork`](https://antigravity.google/docs/fork)만 있어요. 대신 agy의 [ACP](https://agentclientprotocol.com/)(Agent Client Protocol) 서버인 `agy acp`가 `session/fork`를 지원해요(`initialize` 응답의 `sessionCapabilities.fork`). 새 탭의 스크립트가 `agy acp`를 잠깐 띄워 그 대화를 새 ID로 복사하게 한 다음 `agy --conversation <새 ID>`로 열어요. `/fork`처럼 원래 대화는 그대로 남아요. 이 스크립트에는 `jq`가 필요해요.

agy has no command-line option for forking, only [`/fork`](https://antigravity.google/docs/fork) inside its screen. Its [ACP](https://agentclientprotocol.com/) (Agent Client Protocol) server, `agy acp`, supports `session/fork` (`sessionCapabilities.fork` in its `initialize` reply), so the script in the new tab starts `agy acp` briefly, has it copy the conversation to a new ID, and opens that with `agy --conversation <new ID>`. As with `/fork`, the original conversation stays as it was. The script needs `jq`.

## 다른 에이전트에게 넘기기 / Handing off to another agent

Claude Code 탭에서만 돼요. 다른 에이전트는 Claude Code 대화를 그대로 불러오지 못해서, 포크가 아니라 넘기기예요. 새 탭에서 Claude Code 대화 기록(`~/.claude/projects/…/<ID>.jsonl`) 가운데 사용자와 Claude가 주고받은 말과 도구 호출 요약을 마크다운 파일로 뽑아요. 그다음 같은 작업 폴더에서 에이전트를 첫 메시지와 함께 실행해요. 파일은 `$TMPDIR/rex-agent-fork/<ID>-<시각>-<번호>/conversation.md`에 나만 읽을 수 있게(600) 써요. 원래 Claude 세션은 그대로예요. 넘기기를 하면 대화 내용이 그 에이전트에게, 그리고 그 에이전트가 쓰는 서비스로 전달돼요.

From Claude Code tabs only. Other agents can't load a Claude Code conversation, so this is a handoff rather than a fork. In a new tab, the module writes what the person and Claude said, with a line per tool call, from the Claude Code transcript (`~/.claude/projects/…/<ID>.jsonl`) to a Markdown file, then starts the agent in the same working folder with a first message. The file goes to `$TMPDIR/rex-agent-fork/<ID>-<time>-<n>/conversation.md`, readable only by you (600). The Claude session is left as it was. A handoff sends the conversation to that agent and the service it uses.

첫 메시지는 기록 파일을 읽으라는 말로 시작해요. 할 말이 없으면 에이전트는 기록을 읽고 지금까지 한 일과 남은 일을 정리한 뒤 지시를 기다려요. 원래 Claude가 아직 작업 중일 때 둘이 같은 파일을 동시에 고치지 않게 하려는 거예요. 세부 설정에서 할 말을 적거나 `note`를 주면 그 요청대로 이어서 해요.

The first message asks the agent to read the file. With nothing more to say, the agent reads it, sums up what was done and what is left, and waits for you, so it doesn't edit files the Claude session may still be working on. With a note, from 세부 설정… or `note`, it carries on with that request.

### 넘겨받는 에이전트 / Agents that take a handoff

목록에는 명령이 설치된 에이전트만 나와요. / The list shows only agents whose command is installed.

| 이름 / Name | 실행하는 명령 / Command | 확인 / Checked |
|---|---|---|
| `agy` | `agy --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | agy 1.6.0에서 실행해 대화가 시작되는 것까지 확인. 기록을 읽고 답하는 것은 확인하지 않았어요 / ran with agy 1.6.0 and it started a conversation; reading the file and replying not checked |
| `codex` | `codex "$HANDOFF_PROMPT"` | [소스](https://github.com/openai/codex/blob/main/codex-rs/tui/src/cli.rs)에서 확인, 실행 안 해 봄 / checked in its source, not run |
| `gemini` | `gemini --include-directories "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | [공식 문서](https://geminicli.com/docs/cli/cli-reference)에서 확인, 실행 안 해 봄 / checked in the docs, not run |
| `copilot` | `copilot --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | 문서 요약 기준, 공식 페이지에서 다 확인 못 함 / from doc summaries, not fully confirmed |
| `cursor-agent` | `cursor-agent "$HANDOFF_PROMPT"` | 문서 요약 기준, 확인 못 함 / from doc summaries, not confirmed |
| `opencode` | `opencode --prompt "$HANDOFF_PROMPT"` | 이전 문서 기준, 지금 공식 문서에는 없음 / from older docs, not in the current docs |

파일을 작업 폴더 안에서만 읽는 에이전트에게는 기록이 있는 폴더(`$HANDOFF_DIR`)를 함께 열어 줘요. 확인하지 못한 명령이 맞지 않으면 아래처럼 고쳐 쓰면 돼요. / Agents that only read files inside their workspace get the conversation's folder (`$HANDOFF_DIR`) added. If an unconfirmed command line doesn't work, change it as below.

### 에이전트 추가·변경·숨기기 / Adding, changing, or hiding agents

`init.lua`의 `require` 줄 아래에 적어요. 필드는 [agent_fork.lua](agent_fork.lua) 머리말에 있어요. 탭의 대화 ID를 찾는 방법은 `session` 필드로 정해요. `"claude"`, `"codex"`, `"agy"` 가운데 하나이거나, 프로세스(`pid`, `cwd`, `argv0`)를 받아 ID를 돌려주는 함수예요. / Add lines below the `require` line in `init.lua`; the fields are described at the top of [agent_fork.lua](agent_fork.lua). The `session` field says how to find the tab's conversation ID: `"claude"`, `"codex"`, `"agy"`, or a function that takes the process (`pid`, `cwd`, `argv0`) and returns the ID.

```lua
agent_fork.agents.aider = { title = "Aider", run = 'aider --read "$HANDOFF_FILE"' }   -- 넘겨받기 / take handoffs
agent_fork.agents.codex.run = 'codex --profile work "$HANDOFF_PROMPT"'               -- 바꾸기 / change one
agent_fork.agents.gemini = nil                                                       -- 숨기기 / hide one
agent_fork.agents.mine = {                                                           -- 포크도 / forks too
  title = "My agent", process = "my-agent",
  fork = "my-agent fork --last", latest = true,
  run = 'my-agent "$HANDOFF_PROMPT"',
}
```

| 변수 / Variable | 값 / Value |
|---|---|
| `$HANDOFF_PROMPT` | 첫 메시지 / the first message |
| `$HANDOFF_FILE` | 대화 기록 마크다운 파일 / the conversation as Markdown |
| `$HANDOFF_DIR` | 그 파일이 있는 폴더 / the folder holding it |
| `$HANDOFF_CWD` | Claude 세션의 작업 폴더 / the Claude session's working folder |
| `$HANDOFF_SESSION` | Claude 세션 ID / the Claude session ID |
| `$FORK_SESSION` | 포크 명령에서, 탭의 대화 ID(`session`으로 찾은 것) / in a fork command, the tab's conversation ID, as `session` found it |

목록 순서는 `order` 다음 이름 순이에요. 첫 메시지는 `agent_fork.prompt`, `agent_fork.request`, `agent_fork.request_with_note`로 바꿀 수 있어요. 자리 표시자는 `{file}`, `{cwd}`, `{request}`, `{note}`예요. / Lists follow `order`, then the name. Change the first message with `agent_fork.prompt`, `agent_fork.request` and `agent_fork.request_with_note`, using `{file}`, `{cwd}`, `{request}` and `{note}`.

## 동작 / How it works

키를 누르면 Rex 앱이 그 키를 보고 있는 터미널로 보내고, 모듈의 함수가 그 블록을 받아요. 키 함수는 팔레트 질문을 띄울 수 없고 5초 안에 끝나야 해서, 그 탭을 대상으로 `rex do agent_fork_menu`를 백그라운드로 실행하고 바로 끝나요. 목록은 그 액션이 띄워요. 그 액션은 탭의 포그라운드 프로세스와 그 부모들 가운데 등록된 에이전트를 찾아요. npm으로 설치한 Codex처럼 node가 실행하는 에이전트는 Rex에 node로만 보여서, 그 프로세스의 명령줄(`ps`)에서 실행 중인 파일 이름을 읽어요. 넘겨받을 에이전트가 설치됐는지는 Rex 서버의 `PATH`와 `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin`, nvm, bun, cargo 같은 흔한 설치 폴더에서 찾아요.

The Rex app sends the key to the terminal on screen, and the module's function receives that block. A key function can't ask questions and must finish within 5 seconds, so it starts `rex do agent_fork_menu` for that tab in the background and returns; that action shows the list. It looks for a registered agent among the tab's foreground process and its parents. An agent run by node, such as Codex installed with npm, shows up in Rex as node, so the module reads that process's command line (`ps`) for the file it runs. Agents that take handoffs are looked for on the Rex server's `PATH` and in common install folders such as `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin`, nvm, bun and cargo.

새 탭의 셸 스크립트는 에이전트를 작업 제어(job control)로 실행해요. 그래서 Rex에는 에이전트가 그 탭의 프로그램으로 보이고, 포크한 탭을 다시 포크할 수 있어요. / The script in the new tab starts the agent with job control, so Rex sees the agent as the tab's program and a fork can be forked again.

키는 액션 이름 대신 `menu_key()`나 `key()`로 묶어요. 함수에 묶은 키만 보고 있는 탭을 받아요. 액션 이름으로 묶으면 서버가 기억하는 그 세션의 포커스 탭이 대신 대상이 될 수 있어요. / Bind keys with `menu_key()` or `key()`, not an action name: only a key bound to a function gets the tab on screen; one bound by name may get the tab the server last marked as focused in the session.

## 한계 / Known limitations

- 목록은 서버에 연결된 모든 Rex 앱(다른 기기 포함)에 떠요. 먼저 답한 쪽이 이기고 다른 쪽 목록은 닫혀요. 이전 목록이 아직 떠 있는 앱에는 새 목록이 뜨지 않아요. / The list appears in every Rex app connected to the server, other devices included; the first answer wins and closes it elsewhere. An app still showing an earlier list doesn't show a new one.
- 홈 폴더처럼 신뢰가 세션 단위로만 남는 폴더에서는 Claude 포크마다 `Accessing workspace` 신뢰 확인 창이 떠요. 그 탭에서 직접 골라요. / In folders where trust lasts one session, such as your home folder, every Claude fork shows the folder trust prompt; answer it in that tab.
- 넘기기에는 대화 내용만 들어가요. Claude의 권한 승인, 백그라운드 작업, 도구 출력 전문은 넘어가지 않아요. / A handoff carries only the conversation, not Claude's permission approvals, background tasks or full tool output.
- 대화 ID를 읽는 곳(`~/.claude/sessions/<pid>.json`, Codex 세션 파일 이름, agy 로그 줄)과 Claude Code 대화 기록 형식은 문서화되지 않은 내부 형식이라, 그 에이전트가 바뀌면 깨질 수 있어요. 그러면 대화의 ID를 찾지 못했다고 떠요. / Where the conversation ID is read from (`~/.claude/sessions/<pid>.json`, Codex's session file names, agy's log lines) and the Claude Code transcript format are undocumented internals that may change between versions; the module then says it couldn't find the conversation's ID.
- agy 포크는 `agy acp`를 몇 초 따로 띄워요. agy가 신뢰하지 않는 폴더라면 포크 탭에 agy의 폴더 신뢰 확인 창이 떠요. / An agy fork runs a separate `agy acp` for a few seconds. In a folder agy doesn't trust, the fork tab shows agy's folder trust prompt.
- Rex 서버와 같은 컴퓨터에서 실행된 에이전트만 찾아요. ssh로 접속한 다른 컴퓨터의 에이전트는 찾지 못해요. / Only agents running on the Rex server's machine are found, not ones inside an ssh session.
- 확인한 것: Claude 포크와 agy 넘기기는 `rex do`로, 키는 합성 키 이벤트(`client.key`)로 시험했어요. iPad 앱(Rex for iOS 1.0.3, 서버는 Rex 1.0.1)에도 목록이 뜨는 것을 확인했어요. agy 포크는 agy 1.6.0에서 시험용 대화로 해 봤어요. 탭에서 대화를 찾아 새 탭에 포크를 여는 것까지 확인했고, 그 대화를 만든 agy가 아직 돌고 있을 때 만든 포크도 방금 주고받은 내용을 기억했어요. 실패하면 이유가 포크 탭에 남는 것도 확인했어요. Codex는 이 컴퓨터에 없어서, 세션 파일을 열고 있는 가짜 `codex` 프로세스로 ID 찾기를 시험했어요(바로 실행한 경우, 인터프리터의 자식 프로세스가 파일을 연 경우, 하위 에이전트 파일이 더 최근인 경우). 아직 확인하지 못한 것: Rex 앱에서 실제로 키를 누르고 목록에서 고른 뒤의 흐름, Enter가 맨 위 항목을 고르는지, 포크 뒤 앱 화면이 새 탭이나 세션으로 옮겨 가는지, 진짜 Codex 포크, agy 화면에서 `/fork`나 `/resume`을 한 뒤의 ID 찾기, agy를 뺀 에이전트로 넘기기. / Tested: Claude forks and agy handoffs with `rex do`, and the key with synthetic key events (`client.key`). The list also appears in the iPad app (Rex for iOS 1.0.3 with a Rex 1.0.1 server). agy forks were tried with agy 1.6.0 on test conversations: finding the conversation in a tab and opening the fork in a new tab, and a fork taken while the agy that made the conversation was still running, which remembered the latest exchange; failures leave their reason in the fork tab. Codex isn't installed here, so its ID lookup was tested with fake `codex` processes holding session files open: run directly, as an interpreter's child, and with a newer sub-agent file. Not yet confirmed: the flow after pressing the key and choosing in the Rex app, whether Enter picks the top item, whether the app switches to the new tab or session, a real Codex fork, the ID lookup after `/fork` or `/resume` inside agy, and handoffs to agents other than agy.
- 에이전트가 작업하는 도중에 포크하면, 포크의 기록은 진행 중이던 단계에서 끝나요. / A fork taken mid-task ends in the middle of the running step.

## License

MIT
