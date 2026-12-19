# rex-agent-fork 설치 가이드

[English](INSTALL.md) · **한국어**

## 1. 필요한 것

| 필요한 것 | 확인 방법 | 참고 |
|---|---|---|
| Rex | Rex 터미널에서 `echo $TERM_PROGRAM` → `rex` | macOS의 Rex 1.0.1에서 확인했어요. 목록은 Rex for iOS 1.0.3에서도 확인했어요 |
| 포크할 에이전트 | 예: `claude --version` | Claude Code 2.1.351–2.1.352, agy 1.6.0에서 확인했어요. Codex는 `codex fork <세션 ID>`가 있는 버전이어야 해요 |
| `jq` | `jq --version` | 넘기기와 agy 포크에 써요. 최근 macOS에는 `/usr/bin/jq`가 있어요. 없으면 `brew install jq` |
| `lsof` | `ls /usr/sbin/lsof` | macOS에 들어 있어요. Codex나 agy가 열어 둔 대화를 찾을 때 써요 |

새 탭은 셸 설정 파일(zsh라면 `~/.zshrc`)을 읽는 새 셸에서 에이전트를 실행해요. 새 터미널에서 실행되는 에이전트라면 거기서도 실행돼요.

## 2. 설치

Rex는 `~/.config/rex/init.lua`를 읽어요. `XDG_CONFIG_HOME`이나 `REX_CONFIG`를 쓴다면 `rex config check`의 `path:` 줄이 Rex가 읽는 파일이에요. 아래의 `~/.config/rex`를 그 폴더로 바꿔요.

파일 받기:

```sh
mkdir -p ~/.config/rex
curl -fsSL https://raw.githubusercontent.com/litriggy/rex-agent-fork/main/agent_fork.lua \
  -o ~/.config/rex/agent_fork.lua
```

또는 저장소를 클론해서 링크하기(`git pull`로 업데이트):

```sh
git clone https://github.com/litriggy/rex-agent-fork.git ~/rex-agent-fork
mkdir -p ~/.config/rex
ln -s ~/rex-agent-fork/agent_fork.lua ~/.config/rex/agent_fork.lua
```

그다음 `init.lua`에 아래 두 줄을 넣어요. 파일이 없으면 새로 만들어요.

```lua
local agent_fork = require("agent_fork")
rex.bind("shift+cmd+f", agent_fork.menu_key())
```

키는 액션 이름(`"agent_fork_menu"`) 대신 이 함수로 묶어요. 함수에 묶은 키는 Rex가 화면에 보이는 터미널로 보내서, 보고 있는 탭이 포크돼요. <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>는 Rex for Mac의 기본 단축키와 겹치지 않아요. `init.lua`에서 이미 쓰고 있다면 다른 키를 골라요.

Rex는 설정이 바뀌어도 알아서 다시 읽지 않아요. 검사한 뒤 다시 읽혀요.

```sh
rex config check     # 오류가 없고 actions: 3
rex config reload
```

## 3. 설치 확인

1. `rex keymap`에 `shift+cmd+f  client.key.forward`가 보여요.
2. `rex do agent_fork_menu list=true`를 실행하면 에이전트 목록과 설치된 것(`found`), 쓰는 언어(`lang`)가 나와요.
3. Claude Code가 돌고 있는 탭에서 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 누르고 **새 탭에서 Claude 포크**를 골라요. 새 탭이 열리고 Claude Code가 그 대화를 이어받아요. 폴더 신뢰 확인 창이 뜨면 그 탭에서 직접 골라요.

## 4. iPad에서 쓰기

iPad에는 설치할 게 없어요. Rex for iOS에는 서버가 없어서, 그 세션을 가진 서버의 설정으로 액션을 실행해요([Rex 문서](https://www.superlogical.com/rex/docs/reference/lua)). 그래서 모듈, 에이전트, `jq`, `lsof`는 그 서버가 도는 Mac에만 있으면 돼요.

1. iPad 앱을 Mac과 짝지어요. Rex for Mac에서 Settings > Server > Pair from Another Device예요([Rex 문서](https://www.superlogical.com/rex/docs/reference/mac-settings)).
2. iPad에서 에이전트가 돌고 있는 탭을 열고, iPad 키보드로 <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>F</kbd>를 눌러요.
3. 포크는 Mac의 Rex 서버에 생기고, 에이전트도 Mac에서 돌아요.

목록은 서버에 연결된 모든 Rex 앱에 떠요. Mac 앱에도 떠요. 한 곳에서 고르면 다른 앱의 목록은 닫히고, 한 곳에서 취소하면 모두 취소돼요. 이미 다른 질문을 띄우고 있는 앱에는 새 목록이 뜨지 않아요([Rex 문서](https://www.superlogical.com/rex/docs/customize/custom-ui)).

## 5. 업데이트

`curl` 명령을 다시 실행하거나 `git -C ~/rex-agent-fork pull`을 한 뒤 `rex config reload`를 해요.

## 6. 삭제

1. `init.lua`에 넣은 줄을 지워요.
2. `rm ~/.config/rex/agent_fork.lua`. 클론했다면 `rm -rf ~/rex-agent-fork`도 해요.
3. `rex config reload`.

넘기기 파일은 `$TMPDIR/rex-agent-fork/`에 남아요. 지우려면 `rm -rf "$TMPDIR/rex-agent-fork"`.

## 7. 문제 해결

| 증상 | 해결 |
|---|---|
| `rex config check`에 `module agent_fork not found` | `agent_fork.lua`를 `init.lua`와 같은 폴더에 둬요. |
| 키를 눌러도 아무 일이 없어요 | `rex config reload`를 했는지, `rex keymap`에 그 키가 `client.key.forward`로 보이는지 확인해요. 이전 목록이 아직 떠 있는 앱(다른 기기 포함)에는 새 목록이 뜨지 않으니, 닫고 다시 눌러요. |
| iPad에 목록이 안 떠요 | iPad 앱이 모듈을 설치한 Mac의 Rex 서버에 연결돼 있는지 보고, 아직 떠 있는 목록이 있으면 닫아요. 질문을 띄우지 못하는 오래된 앱 버전에도 뜨지 않아요. |
| 다른 탭이 포크돼요 | 키를 액션 이름이 아니라 `agent_fork.menu_key()`나 `agent_fork.key()`로 묶어요. |
| `이 탭에서 돌고 있는 에이전트를 찾지 못했어요` | 에이전트가 돌고 있는 탭에서 눌러요. 다른 에이전트를 포크하려면 [에이전트 추가, 변경, 숨기기](README.ko.md#에이전트-추가-변경-숨기기)처럼 `process`와 `fork`를 적어 추가해요. |
| `… 대화의 ID를 찾지 못했어요` | Codex와 agy는 첫 메시지를 보내야 대화가 생겨요. 메시지를 한 번 보낸 뒤 다시 눌러요. 그래도 뜨면 그 에이전트가 ID를 남기는 곳이 바뀌었을 수 있어요. |
| `밖에서 포크하는 명령이 없어요` | 그 에이전트는 밖에서 포크할 수 없어요. 에이전트 화면 안의 포크 기능을 써요. |
| 포크 탭에 `agy를 포크하려면 jq가 필요해요.`가 떠요 | `jq`를 설치해요(1 참고). |
| 포크 탭에 `"…" 명령을 찾지 못했어요`가 떠요 | 새 Rex 터미널에서 그 명령이 실행되는지 확인해요. `rex new fork-check --interactive --keep-open -- agy --version`을 실행하고, `fork-check` 세션을 열어 출력을 본 뒤 `rex kill fork-check`로 닫아요. |
| 포크 탭에 `agy가 포크하지 못했어요`나 `agy acp가 응답하지 않았어요.`가 떠요 | agy가 알려 준 이유와 `agy acp`의 마지막 출력이 함께 떠요. agy에 로그인돼 있는지 확인해요. |
| 넘기기 목록에 에이전트가 없어요 | `rex do agent_fork_menu list=true`로 찾은 결과를 봐요. 흔하지 않은 곳에 설치했다면 `agent_fork.agents.<이름>.bin`에 전체 경로를 적어요. |
| 포크 탭에 `명령이 실패했어요`가 떠요 | 명령이 10초 안에 실패하면 탭이 닫히지 않고 종료 코드를 보여 줘요. 127이면 셸이 명령을 못 찾은 거예요. `"…" 명령을 찾지 못했어요` 줄처럼 확인해요. |
| 넘긴 에이전트가 로그인 화면에서 멈춰요 | 그 에이전트에 한 번 로그인해 둬요. |
| 목록이 원하지 않는 언어로 떠요 | [언어](README.ko.md#언어)처럼 `require` 줄 위에 `AGENT_FORK_LANG`을 적고 `rex config reload`를 해요. |
