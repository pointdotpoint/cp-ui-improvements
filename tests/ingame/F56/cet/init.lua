-- TEST ONLY, never packaged or shipped. F56's launch copies this to
-- bin/x64/plugins/cyber_engine_tweaks/mods/ccui_f56_probe/ and takes it out again.
-- One command at a time in cmd.txt beside this file: "<id> <command> [arguments]". Its answer goes
-- to out.txt as lines "<id> <text>", the last one "<id> end". Everything about the menu is read by
-- reds/ccui_f56_probe.reds; here are only the clock, the frame times and the counters.
--   ready | state | rows | names | where WHAT INDEX | bar on|off
--   counts               since the last "counts": what ran, and which buttons were told of a handled event
--   time keys|clicks|fresh|ticks|read|lower|fold|filter N   milliseconds for one (ticks: the timer of the grid's box, counted apart)
--   click                the last real mouse click on the bar: milliseconds of the mod's own handler, and what ran in it
--   at | notes | guard on|off ROW     the pointer as the game has it | what clicks did | KeyGuard's wrap on a row's color button
--   frames start | frames typing | frames quiet | frames wait | frames stop
local wait = 0
local counts = {}
local LONG = 20                -- a frame with a key in it above this many ms is listed
local frames, marked, quiet, after, long, kind      -- frame times: all; the 3 from a key on; without a key; between; the long ones
local mark = 0
local skip = 0
local ran = {}                 -- the mod's functions that ran for the last key

local function out(id, s)
  local f = io.open("out.txt", "a")
  if not f then return end
  for line in (s .. "\n"):gmatch("([^\n]*)\n") do
    if line ~= "" then f:write(id .. " " .. line .. "\n") end
  end
  f:close()
end

local function count(what) counts[what] = (counts[what] or 0) + 1 end

local function probe() return Game.GetScriptableServiceContainer():GetService("CCUIF56Probe") end

local function stats(name, t)
  if #t == 0 then return name .. " n=0" end
  table.sort(t)
  local function at(p) return t[math.max(1, math.ceil(#t * p))] end
  return string.format("%s n=%d median=%.4f p95=%.4f p99=%.4f max=%.4f", name, #t, at(.5), at(.95), at(.99), t[#t])
end

local run = {}
function run.ready() return "ready=" .. tostring(probe():Ready()) end
function run.state() return probe():State() end
function run.rows() return probe():Rows() end
function run.names() return probe():Names() end
function run.where(what, index) return probe():Where(what, tonumber(index) or 0) end
function run.notes() return probe():Notes() end
function run.set(text) probe():Set(text) return "ok" end
function run.at() return probe():At() end
function run.guard(on, index) return "guard=" .. tostring(probe():Guard(on == "on", tonumber(index))) end

-- os.clock may only step once a millisecond. So: start right on a step, and afterwards count how long the next step takes to come.
local function edge()
  local t, n = os.clock(), 0
  repeat n = n + 1 until os.clock() ~= t
  return os.clock(), n
end
local click, started, inside, timing
local function clickbegins() if timing then inside = {} started = edge() end end
local function clickends()
  if not started then return end
  local t, n = edge()
  local t2, n2 = edge()        -- one whole step, counted right after: what a count is worth at this moment
  if #inside > 0 then click = { (t - started - n * (t2 - t) / n2) * 1000, inside } end     -- a release comes as several events, one is the click
  started, inside = nil, nil
end
function run.click(how)
  if how == "start" then timing, click = true, nil return "ok" end
  if not click then return "none" end
  local c = click
  click = nil
  return string.format("ms=%.4f ran=%s", c[1], table.concat(c[2], ","))
end
function run.fill() probe():Fill() return "ok" end
function run.empty() probe():Empty() return "ok" end
function run.bar(on) probe():Bar(on == "on") return "ok" end
function run.counts()
  local t = {}
  for k, v in pairs(counts) do t[#t + 1] = k .. "=" .. v end
  counts = {}
  table.sort(t)
  return "counts " .. table.concat(t, ";")
end
function run.time(what, n)
  n = tonumber(n)
  local p, t = probe(), os.clock()
  if what == "keys" then p:Keys(n) elseif what == "ticks" then p:Ticks(n) else p:Part(what, n) end
  return string.format("ms=%.5f", (os.clock() - t) * 1000 / n)
end
function run.frames(how)
  if how == "start" then frames, marked, quiet, after, long, kind, mark = {}, {}, {}, {}, {}, "wait", 0 return "ok" end
  if how ~= "stop" then kind, skip = how, 3 return "ok" end      -- the frames of this very command count for nobody
  local a = { stats("all", frames), stats("keys", marked), stats("quiet", quiet), stats("after", after) }
  for _, l in ipairs(long) do a[#a + 1] = "long " .. l end
  frames = nil
  return table.concat(a, "\n")
end

local MOD = "CPUIImprovements.CharacterCreator."
-- The search's own script: none of it may run while nobody uses the bar.
local OWN = { { "CCUIOptionSearch", "ReadRows" }, { "CCUIOptionSearch", "Filter" }, { "CCUIOptionSearch", "OnInput" },
  { "CCUISearchFocus", "OnEarlyRelease" } }
-- The buttons KeyGuard.reds covers.
local BUTTONS = { { "characterCreationBodyMorphOption", "OnNext" }, { "characterCreationBodyMorphOption", "OnPrev" },
  { "characterCreationBodyMorphColorOption", "OnNext" }, { "characterCreationBodyMorphColorOption", "OnPrev" },
  { "characterCreationVoiceOverSwitcher", "OnSwitch" }, { "characterCreationBodyMorphMenu", "OnRandomize" } }

registerForEvent("onInit", function()
  for _, o in ipairs(OWN) do
    local ok, err = pcall(function()
      Observe(MOD .. o[1], o[2], function()
        count("own") count(o[2])
        if mark < 3 then ran = {} end
        ran[#ran + 1] = o[2]
        if inside then inside[#inside + 1] = o[2] end
        mark = 3
      end)
    end)
    if not ok then out("0", "ERROR observe " .. o[2] .. ": " .. tostring(err)) end
  end
  Observe(MOD .. "CCUIOptionSearch", "OnBarRelease", clickbegins)
  ObserveAfter(MOD .. "CCUIOptionSearch", "OnBarRelease", clickends)
  -- The timer for a held key is Codeware's, in the class both boxes come from. The grid's box has
  -- always let it run (counted apart, as "gridtick"); the bar must not.
  Observe("Codeware.UI.TextInput", "OnHoldTick", function(box)
    if box:IsA(MOD .. "CCUISearchBar") then count("own") count("OnHoldTick") else count("gridtick") end
  end)
  for _, b in ipairs(BUTTONS) do
    Observe(b[1], b[2], function(_, e)
      count("button")
      if e:IsHandled() then count("handled") end
    end)
  end
  -- NEXT's click goes to the menu itself: "next" = it heard of one while the pointer is on NEXT, "finished" = the page is done.
  Observe("characterCreationBodyMorphMenu", "OnRelease", function(menu, e)
    if (e:IsAction("click") or e:IsAction("tap")) and menu:CCUIF56_NextHovered() then count("next") end
  end)
  Observe("characterCreationBodyMorphMenu", "ConfirmCustomizedCharacter", function() count("finished") end)
  Observe("inkPreviewGameController", "Rotate", function() count("rotate") end)
  out("0", "probe loaded")
end)

registerForEvent("onUpdate", function(dt)
  if frames then
    local ms = dt * 1000
    frames[#frames + 1] = ms
    if mark > 0 then
      marked[#marked + 1] = ms
      if ms > LONG and #long < 20 then
        long[#long + 1] = string.format("%.2f frame=%d ran=%s text=%s", ms, 4 - mark, table.concat(ran, ","), select(2, pcall(function() return probe():Text() end)))
      end
      mark = mark - 1
    elseif skip > 0 then skip = skip - 1
    elseif kind == "quiet" then quiet[#quiet + 1] = ms
    elseif kind == "typing" then after[#after + 1] = ms end
  end
  wait = wait + dt
  if wait < 0.1 then return end
  wait = 0
  local f = io.open("cmd.txt", "r")
  if not f then return end
  local line = f:read("*l") or ""
  f:close()
  os.remove("cmd.txt")
  local id, cmd, rest = line:match("^(%S+)%s+(%S+)%s*(.*)$")
  if not id or not run[cmd] then return out(id or "0", "ERROR unknown command\nend") end
  local a, b = rest:match("^(%S*)%s*(.*)$")
  local ok, answer = pcall(run[cmd], a, b)
  out(id, (ok and tostring(answer) or "ERROR " .. tostring(answer)) .. "\nend")
end)
