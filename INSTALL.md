# 설치 가이드 / Installation guide

rex-agent-fork는 Rex 터미널에서 돌고 있는 코딩 에이전트를 키 하나로 포크하는 Rex 설정 모듈이에요. 이 문서는 설치, 설치 확인, iPad에서 쓰기, 업데이트, 삭제, 문제 해결을 다뤄요. 쓰는 법은 [README](README.md)에 있어요.

English: see [the short version at the end](#english).

## 1. 필요한 것

| 필요한 것 | 확인 방법 | 참고 |
|---|---|---|
| Rex 앱 | Rex 터미널에서 `echo $TERM_PROGRAM` → `rex` | Rex 1.0.1(서버와 Mac 앱), macOS에서 확인했어요. iPad 앱은 4를 보세요 |
| `rex` 명령 | Rex 터미널에서 `rex ls` | Rex 터미널에서는 Rex가 `rex`를 PATH에 넣어 줘요 |
| 포크할 에이전트 | Claude Code는 `claude --version` | Claude Code 2.1.351, 2.1.352, agy 1.6.0에서 확인했어요. Codex는 `codex fork <세션 ID>`가 있는 버전이어야 해요 |
| `jq` (넘기기, agy 포크) | `jq --version` | 최근 macOS에는 `/usr/bin/jq`가 들어 있어요. 없으면 `brew install jq` |
| `lsof` (Codex, agy 포크) | `ls /usr/sbin/lsof` | macOS에는 들어 있어요. Codex와 agy가 연 파일에서 대화 ID를 찾을 때 써요 |

포크와 넘기기는 Rex가 새로 띄운 셸에서 에이전트를 실행해요. 이 셸은 로그인 셸 환경과 셸 설정 파일(zsh라면 `~/.zshrc`)을 읽으니, 새 터미널에서 그 에이전트 명령이 실행되면 충분해요. 미리 확인하려면:

```sh
rex new fork-check --interactive --keep-open -- claude --version
```

Rex 앱에서 `fork-check` 세션을 열어 버전이 찍혔는지 보고, `rex kill fork-check`로 닫아요.

## 2. 설치

설정 파일은 `~/.config/rex/init.lua`예요. `XDG_CONFIG_HOME`이나 `REX_CONFIG`를 쓰면 위치가 달라요. `rex config check`의 첫 줄(`path:`)이 Rex가 읽는 파일이니, 아래의 `~/.config/rex`를 그 폴더로 바꿔 읽으세요.

방법은 둘이에요. 하나만 고르세요.

| 방법 | 업데이트 |
|---|---|
| A. 파일 받기 | `curl` 명령을 다시 실행 |
| B. 저장소 클론 + 링크 | `git pull` |

### A. 파일 받기

```sh
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/litriggy/rex-agent-fork/main/agent_fork.lua \
  -o ~/.config/rex/agent_fork.lua
```

### B. 저장소 클론 + 링크

```sh
git clone https://github.com/litriggy/rex-agent-fork.git ~/rex-agent-fork
mkdir -p ~/.config/rex
ln -s ~/rex-agent-fork/agent_fork.lua ~/.config/rex/agent_fork.lua
```

### 설정 파일에 키 묶기

`~/.config/rex/init.lua`에 아래 두 줄을 넣어요. 파일이 없으면 새로 만들어요.

```lua
local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
```

셸에서 한 번에 넣으려면(이미 들어 있으면 건너뛰어요):

```sh
grep -q 'require("agent_fork")' ~/.config/rex/init.lua 2>/dev/null || cat >> ~/.config/rex/init.lua <<'EOF'

local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
EOF
```

키는 액션 이름(`"agent_fork_menu"`) 대신 이 함수로 묶어요. 함수에 묶은 키는 Rex 앱이 지금 보고 있는 터미널로 보내서, 그 탭이 포크돼요. <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>는 Rex 1.0.1 for Mac의 기본 단축키와 겹치지 않아요. `init.lua`에서 같은 키를 이미 다른 데 묶었다면 하나를 다른 키로 바꾸세요.

### 다시 읽기

Rex는 설정 파일이 바뀌어도 알아서 다시 읽지 않아요.

```sh
rex config check     # 오류가 없고 actions: 3이 보이면 돼요
rex config reload
```

## 3. 설치 확인

1. `rex keymap`에 `shift+cmd+f  client.key.forward`가 보여요.
2. `rex do agent_fork_menu list=true`를 실행하면 등록된 에이전트와, 넘겨받을 수 있는 에이전트가 설치돼 있는지(`found`)가 나와요.
3. Claude Code가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 눌러요. 팔레트에 목록이 뜨고, 맨 위 "새 탭에서 Claude 포크"를 고르면 이 세션에 탭이 하나 생겨서 그 대화를 이어받은 Claude Code가 떠요.
4. 새 탭에 `Accessing workspace` 신뢰 확인 창이 뜨면 그 탭에서 직접 `Yes, I trust this folder`를 골라요. 홈 폴더처럼 신뢰가 저장되지 않는 폴더에서는 포크할 때마다 떠요.

## 4. iPad에서 쓰기

iPad에는 설치할 게 없어요. iPad와 iPhone용 Rex 앱(Rex for iOS)에는 서버가 들어 있지 않아서, 액션을 그 세션을 가진 서버의 설정 파일로 실행해요([Rex 문서](https://www.superlogical.com/rex/docs/reference/lua)). 그래서 모듈, 에이전트, `jq`, `lsof`는 Rex 서버가 도는 Mac에만 있으면 되고, 2의 설치도 그 Mac에서 해요.

1. iPad의 Rex 앱을 그 Mac의 Rex 서버에 연결해 둬요. Mac의 Rex 앱에서 Settings > Server > Pair from Another Device로 짝지어요([Rex 문서](https://www.superlogical.com/rex/docs/reference/mac-settings)).
2. iPad에서 에이전트가 돌고 있는 탭을 열고, iPad에 연결한 키보드로 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 눌러요.
3. 목록에서 고르면 포크한 탭이나 세션은 Mac의 Rex 서버에 생기고, 에이전트도 Mac에서 돌아요.

목록은 서버에 연결된 Rex 앱마다 떠요. Mac 앱이 켜져 있으면 거기에도 떠요. 한 곳에서 고르면 다른 앱의 목록은 닫히고, 한 곳에서 취소하면 모두 취소돼요. 이미 다른 질문을 띄우고 있는 앱에는 새 목록이 뜨지 않아요([Rex 문서](https://www.superlogical.com/rex/docs/customize/custom-ui)).

Rex for iOS 1.0.3과 Rex 1.0.1 서버에서 iPad에 목록이 뜨는 것을 확인했어요.

## 5. 업데이트

- A로 설치했으면 2-A의 `curl` 명령을 다시 실행해요.
- B로 설치했으면 `git -C ~/rex-agent-fork pull`을 실행해요.

그다음 `rex config reload`를 해요.

## 6. 삭제

1. `init.lua`에서 넣은 줄(`require("agent_fork")`와 그 변수를 쓰는 줄)을 지워요.
2. `rm ~/.config/rex/agent_fork.lua`. B로 설치했으면 `rm -rf ~/rex-agent-fork`도 해요.
3. `rex config reload`.

넘기기 파일은 `$TMPDIR/rex-agent-fork/`에 남아요. 지우려면 `rm -rf "$TMPDIR/rex-agent-fork"`.

## 7. 문제 해결

| 증상 | 해결 |
|---|---|
| `rex config check`에 `module agent_fork not found` 오류 | `agent_fork.lua`가 `init.lua`와 같은 폴더에 있는지 봐요. |
| 키를 눌러도 아무 일이 없어요 | `rex config reload`를 했는지, `rex keymap`에 그 키가 `client.key.forward`로 보이는지 확인해요. 이전 목록이 아직 떠 있는 앱(다른 기기 포함)에는 새 목록이 뜨지 않아요. 열린 목록을 닫고 다시 눌러요. |
| iPad에 목록이 안 떠요 | iPad 앱이 모듈을 설치한 Mac의 Rex 서버에 연결돼 있는지 봐요. iPad 앱에 이전 목록이 아직 떠 있으면 새 목록은 뜨지 않으니 닫고 다시 눌러요. 질문을 띄우지 못하는 오래된 앱 버전에도 뜨지 않아요. |
| 다른 탭이 포크돼요 | 키를 액션 이름이 아니라 `agent_fork.menu_key()`나 `agent_fork.key()`로 묶었는지 봐요. |
| `이 탭에서 돌고 있는 에이전트를 찾지 못했어요` | 에이전트가 돌고 있는 탭에서 눌러요. 등록되지 않은 에이전트는 [README](README.md)의 "에이전트 추가·변경·숨기기"대로 `process`와 `fork`를 적어 등록해요. |
| `대화의 ID를 찾지 못했어요` | Codex와 agy는 첫 메시지를 보내야 대화가 생겨요. 메시지를 한 번 보낸 뒤 다시 눌러요. 그래도 뜨면 그 에이전트가 ID를 남기는 형식이 바뀌었을 수 있어요([README](README.md)의 "탭의 대화 찾기"). |
| `밖에서 포크하는 명령이 없어요` | 그 에이전트는 밖에서 포크할 수 없어요. 에이전트 화면 안의 포크 기능을 쓰세요. |
| 포크 탭에 `agy를 포크하려면 jq가 필요해요`가 떠요 | `jq`를 설치해요(1 참고). |
| 포크 탭에 `agy 명령을 찾지 못했어요`가 떠요 | 1의 `fork-check` 명령을 `claude` 대신 `agy --version`으로 실행해서, 새 셸에서 `agy`가 실행되는지 확인해요. |
| 포크 탭에 `agy가 포크하지 못했어요`나 `agy acp가 응답하지 않았어요`가 떠요 | agy가 알려 준 이유와 `agy acp`의 마지막 오류 줄이 함께 떠요. agy에 로그인돼 있는지 확인해요. |
| 넘기기 목록에 에이전트가 없어요 | `rex do agent_fork_menu list=true`로 `found`를 봐요. 다른 곳에 설치했다면 `agent_fork.agents.<이름>.bin`에 전체 경로를 적어요. |
| 포크 탭에 `명령이 실패했어요`가 떠요 | 명령이 10초 안에 실패하면 탭이 닫히지 않고 종료 코드와 명령을 보여 줘요. 종료 코드가 127이면 그 셸이 명령을 못 찾은 거예요. 1의 `fork-check` 명령으로 확인해요. |
| 넘긴 에이전트가 로그인 화면에서 멈춰요 | 그 에이전트에 한 번 로그인해 두세요. |

## English

**Requirements:** the Rex app (tested with Rex 1.0.1 on macOS), an agent started inside a Rex terminal (Claude Code 2.1.351–2.1.352 and agy 1.6.0 tested; Codex needs a version with `codex fork <session ID>`), `jq` for handoffs and agy forks, and `lsof` (part of macOS) for Codex and agy forks. Codex and agy have a conversation to fork only after their first message. Forks and handoffs start the agent in an interactive login shell, so its command must be on the `PATH` that shell sets up, for example from `~/.zshrc`.

**Install** the module into Rex's config folder, either by download or as a linked clone:

```sh
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/litriggy/rex-agent-fork/main/agent_fork.lua \
  -o ~/.config/rex/agent_fork.lua
# or: git clone https://github.com/litriggy/rex-agent-fork.git ~/rex-agent-fork
#     ln -s ~/rex-agent-fork/agent_fork.lua ~/.config/rex/agent_fork.lua
```

Then add these lines to `~/.config/rex/init.lua` (the `path:` line of `rex config check` names the file Rex reads) and reload:

```lua
local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
```

```sh
rex config check && rex config reload
```

Bind the key with the function, not the action name, so it gets the tab on screen.

**Check:** `rex keymap` shows `shift+cmd+f  client.key.forward`; `rex do agent_fork_menu list=true` lists the agents. In a tab running Claude Code, press <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> and choose the top item: a new tab opens with Claude Code continuing that conversation. If it shows the folder trust prompt, answer it there.

**iPad:** nothing is installed on the iPad. Rex for iOS has no bundled server and runs actions from the configuration file of the server that owns the session, so the module, the agents, `jq` and `lsof` only need to be on the Mac running that server. Pair the iPad app with that Mac (Rex for Mac: Settings > Server > Pair from Another Device), then press <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd> on the iPad's keyboard in a tab running an agent; the fork opens on the Mac's server. The list appears on every connected Rex app that isn't already showing a prompt: the first answer wins and closes it on the others, and cancelling on one cancels it everywhere. Tested with Rex for iOS 1.0.3 and a Rex 1.0.1 server: the list appears on the iPad.

**Update:** re-run the `curl`, or `git -C ~/rex-agent-fork pull`, then `rex config reload`.

**Uninstall:** remove the lines from `init.lua`, delete `~/.config/rex/agent_fork.lua` (and the clone), then `rex config reload`. Handoff files stay in `$TMPDIR/rex-agent-fork/`.
