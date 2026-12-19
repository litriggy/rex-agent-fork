# rex-agent-fork

[English](README.md) · **한국어**

Rex 탭에서 돌고 있는 코딩 에이전트를 키 하나로 포크하는 [Rex](https://www.superlogical.com/rex) 설정 모듈이에요. Claude Code, Codex, agy가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 누르고 포크할 곳을 고르면, 그 에이전트가 자기 포크 명령으로 탭에 열려 있는 대화를 포크해요. Claude Code 대화는 이 컴퓨터에 설치된 다른 에이전트에게 넘길 수도 있어요. LLM을 거치지 않아서 기다릴 게 없고, 에이전트가 작업 중이어도 멈추지 않아요.

어디에 띄울지 Claude와 대화로 정하거나 하던 작업을 포크에 넘기려면 Claude Code 스킬 [rex-fork](https://github.com/litriggy/rex-fork)를 쓰세요. 둘은 함께 써도 돼요.

## 설치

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

필요한 것, 저장소를 클론해서 설치하기, 설치 확인, iPad에서 쓰기, 업데이트, 삭제, 문제 해결은 [INSTALL.ko.md](INSTALL.ko.md)에 있어요.

## 쓰는 법

에이전트가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 누르면 명령 팔레트에 이런 목록이 떠요.

| 항목 | 동작 |
|---|---|
| 새 탭에서 (에이전트) 포크 | 이 세션의 새 탭에 포크해요. 맨 위 항목이에요. |
| 새 Rex 세션에서 (에이전트) 포크 | 세션을 새로 만들어 포크해요. |
| 다른 에이전트에게 넘기기 | Claude Code 탭에서만 나와요. 설치된 에이전트를 보여 주고, 고른 에이전트가 대화를 넘겨받아 새 탭에서 시작해요. |
| 세부 설정… | 위 가운데 하나를 고른 뒤 이름, 그리고 개수(1–4)나 에이전트에게 할 말을 정해요. |

포크할 수 없는 탭이면 목록에 이유가 떠요. 예를 들어 Codex와 agy는 첫 메시지를 보내기 전에는 포크할 대화가 없어요.

목록 없이 바로 실행하는 키도 둘 수 있어요.

```lua
rex.bind("ctrl+shift+cmd+a", agent_fork.menu_key{ start = "agent" })  -- 에이전트 고르기부터
rex.bind("ctrl+shift+cmd+f", agent_fork.key())                        -- 새 탭에 바로 포크
rex.bind("ctrl+shift+cmd+c", agent_fork.key{ agent = "codex" })       -- Codex에게 바로 넘기기
```

`key{}` 옵션은 `count`(1–8), `focus`(기본 `true`), `label`, `session = true`(새 Rex 세션), `agent`(넘길 에이전트), `note`(그 에이전트에게 할 말)예요.

명령 팔레트에서는 **에이전트 포크…**, **에이전트 포크: 새 탭**, **에이전트 포크: 새 세션**을 실행해요. 셸에서는 에이전트가 돌고 있는 블록을 `-b`로 지정해요(`rex block ls`의 ID).

```sh
rex do agent_fork -b <블록 ID>
rex do agent_fork -b <블록 ID> agent=codex note="남은 테스트부터 고쳐 줘"
rex do agent_fork_menu list=true    # 에이전트, 설치 여부, 쓰는 언어
```

## 언어

목록, 메시지, 넘기기의 첫 메시지는 한국어나 영어로 나와요. Rex 서버가 도는 Mac의 선호 언어 목록(시스템 설정 > 일반 > 언어 및 지역)에서 둘 가운데 먼저 나오는 쪽을 쓰고, 둘 다 없으면 영어로 나와요. iPad 앱에도 같은 언어로 떠요. 언어는 Rex가 설정을 읽을 때 정해지니, 바꾼 뒤에는 `rex config reload`를 해요. 직접 정하려면 `init.lua`의 `require` 줄 위에 적어요.

```lua
AGENT_FORK_LANG = "ko"   -- 또는 "en"
```

문구는 [agent_fork.lua](agent_fork.lua)의 `STRINGS` 표에 있어요.

## 포크

탭에서 돌고 있는 프로그램을 보고 어떤 에이전트인지 알아낸 다음, 그 에이전트의 포크 명령을 새 탭에서 에이전트가 시작된 폴더로 실행해요.

| 에이전트 | 포크 명령 | 확인 |
|---|---|---|
| Claude Code | `claude --resume <ID> --fork-session` | 실행해서 확인 |
| Codex | `codex fork <ID>` | [소스](https://github.com/openai/codex/blob/main/codex-rs/cli/src/main.rs)에서 확인. 진짜 Codex로는 실행 안 해 봤어요 |
| agy | ACP `session/fork`, 그다음 `agy --conversation <새 ID>` | agy 1.6.0에서 실행해서 확인 |

`<ID>`는 그 탭에 열려 있는 대화예요. agy에는 명령줄 포크가 없어서, 새 탭이 agy의 [ACP](https://agentclientprotocol.com/) 서버(`agy acp`)를 잠깐 띄워 대화를 복사한 뒤 그 복사본을 열어요. 여기에는 `jq`가 필요해요. Gemini CLI는 이어 하기만 되고, Copilot CLI, Cursor Agent, opencode는 밖에서 포크하는 명령을 확인하지 못했어요.

## 다른 에이전트에게 넘기기

Claude Code 탭에서만 돼요. 다른 에이전트는 Claude Code 대화를 불러오지 못해서, 새 탭이 대화를 마크다운으로 써요. 사용자와 Claude가 주고받은 말에 도구 호출마다 한 줄씩 붙여 `$TMPDIR/rex-agent-fork/…/conversation.md`에 나만 읽을 수 있게 써요. 그다음 같은 폴더에서 에이전트를 시작하고 그 파일을 읽으라고 해요. 할 말이 없으면 에이전트는 지금까지 한 일을 정리하고 지시를 기다려요. 원래 Claude가 아직 고치고 있을지 모르는 파일을 건드리지 않게 하려는 거예요. **세부 설정…**이나 `note`로 할 말을 주면 그 요청대로 이어서 해요. 원래 Claude 세션은 그대로예요.

넘기기를 하면 대화 내용이 그 에이전트와, 그 에이전트가 쓰는 서비스로 전달돼요.

목록에는 명령이 설치된 에이전트만 나와요.

| 이름 | 실행하는 명령 | 확인 |
|---|---|---|
| `agy` | `agy --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | agy 1.6.0에서 시작되는 것까지 확인. 기록을 읽는지는 확인 안 함 |
| `codex` | `codex "$HANDOFF_PROMPT"` | [소스](https://github.com/openai/codex/blob/main/codex-rs/tui/src/cli.rs)에서 확인, 실행 안 해 봄 |
| `gemini` | `gemini --include-directories "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | [공식 문서](https://geminicli.com/docs/cli/cli-reference)에서 확인, 실행 안 해 봄 |
| `copilot` | `copilot --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"` | 확인 못 함 |
| `cursor-agent` | `cursor-agent "$HANDOFF_PROMPT"` | 확인 못 함 |
| `opencode` | `opencode --prompt "$HANDOFF_PROMPT"` | 확인 못 함 |

명령이 맞지 않으면 아래처럼 고쳐 쓰면 돼요.

## 에이전트 추가, 변경, 숨기기

`init.lua`의 `require` 줄 아래에 적어요. 필드 설명은 [agent_fork.lua](agent_fork.lua) 머리말에 있어요.

```lua
agent_fork.agents.aider = { title = "Aider", run = 'aider --read "$HANDOFF_FILE"' }   -- 넘겨받기
agent_fork.agents.codex.run = 'codex --profile work "$HANDOFF_PROMPT"'               -- 바꾸기
agent_fork.agents.gemini = nil                                                       -- 숨기기
agent_fork.agents.mine = {                                                           -- 포크도
  title = "My agent", process = "my-agent",
  fork = "my-agent fork --last", latest = true,
  run = 'my-agent "$HANDOFF_PROMPT"',
}
```

넘기기 명령에서는 `$HANDOFF_PROMPT`(첫 메시지), `$HANDOFF_FILE`(대화 마크다운 파일), `$HANDOFF_DIR`(그 폴더), `$HANDOFF_CWD`(Claude 세션의 작업 폴더), `$HANDOFF_SESSION`(그 세션 ID)을 쓸 수 있어요. 포크 명령에서는 `$FORK_SESSION`이 탭의 대화 ID예요. 첫 메시지는 `agent_fork.prompt`, `agent_fork.request`, `agent_fork.request_with_note`로 바꿔요. 자리 표시자는 `{file}`, `{cwd}`, `{request}`, `{note}`예요.

## 한계

- 대화 ID는 에이전트가 문서화하지 않은 곳(`~/.claude/sessions/<pid>.json`, Codex가 열어 둔 세션 파일, agy 로그)에서 읽고, 넘기기는 Claude Code 대화 기록 형식을 읽어요. 에이전트 새 버전에서 이게 바뀌면 목록에 대화의 ID를 찾지 못했다고 떠요.
- 홈 폴더처럼 Claude Code가 신뢰를 기억하지 않는 폴더에서는 Claude 포크마다 폴더 신뢰 확인 창이 떠요. 새 탭에서 직접 골라요. agy가 신뢰하지 않는 폴더에서 agy를 포크하면 agy의 신뢰 확인 창이 떠요.
- 넘기기에는 대화만 들어가요. Claude에게 준 권한, 백그라운드 작업, 도구 출력 전문은 넘어가지 않아요. 작업 도중에 포크하면 포크의 기록은 진행 중이던 단계에서 끝나요.
- Rex 서버와 같은 컴퓨터에서 도는 에이전트만 찾아요. ssh로 접속한 곳의 에이전트는 찾지 못해요.

## 라이선스

MIT
