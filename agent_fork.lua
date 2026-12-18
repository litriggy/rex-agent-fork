-- agent_fork.lua: fork the coding agent running in a Rex tab, or hand a Claude
-- Code conversation to another agent, without an LLM in between.
-- https://github.com/litriggy/rex-agent-fork
--
-- Finds the agent running in a terminal block and forks it with the agent's own
-- fork command, in a new tab or a new Rex session: Claude Code with
-- `claude --resume <session ID> --fork-session`, Codex with
-- `codex fork <session ID>`, and agy through the session/fork method of its
-- ACP server. The ID is that of the conversation open in the tab.
-- A Claude Code conversation can also be handed to another coding agent
-- installed on this machine: the conversation is written to a Markdown file and
-- the agent starts with a prompt to read it.
--
-- Use it from ~/.config/rex/init.lua:
--
--   local agent_fork = require("agent_fork")
--   rex.bind("shift+cmd+f", agent_fork.menu_key())
--
-- The key opens a short list in the command palette: fork into a new tab (the
-- top item), fork into a new Rex session, hand off to another agent (from a
-- Claude Code tab; the installed agents are looked for then, and you pick one),
-- or set the name, count, and what to tell the agent first.
-- agent_fork.menu_key{ start = "agent" } goes straight to picking an agent. To
-- fork at once, without the list, bind agent_fork.key() instead, with options
-- such as agent_fork.key{ agent = "codex" }.
--
-- Bind keys with these functions rather than action names. Rex sends a key bound
-- to a function to the terminal you are looking at, so the fork comes from that
-- tab. An action run by name may get the block the server last marked as
-- focused in the session instead, which can be another tab.
--
-- key(opts) options: count (1-8), focus (default true), label, session = true
-- for a new Rex session, agent (a name in agent_fork.agents, to hand a Claude
-- Code conversation to), and note (what to ask that agent to do).
--
-- Agents: agent_fork.agents maps a name to a table with these fields:
--   title      the name shown in the list
--   process    the program name that shows the agent is running in a tab
--   path_part  text in the program's path that also shows it, for an agent
--              whose program file has another name (Claude Code's versions)
--   session    how to find the ID of the conversation the agent has open:
--              "claude", "codex" or "agy", or a function that takes the
--              process (pid, cwd, argv0) and returns the ID
--   fork       sh command line that forks it, run in the agent's folder;
--              $FORK_SESSION holds the ID that session found
--   latest     true when fork takes the most recent conversation in the folder
--              rather than the one in the tab; the list says so
--   fork_hint  what to say when the agent can't be forked from outside
--   run        sh command line that starts it with a handed-off conversation,
--              using $HANDOFF_PROMPT, $HANDOFF_FILE, $HANDOFF_DIR, $HANDOFF_CWD
--              and $HANDOFF_SESSION
--   bin        the command to look for before offering a handoff (default:
--              the first word of run)
--   order      the position in lists
-- In init.lua, add or change one, or hide one:
--
--   agent_fork.agents.aider = { title = "Aider", run = 'aider --read "$HANDOFF_FILE"' }
--   agent_fork.agents.gemini = nil
--
-- Actions, for the command palette and `rex do`:
--   agent_fork          fork into a new tab of this session
--   agent_fork_session  fork into a new Rex session
--   agent_fork_menu     ask in the palette, then fork; list=true lists the agents
-- From a shell, name the agent's block: rex do agent_fork -b <block ID> agent=codex

local TERMINAL = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"
local MAX_COUNT = 8

local M = {}

-- agy has no command-line flag for forking, but its ACP server (`agy acp`,
-- the Agent Client Protocol over stdin and stdout) has session/fork: it copies
-- the conversation to a new ID, as /fork does in agy's screen. This asks it for
-- a fork of $FORK_SESSION, then opens the new conversation.
local AGY_FORK = [==[
echo "agy 대화를 포크하는 중이에요…"
tmp= acp=
# Says why the fork failed and waits for Enter. It ends with 0: the reason is
# on screen, so the tab's wrapper needn't add its own.
fail() {
  printf '%s\n' "$1"
  if [ -n "$acp" ]; then kill "$acp" 2>/dev/null; fi
  if [ -n "$tmp" ] && [ -s "$tmp/err" ]; then tail -n 5 "$tmp/err"; fi
  echo "Enter를 누르면 닫혀요."; read -r dummy
  exit 0
}
command -v agy >/dev/null 2>&1 || fail "agy 명령을 찾지 못했어요."
command -v jq >/dev/null 2>&1 || fail "agy를 포크하려면 jq가 필요해요."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/rex-agent-fork-acp.XXXXXX") || fail "임시 폴더를 만들지 못했어요."
trap 'rm -rf "$tmp"' EXIT
# If agy acp ends early, writing to it fails instead of ending this script.
trap '' PIPE
mkfifo "$tmp/in" || fail "임시 파이프를 만들지 못했어요."
agy acp < "$tmp/in" > "$tmp/out" 2> "$tmp/err" &
acp=$!
exec 3> "$tmp/in"
# Prints the reply to request $1 once it comes, for up to 30 seconds.
answer() {
  n=0
  while [ "$n" -lt 300 ]; do
    line=$(jq -c --argjson id "$1" 'select(.id == $id and (has("result") or has("error")))' "$tmp/out" 2>/dev/null | head -n 1)
    if [ -n "$line" ]; then printf '%s\n' "$line"; return 0; fi
    kill -0 "$acp" 2>/dev/null || return 1
    sleep 0.1
    n=$((n + 1))
  done
  return 1
}
printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":1,"clientCapabilities":{}}}' >&3
answer 1 > /dev/null || fail "agy acp가 응답하지 않았어요."
jq -cn --arg s "$FORK_SESSION" --arg c "$PWD" \
  '{jsonrpc: "2.0", id: 2, method: "session/fork", params: {sessionId: $s, cwd: $c, mcpServers: []}}' >&3
reply=$(answer 2)
exec 3>&-
new=$(printf '%s' "$reply" | jq -r '.result.sessionId // empty' 2>/dev/null)
n=0
while kill -0 "$acp" 2>/dev/null && [ "$n" -lt 50 ]; do sleep 0.1; n=$((n + 1)); done
[ -n "$new" ] || fail "agy가 포크하지 못했어요: $(printf '%s' "$reply" | jq -r '.error.message // "응답 없음"' 2>/dev/null)"
kill "$acp" 2>/dev/null
rm -rf "$tmp"
trap - EXIT PIPE
exec agy --conversation "$new"
]==]

M.agents = {
  claude = {
    title = "Claude", order = 0, process = "claude", path_part = "/claude/versions/",
    session = "claude", fork = 'claude --resume "$FORK_SESSION" --fork-session',
  },
  agy = {
    title = "agy", order = 1, process = "agy",
    session = "agy", fork = AGY_FORK,
    run = 'agy --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"',
  },
  codex = {
    title = "Codex", order = 2, process = "codex",
    session = "codex", fork = 'codex fork "$FORK_SESSION"',
    run = 'codex "$HANDOFF_PROMPT"',
  },
  gemini = {
    title = "Gemini CLI", order = 3, process = "gemini",
    run = 'gemini --include-directories "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"',
  },
  copilot = {
    title = "Copilot CLI", order = 4, process = "copilot",
    run = 'copilot --add-dir "$HANDOFF_DIR" -i "$HANDOFF_PROMPT"',
  },
  ["cursor-agent"] = {
    title = "Cursor Agent", order = 5, process = "cursor-agent",
    run = 'cursor-agent "$HANDOFF_PROMPT"',
  },
  opencode = {
    title = "opencode", order = 6, process = "opencode",
    run = 'opencode --prompt "$HANDOFF_PROMPT"',
  },
}

-- The first message an agent gets in a handoff. {file}, {cwd} and {request} are
-- filled in; {request} is M.request, or M.request_with_note when there is a
-- note. Without a note the agent only reads and waits, so it doesn't start
-- changing files while the Claude session may still be working on them.
M.prompt = "Claude Code에서 하던 작업을 이어받아 줘. 사용자와 Claude가 주고받은 말과"
  .. " 도구 호출 요약이 {file} 에 있어. 작업 폴더는 {cwd} 야. {request}"
M.request = "먼저 기록을 읽고 지금까지 한 일과 남은 일을 짧게 정리한 다음, 내 지시를 기다려."
M.request_with_note = "먼저 기록을 읽고 어디까지 했는지 파악한 다음, 이 요청대로 이어서 해 줘: {note}"

local function claude_dir()
  local dir = os.getenv("CLAUDE_CONFIG_DIR")
  if dir == nil or dir == "" then
    dir = (os.getenv("HOME") or "") .. "/.claude"
  end
  return dir
end

local function file_exists(path)
  local f = io.open(path, "r")
  if f == nil then return false end
  f:close()
  return true
end

local function read_json(path)
  local f = io.open(path, "r")
  if f == nil then return nil end
  local text = f:read("*a")
  f:close()
  return rex.json.decode(text)
end

-- Fills {name} in a template. Inserted text is not searched again.
local function fill(template, vars)
  return (template:gsub("{(%w+)}", function(k) return vars[k] end))
end

local function basename(path)
  return (path or ""):match("([^/]+)$") or ""
end

local function entry(name)
  local a = M.agents[name]
  if type(a) == "table" then return a end
  return nil
end

-- An agent that can take a handed-off conversation.
local function receiver(name)
  local a = entry(name)
  if a ~= nil and type(a.run) == "string" and a.run ~= "" then return a end
  return nil
end

local function agent_title(name)
  local a = entry(name)
  return (a ~= nil and a.title) or name
end

-- The agent names, in list order.
local function agent_names()
  local names = {}
  for name in pairs(M.agents) do
    if entry(name) ~= nil then names[#names + 1] = name end
  end
  table.sort(names, function(x, y)
    local ox, oy = tonumber(entry(x).order) or 100, tonumber(entry(y).order) or 100
    if ox ~= oy then return ox < oy end
    return x < y
  end)
  return names
end

local function runs_as(p, a)
  local program = a.process
  if program == nil or program == "" then return false end
  if basename(p.argv0) == program or basename(p.name) == program or basename(p.path) == program then
    return true
  end
  return type(a.path_part) == "string" and a.path_part ~= ""
    and (p.path or ""):find(a.path_part, 1, true) ~= nil
end

local UUID = "%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x"

-- A process and its descendants, for a program that does its work in a child,
-- such as Codex installed with npm.
local function with_descendants(pid)
  local pids, children = { pid }, {}
  local r = rex.exec({ "/bin/ps", "-A", "-o", "pid=,ppid=" }, { timeout = 2 })
  if r ~= nil and type(r.stdout) == "string" then
    for child, parent in r.stdout:gmatch("(%d+)%s+(%d+)") do
      parent = tonumber(parent)
      children[parent] = children[parent] or {}
      table.insert(children[parent], tonumber(child))
    end
  end
  local i = 1
  while i <= #pids and #pids < 32 do
    for _, c in ipairs(children[pids[i]] or {}) do pids[#pids + 1] = c end
    i = i + 1
  end
  return pids
end

-- The paths of the files that processes have open. -n and -P keep lsof from
-- looking up the names of network addresses and ports, which can be slow.
local function open_files(pids)
  local lsof
  for _, path in ipairs({ "/usr/sbin/lsof", "/usr/bin/lsof" }) do
    if file_exists(path) then lsof = path break end
  end
  if lsof == nil then return {} end
  local list = {}
  for _, pid in ipairs(pids) do list[#list + 1] = tostring(pid) end
  local r = rex.exec({ lsof, "-n", "-P", "-w", "-a", "-p", table.concat(list, ","), "-Fn" }, { timeout = 3 })
  local out = {}
  if r ~= nil and type(r.stdout) == "string" then
    for path in r.stdout:gmatch("\nn([^\n]+)") do out[#out + 1] = path end
  end
  return out
end

-- How to find the conversation an agent process has open. Each takes the
-- process and returns the ID, and may also return a name and a folder.
local SESSION_FINDERS = {}

-- Claude Code keeps ~/.claude/sessions/<pid>.json for each running process,
-- with the ID and name of the conversation it is in.
function SESSION_FINDERS.claude(p)
  local s = read_json(claude_dir() .. "/sessions/" .. tostring(p.pid) .. ".json")
  if s ~= nil and type(s.sessionId) == "string" and s.sessionId ~= "" then
    return s.sessionId, s.name, s.cwd
  end
  return nil
end

-- Whether a Codex session file belongs to a sub-agent or an internal task
-- rather than to the conversation on screen. Its first line (session_meta)
-- says so: a parent thread, a source of {"subagent": ...} or {"internal": ...},
-- or a thread_source other than "user".
local function codex_side_thread(path)
  local f = io.open(path, "r")
  if f == nil then return false end
  local first = f:read("*l")
  f:close()
  local ok, line = pcall(rex.json.decode, first or "")
  if not ok or type(line) ~= "table" or type(line.payload) ~= "table" then return false end
  local meta = line.payload
  if type(meta.parent_thread_id) == "string" then return true end
  if type(meta.source) == "table" and (meta.source.subagent ~= nil or meta.source.internal ~= nil) then
    return true
  end
  return type(meta.thread_source) == "string" and meta.thread_source ~= "user"
end

-- Codex keeps the session it is in open for writing, as
-- ~/.codex/sessions/<date>/rollout-<time>-<session ID>.jsonl, from the first
-- message on. Installed with npm, it runs as a child of node, so look in the
-- process's children too. Sub-agents have files of their own; leave those out,
-- and of the rest take the one written last.
function SESSION_FINDERS.codex(p)
  local found, main = {}, {}
  for _, path in ipairs(open_files(with_descendants(p.pid))) do
    local name = basename(path)
    if path:find("/sessions/", 1, true) ~= nil and name:match("^rollout%-.*%.jsonl$")
      and name:match(UUID .. "%.jsonl$") ~= nil then
      found[#found + 1] = path
      if not codex_side_thread(path) then main[#main + 1] = path end
    end
  end
  if #main > 0 then found = main end
  if #found > 1 then
    local argv = { "/bin/ls", "-t" }
    for _, path in ipairs(found) do argv[#argv + 1] = path end
    local r = rex.exec(argv, { timeout = 2 })
    local newest = r ~= nil and type(r.stdout) == "string" and r.stdout:match("^([^\n]+)") or nil
    if newest ~= nil then found = { newest } end
  end
  if found[1] == nil then return nil end
  return basename(found[1]):match("(" .. UUID .. ")%.jsonl$")
end

-- agy logs the conversations it opens to a file of its own, which it keeps
-- open: ~/.gemini/antigravity-cli/log/cli-<time>.log, with lines such as
-- "Created conversation <ID>", "Resuming conversation <ID>" and "Streaming
-- conversation <ID>". The last one named is the conversation it opened last.
function SESSION_FINDERS.agy(p)
  local id
  for _, path in ipairs(open_files({ p.pid })) do
    if path:match("/log/cli%-[^/]*%.log$") then
      local f = io.open(path, "r")
      if f ~= nil then
        for line in f:lines() do
          local found = line:match("Forked conversation " .. UUID .. " %-> (" .. UUID .. ")")
            or line:match("Streaming conversation (" .. UUID .. ")")
            or line:match("Resuming conversation (" .. UUID .. ")")
            or line:match("Created conversation (" .. UUID .. ")")
          if found ~= nil then id = found end
        end
        f:close()
      end
    end
  end
  return id
end

-- What to suggest when a finder found no ID, by the finder's name.
local SESSION_HINTS = {
  claude = function() return claude_dir() .. "/sessions 에 그 프로세스의 파일이 있는지 확인해 보세요" end,
  codex = "메시지를 한 번 보낸 뒤 다시 해 보세요",
  agy = "메시지를 한 번 보낸 뒤 다시 해 보세요",
}

-- Whether an agent's fork needs the ID of the conversation in the tab.
local function needs_session(a)
  return type(a.fork) == "string" and a.fork:find("FORK_SESSION", 1, true) ~= nil and not a.latest
end

local function is_interpreter(p)
  for _, n in ipairs({ basename(p.argv0), basename(p.name), basename(p.path) }) do
    n = n:lower()
    if n == "node" or n == "bun" or n == "deno" or n:match("^python[%d.]*$") then return true end
  end
  return false
end

-- An agent installed with npm, such as Codex, runs as `node <its command file>`,
-- and Rex reports only node. For the processes that are interpreters, read the
-- command line and return the name of the file each one runs: the first
-- argument that isn't an option, without .js, .mjs, .cjs or .py.
local function interpreted_scripts(procs)
  local pids = {}
  for _, p in ipairs(procs) do
    if p.pid ~= nil and is_interpreter(p) then pids[#pids + 1] = tostring(p.pid) end
  end
  local out = {}
  if #pids == 0 then return out end
  local r = rex.exec({ "/bin/ps", "-o", "pid=,args=", "-p", table.concat(pids, ",") }, { timeout = 2 })
  if r == nil or type(r.stdout) ~= "string" then return out end
  for pid, args in r.stdout:gmatch("(%d+)[ \t]+([^\n]*)") do
    local first = true
    for w in args:gmatch("%S+") do
      if first then
        first = false
      elseif w:sub(1, 1) ~= "-" then
        out[tonumber(pid)] = (basename(w):gsub("%.[cm]?js$", ""):gsub("%.py$", ""))
        break
      end
    end
  end
  return out
end

-- Finds the agent running in a block: its foreground process and that
-- process's ancestors, checked in that order against agent_fork.agents. The
-- fork starts in the agent process's own working folder, where it was launched
-- and where `claude --resume` looks for the conversation: Claude's Bash `cd`
-- does not move it. Returns { agent, title, cwd, id, name } or nil and why.
local function find_agent(block_id)
  local info, err = rex.block.call(TERMINAL, "process", { block_id = block_id })
  if info == nil then
    return nil, "터미널 탭이 아니거나 프로세스를 읽지 못했어요: " .. tostring(err)
  end
  local procs = {}
  if info.foreground ~= nil then procs[#procs + 1] = info.foreground end
  for _, p in ipairs(info.ancestors or {}) do procs[#procs + 1] = p end
  local names = agent_names()
  -- An agent whose conversation ID wasn't found, in case nothing better is.
  local without_id
  local function found(p, name)
    local a = entry(name)
    local s = { agent = name, title = a.title or name, cwd = p.cwd }
    local finder = a.session
    if type(finder) == "string" then finder = SESSION_FINDERS[finder] end
    if type(finder) == "function" then
      local ok, id, label, cwd = pcall(finder, p)
      if ok and type(id) == "string" and id ~= "" then
        s.id = id
        if type(label) == "string" and label ~= "" then s.name = label end
        if (s.cwd == nil or s.cwd == "") and type(cwd) == "string" then s.cwd = cwd end
      end
    end
    if s.id == nil and needs_session(a) then
      without_id = without_id or s
      return nil
    end
    return s
  end
  for _, p in ipairs(procs) do
    for _, name in ipairs(names) do
      if p.pid ~= nil and runs_as(p, entry(name)) then
        local s = found(p, name)
        if s ~= nil then return s end
      end
    end
  end
  local scripts = interpreted_scripts(procs)
  for _, p in ipairs(procs) do
    local script = scripts[p.pid]
    if script ~= nil then
      for _, name in ipairs(names) do
        if script == entry(name).process then
          local s = found(p, name)
          if s ~= nil then return s end
        end
      end
    end
  end
  if without_id ~= nil then return without_id end
  return nil, "이 탭에서 돌고 있는 에이전트를 찾지 못했어요"
end

local function source_name(s)
  return (s.name ~= nil and s.name ~= "") and s.name or s.title
end

local function default_label(s, agent)
  if agent ~= nil then return source_name(s) .. " → " .. agent_title(agent) end
  return source_name(s) .. " 포크"
end

-- Why the agent in a tab can't be forked from outside, or nil when it can.
local function cannot_fork(s)
  local a = entry(s.agent)
  if a ~= nil and type(a.fork) == "string" and a.fork ~= "" then
    if needs_session(a) and s.id == nil then
      local hint = type(a.session) == "string" and SESSION_HINTS[a.session] or nil
      if type(hint) == "function" then hint = hint() end
      return s.title .. " 대화의 ID를 찾지 못했어요" .. (type(hint) == "string" and (". " .. hint) or "")
    end
    return nil
  end
  if a ~= nil and a.fork_hint ~= nil then return a.fork_hint end
  return "이 에이전트(" .. s.title .. ")는 밖에서 포크하는 명령이 없어요"
end

-- Where to look for agent commands. The Rex server's own PATH is usually short,
-- so add the folders installers commonly use, and nvm's.
local function search_dirs()
  local home = os.getenv("HOME") or ""
  local dirs, seen = {}, {}
  local function add(d)
    if d ~= nil and d ~= "" and not seen[d] then
      seen[d] = true
      dirs[#dirs + 1] = d
    end
  end
  for d in (os.getenv("PATH") or ""):gmatch("[^:]+") do add(d) end
  for _, d in ipairs({ "/.local/bin", "/bin", "/.bun/bin", "/.cargo/bin", "/.npm-global/bin",
                       "/.volta/bin", "/.deno/bin", "/.local/share/pnpm",
                       "/.local/share/mise/shims", "/.asdf/shims" }) do
    add(home .. d)
  end
  add("/opt/homebrew/bin")
  add("/usr/local/bin")
  local r = rex.exec({ "/bin/sh", "-c",
    'for d in "$HOME"/.nvm/versions/node/*/bin; do [ -d "$d" ] && echo "$d"; done' }, { timeout = 2 })
  if r ~= nil and type(r.stdout) == "string" then
    for d in r.stdout:gmatch("[^\n]+") do add(d) end
  end
  return dirs
end

local function receiver_bin(a)
  return a.bin or a.run:match("^%s*([^%s;|&]+)")
end

local function find_command(bin, dirs)
  if bin == nil or bin == "" then return nil end
  if bin:find("/", 1, true) ~= nil then return file_exists(bin) and bin or nil end
  for _, d in ipairs(dirs) do
    if file_exists(d .. "/" .. bin) then return d .. "/" .. bin end
  end
  return nil
end

-- The agents that can take a handoff, in list order, with where each one's
-- command was found (nil when it wasn't).
local function list_receivers()
  local dirs = search_dirs()
  local out = {}
  for _, name in ipairs(agent_names()) do
    local a = receiver(name)
    if a ~= nil then
      local bin = receiver_bin(a)
      out[#out + 1] = { name = name, title = a.title or name, command = bin, found = find_command(bin, dirs) }
    end
  end
  return out
end

-- Claude Code keeps a conversation in projects/<folder name>/<session ID>.jsonl,
-- where the folder name is the launch folder with every other character than
-- letters and digits turned into "-". Long paths are shortened, so search when
-- that guess misses.
local function transcript_path(s)
  local projects = claude_dir() .. "/projects"
  local guess = projects .. "/" .. (s.cwd or ""):gsub("[^%w]", "-") .. "/" .. s.id .. ".jsonl"
  if file_exists(guess) then return guess end
  local r = rex.exec({ "find", projects, "-maxdepth", "2", "-name", s.id .. ".jsonl" }, { timeout = 3 })
  if r ~= nil and type(r.stdout) == "string" then return r.stdout:match("[^\n]+") end
  return nil
end

-- Turns a Claude Code transcript (JSON lines) into Markdown: what the person
-- and Claude wrote, and a line for each tool call. Tool output is left out.
local TRANSCRIPT_TO_MARKDOWN = [==[
fromjson?
| select(type == "object" and (.type == "user" or .type == "assistant"))
| select(((.isSidechain // false) or (.isMeta // false)) | not)
| . as $m
| ($m.message.content // "") as $c
| if ($c | type) == "string" then {who: $m.type, text: $c}
  elif ($c | type) == "array" then
    $c[]
    | if .type == "text" then {who: $m.type, text: .text}
      elif .type == "tool_use" then {who: "tool", text: (.name + " " + ((.input | tojson) | .[0:300]))}
      else empty end
  else empty end
| if .who == "user" then "\n## 사용자\n\n" + .text
  elif .who == "assistant" then "\n## Claude\n\n" + .text
  else "- 도구: " + .text end
]==]

-- The end of the scripts below: run the command line in $run. If it fails
-- within 10 seconds, say so and wait for Enter, so the tab doesn't just close.
-- With job control (set -m) the agent gets the terminal to itself, as it would
-- from a shell, so Rex sees it as the tab's program and the tab can be forked
-- again. A Ctrl+Z that stops it resumes it, since there is no shell to go to.
local RUN = [==[
set -m
started=$(date +%s)
/bin/sh -c "$run"
status=$?
while [ "$status" -ge 128 ] && [ -n "$(jobs -s)" ]; do
  fg >/dev/null 2>&1
  status=$?
done
if [ "$status" -ne 0 ] && [ $(( $(date +%s) - started )) -lt 10 ]; then
  printf '\n명령이 실패했어요 (종료 코드 %s): %s\n' "$status" "${shown:-$run}"
  echo "Enter를 누르면 닫혀요."; read -r dummy
fi
exit "$status"
]==]

-- Run by sh in the new tab: write the conversation, readable only by you, to a
-- folder of its own, then start the agent's command line.
-- Arguments: transcript, filter, command, command line, then the HANDOFF_ values.
local HANDOFF_SCRIPT = [==[
umask 077
transcript=$1 filter=$2 bin=$3 run=$4 shown=
HANDOFF_DIR=$5 HANDOFF_FILE=$6 HANDOFF_PROMPT=$7 HANDOFF_SESSION=$8 HANDOFF_CWD=$9
export HANDOFF_DIR HANDOFF_FILE HANDOFF_PROMPT HANDOFF_SESSION HANDOFF_CWD
if ! command -v "$bin" >/dev/null 2>&1; then
  printf '"%s" 명령을 찾지 못했어요. 설치한 뒤 새 터미널에서 실행되는지 확인해 주세요.\n' "$bin"
  echo "Enter를 누르면 닫혀요."; read -r dummy; exit 1
fi
mkdir -p "$HANDOFF_DIR" || exit 1
{
  printf '# Claude Code 대화 기록\n\n- 세션: %s\n- 폴더: %s\n' "$HANDOFF_SESSION" "$HANDOFF_CWD"
  if command -v jq >/dev/null 2>&1; then jq -r -R "$filter" "$transcript"; else cat "$transcript"; fi
} > "$HANDOFF_FILE" || exit 1
]==] .. RUN

-- Run by sh in the new tab: start the agent's fork command line.
-- Arguments: the session ID (may be empty), the command line, and how to show
-- it in a message.
local FORK_SCRIPT = 'FORK_SESSION=$1 run=$2 shown=$3\nexport FORK_SESSION\n' .. RUN

-- A command line to show in a message: for a script, its last line, which
-- starts the agent, rather than the whole script.
local function shown_command(cmd)
  if not cmd:find("\n", 1, true) then return cmd end
  local last = ""
  for line in cmd:gmatch("[^\n]+") do
    if line:match("%S") then last = line end
  end
  return "… " .. (last:gsub("^%s+", ""))
end

local function handoff_layout(s, name, opts, transcript, index)
  local a = receiver(name)
  local base = (os.getenv("TMPDIR") or "/tmp"):gsub("/$", "") .. "/rex-agent-fork"
  local dir = string.format("%s/%s-%d-%d", base, s.id, os.time(), index)
  local vars = { file = dir .. "/conversation.md", cwd = s.cwd or "", note = opts.note or "" }
  vars.request = fill(vars.note ~= "" and M.request_with_note or M.request, vars)
  return rex.layout.block{
    flavor = SHELL,
    options = {
      command = { "/bin/sh", "-c", HANDOFF_SCRIPT, "sh", transcript, TRANSCRIPT_TO_MARKDOWN,
                  receiver_bin(a), a.run, dir, vars.file, fill(M.prompt, vars),
                  s.id, s.cwd or "" },
      -- Read ~/.zshrc too, so the agent is found on the PATH it sets.
      interactive = true,
      cwd = s.cwd,
    },
  }
end

local function fork_layout(s)
  return rex.layout.block{
    flavor = SHELL,
    options = {
      command = { "/bin/sh", "-c", FORK_SCRIPT, "sh", s.id or "", entry(s.agent).fork,
                  shown_command(entry(s.agent).fork) },
      interactive = true,
      cwd = s.cwd,
    },
  }
end

-- Asks a Rex app to show a new session. An action run from the palette queues
-- the request for after it returns. The palette list runs under `rex do`, which
-- has no app of its own, so it asks the app whose key opened it. A key function
-- asks nothing: waiting on the app while it waits on the key could stall it.
local function show_session(ctx, opts, session_id)
  local args = { session_id = session_id }
  if opts.client ~= nil and opts.client ~= "" then
    pcall(rex.client.perform, {
      client_id = opts.client, action = "session.select", args = args, timeout_ms = 2000,
    })
  elseif ctx.origin == "palette" then
    pcall(rex.client.queue, "session.select", args)
  end
end

-- Opens the fork or handoff. Returns what it made, or nil and why not.
local function launch(ctx, s, opts, new_session)
  local count = math.floor(tonumber(opts.count) or 1)
  if count < 1 or count > MAX_COUNT then
    return nil, "count는 1부터 " .. MAX_COUNT .. "까지예요"
  end
  local agent = opts.agent
  if agent == "" or agent == s.agent then agent = nil end
  local transcript
  if agent ~= nil then
    if receiver(agent) == nil then
      local names = {}
      for _, name in ipairs(agent_names()) do
        if receiver(name) ~= nil then names[#names + 1] = name end
      end
      return nil, "넘길 수 있는 에이전트가 아니에요: " .. tostring(agent) .. " (넘길 수 있는 것: " .. table.concat(names, ", ") .. ")"
    end
    if s.agent ~= "claude" then
      return nil, "다른 에이전트에게 넘기기는 지금 Claude Code 탭에서만 돼요"
    end
    if s.id == nil then return nil, "Claude Code 대화의 ID를 찾지 못했어요" end
    transcript = transcript_path(s)
    if transcript == nil then return nil, "Claude Code 대화 기록 파일을 찾지 못했어요" end
  else
    local why = cannot_fork(s)
    if why ~= nil then return nil, why end
    if entry(s.agent).latest and count > 1 then
      return nil, s.title .. " 포크는 가장 최근 대화를 가져와서 한 번에 하나만 돼요"
    end
  end

  local base = opts.label
  if base == nil or base == "" then base = default_label(s, agent) end
  local function layout(i)
    if agent ~= nil then return handoff_layout(s, agent, opts, transcript, i) end
    return fork_layout(s)
  end
  local function label(i) return count > 1 and (base .. "-" .. i) or base end
  local focus = opts.focus ~= false
  local result = { source = s.agent, session = s.id, cwd = s.cwd, agent = agent or s.agent, windows = {} }

  if new_session then
    local windows = {}
    for i = 1, count do
      windows[i] = { window_label = label(i), layout = layout(i) }
    end
    local r, e = rex.call("session.create", { label = base, initial_windows = windows })
    if r == nil then return nil, "새 세션을 만들지 못했어요: " .. tostring(e) end
    result.session_id = r.session_id
    for i, w in ipairs(r.initial_windows or {}) do
      result.windows[i] = { window_id = w.window_id, block_id = w.block_ids and w.block_ids[1], label = label(i) }
    end
    if focus then show_session(ctx, opts, r.session_id) end
    return result
  end

  for i = 1, count do
    local w, e = rex.session.new_window{
      window_label = label(i),
      focus = focus and i == 1,
      layout = layout(i),
    }
    if w == nil then return nil, "탭을 만들지 못했어요: " .. tostring(e) end
    result.windows[i] = { window_id = w.window_id, block_id = w.block_ids and w.block_ids[1], label = label(i) }
  end
  return result
end

local function fork(ctx, opts, new_session)
  local s, err = find_agent(ctx.block_id)
  if s == nil then error(err, 0) end
  local result, problem = launch(ctx, s, opts, new_session)
  if result == nil then error(problem, 0) end
  return result
end

-- The places a fork can go, for the palette list.
local function target_items(s, with_details)
  local items = {}
  if cannot_fork(s) == nil then
    local latest = entry(s.agent).latest
    items[#items + 1] = {
      id = "tab", title = "새 탭에서 " .. s.title .. " 포크", icon = "terminal",
      subtitle = latest and "이 폴더에서 가장 최근에 쓴 대화를 포크해요" or "이 대화를 이어받아요",
    }
    items[#items + 1] = {
      id = "session", title = "새 Rex 세션에서 " .. s.title .. " 포크", icon = "plus",
      subtitle = latest and "이 폴더에서 가장 최근에 쓴 대화를 포크해요" or "세션을 새로 만들어 포크",
    }
  end
  if s.agent == "claude" then
    items[#items + 1] = {
      id = "agent", title = "다른 에이전트에게 넘기기", subtitle = "설치된 에이전트를 찾아서 골라요", icon = "link",
    }
  end
  if with_details and #items > 0 then
    items[#items + 1] = {
      id = "details", title = "세부 설정…", subtitle = "이름, 개수, 에이전트에게 할 말", icon = "gear",
    }
  end
  return items
end

-- Shows a message in the palette. The list runs under `rex do`, whose output
-- nobody sees, so this is how a problem reaches the person who pressed the key.
local function tell(message, hint, timeout)
  rex.ui.pick{
    title = message,
    timeout = timeout,
    items = { { id = "ok", title = "확인", subtitle = hint } },
  }
end

-- Looks for the installed agents and asks which one to hand off to.
-- Returns the agent's name, or nil and why not.
local function choose_agent(timeout)
  local home = os.getenv("HOME") or ""
  local items = {}
  for _, a in ipairs(list_receivers()) do
    if a.found ~= nil then
      local where = a.found
      if home ~= "" and where:sub(1, #home + 1) == home .. "/" then
        where = "~" .. where:sub(#home + 1)
      end
      items[#items + 1] = { id = a.name, title = a.title, subtitle = where, icon = "terminal" }
    end
  end
  if #items == 0 then
    tell("설치된 에이전트를 찾지 못했어요",
      "rex do agent_fork_menu list=true 로 찾는 에이전트를 볼 수 있어요", timeout)
    return nil, "no_agent"
  end
  return rex.ui.pick{
    title = "어느 에이전트에게 넘길까요?",
    placeholder = "설치된 에이전트",
    timeout = timeout,
    items = items,
  }
end

local STARTS = { tab = true, session = true, agent = true, details = true }

-- Asks in the command palette where to fork, then forks. One choice is enough;
-- "세부 설정…" also asks for the name, and the count or what to tell the agent.
-- Every Rex app connected to the server shows the questions; the first answer
-- wins. args.client is set when a key opened the list; problems are then shown
-- in the palette too. args.start skips the first question.
local function menu(ctx, args)
  if args.list == true then
    local found = {}
    for _, a in ipairs(list_receivers()) do found[a.name] = a end
    local out = {}
    for _, name in ipairs(agent_names()) do
      local a = entry(name)
      out[#out + 1] = {
        name = name, title = a.title or name,
        fork = cannot_fork({ agent = name, title = a.title or name, id = "?" }) == nil,
        handoff = found[name] ~= nil,
        command = found[name] and found[name].command or nil,
        found = found[name] and found[name].found or false,
      }
    end
    return { agents = out }
  end
  local timeout = tonumber(args.timeout)
  -- Opened by a person, from a key or the palette: say what went wrong there,
  -- since nobody sees the output of the `rex do` a key starts.
  local asked = args.from == "key" or (args.client ~= nil and args.client ~= "")
    or ctx.origin == "key" or ctx.origin == "palette"
  local function fail(problem, hint)
    if asked then tell(problem, hint, timeout) end
    error(problem, 0)
  end
  local s, err = find_agent(ctx.block_id)
  if s == nil then fail(err, "포크할 에이전트가 돌고 있는 탭에서 눌러 주세요") end

  local choice, why = args.start, nil
  if choice == nil or choice == "" then
    local items = target_items(s, true)
    if #items == 0 then fail(cannot_fork(s)) end
    choice, why = rex.ui.pick{
      title = source_name(s) .. " 포크",
      placeholder = "어디서 이어갈까요?",
      timeout = timeout,
      items = items,
    }
    if choice == nil then return { cancelled = why } end
  elseif not STARTS[choice] then
    fail("start는 tab, session, agent, details 가운데 하나예요: " .. tostring(choice))
  elseif choice == "agent" and s.agent ~= "claude" then
    fail("다른 에이전트에게 넘기기는 지금 Claude Code 탭에서만 돼요")
  end
  local details = choice == "details"
  if details then
    local items = target_items(s, false)
    if #items == 0 then fail(cannot_fork(s)) end
    choice, why = rex.ui.pick{
      title = "세부 설정",
      placeholder = "어디서 이어갈까요?",
      timeout = timeout,
      items = items,
    }
    if choice == nil then return { cancelled = why } end
  end
  local opts = { focus = true, client = args.client }
  if choice == "agent" then
    opts.agent, why = choose_agent(timeout)
    if opts.agent == nil then return { cancelled = why } end
  end

  if details then
    local name, why2 = rex.ui.input{
      title = choice == "session" and "세션 이름" or "탭 이름",
      value = default_label(s, opts.agent),
      confirm = "다음",
      timeout = timeout,
    }
    if name == nil then return { cancelled = why2 } end
    opts.label = name
    if opts.agent ~= nil then
      local note, why3 = rex.ui.input{
        title = agent_title(opts.agent) .. "에게 할 말",
        placeholder = "비워 두면 기록을 읽고 정리한 뒤 지시를 기다려요",
        confirm = "넘기기",
        timeout = timeout,
      }
      if note == nil then return { cancelled = why3 } end
      opts.note = note
    elseif not entry(s.agent).latest then
      local n, why4 = rex.ui.pick{
        title = "몇 개 띄울까요?",
        timeout = timeout,
        items = {
          { id = "1", title = "1개" }, { id = "2", title = "2개" },
          { id = "3", title = "3개" }, { id = "4", title = "4개" },
        },
      }
      if n == nil then return { cancelled = why4 } end
      opts.count = tonumber(n)
    end
  end
  local result, problem = launch(ctx, s, opts, choice == "session")
  if result == nil then fail("포크하지 못했어요: " .. problem) end
  return result
end

-- The rex command, for starting the palette list outside a key function.
local function rex_bin()
  local dir = os.getenv("REX_BIN_DIR")
  if dir ~= nil and dir ~= "" and file_exists(dir .. "/rex") then return dir .. "/rex" end
  local bundled = (os.getenv("HOME") or "")
    .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  if file_exists(bundled) then return bundled end
  return "rex"
end

-- A function for rex.bind that forks at once, without the list. Rex sends a key
-- bound to a function to the terminal the person is looking at and passes that
-- block as ctx.block_id, so the fork comes from the tab on screen.
function M.key(opts)
  opts = opts or {}
  return function(ctx)
    fork(ctx, opts, opts.session == true)
    return true
  end
end

-- A function for rex.bind that opens the palette list. A key function can't
-- show questions and must finish within 5 seconds, so it starts
-- `rex do agent_fork_menu` for the tab on screen and returns. That action also
-- says in the palette when the tab can't be forked.
-- opts.start = "agent" goes straight to picking an agent ("details" to the
-- detailed questions); opts.timeout: seconds to wait for each answer (Rex's
-- default is 300).
function M.menu_key(opts)
  opts = opts or {}
  return function(ctx)
    local argv = { rex_bin(), "do", "agent_fork_menu", "from=key" }
    if ctx.session_id ~= nil then
      argv[#argv + 1] = "-s"
      argv[#argv + 1] = ctx.session_id
    end
    if ctx.block_id ~= nil then
      argv[#argv + 1] = "-b"
      argv[#argv + 1] = ctx.block_id
    end
    if ctx.client_id ~= nil then argv[#argv + 1] = "client=" .. ctx.client_id end
    if opts.start ~= nil then argv[#argv + 1] = "start=" .. tostring(opts.start) end
    if opts.timeout ~= nil then argv[#argv + 1] = "timeout=" .. tostring(opts.timeout) end
    local h, e = rex.exec.start(argv, { detach = true, stdout = false, stderr = false })
    if h == nil then error("포크 목록을 열지 못했어요: " .. tostring(e), 0) end
    return true
  end
end

local FORK_ARGS = {
  count = "integer?", focus = "boolean?", label = "string?",
  agent = "string?", note = "string?", client = "string?",
}

rex.action{
  name = "agent_fork",
  title = "에이전트 포크: 새 탭",
  description = "탭에서 돌고 있는 에이전트를 이 세션의 새 탭에 포크해요. agent를 주면 Claude Code 대화를 그 에이전트에게 넘겨요.",
  category = "Agent",
  keywords = "agent fork 포크 에이전트 claude codex resume tab",
  args = FORK_ARGS,
  run = function(ctx, args) return fork(ctx, args, false) end,
}

rex.action{
  name = "agent_fork_session",
  title = "에이전트 포크: 새 세션",
  description = "탭에서 돌고 있는 에이전트를 새 Rex 세션에 포크해요.",
  category = "Agent",
  keywords = "agent fork 포크 에이전트 claude codex resume session",
  args = FORK_ARGS,
  run = function(ctx, args) return fork(ctx, args, true) end,
}

rex.action{
  name = "agent_fork_menu",
  title = "에이전트 포크…",
  description = "새 탭, 새 세션, 다른 에이전트 가운데 어디서 이어갈지 고른 뒤 포크해요.",
  category = "Agent",
  keywords = "agent fork 포크 에이전트 handoff 넘기기 menu",
  args = { client = "string?", timeout = "integer?", list = "boolean?", start = "string?", from = "string?" },
  run = function(ctx, args) return menu(ctx, args) end,
}

return M
