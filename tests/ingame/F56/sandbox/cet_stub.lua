-- TEST ONLY, inside sandbox/rehearse.sh: runs the real cet/init.lua as CET would, on the made-up game.
local q, a = assert(io.open("/tmp/w/lq", "w")), assert(io.open("/tmp/w/la", "r"))
local function ask(s) q:write(s .. "\n") q:flush() local l = a:read("*l") if not l then os.exit() end return (l:gsub("\\n", "\n")) end
local obs, ev, svc = {}, {}, {}
function Observe(c, f, fn) obs[c .. "." .. f] = fn end
local late = {}
function ObserveAfter(c, f, fn) late[c .. "." .. f] = fn end
function registerForEvent(n, f) ev[n] = f end
Game = { GetScriptableServiceContainer = function() return { GetService = function(_, n) assert(n == "CCUIF56Probe") return svc end } end }
function svc:Ready() return ask("ready") == "true" end
function svc:State() return ask("state") end
function svc:Rows() return ask("rows") end
function svc:Names() return ask("names") end
local function busy(n) assert(type(n) == "number") local x = 0 for i = 1, n * 1000 do x = x + math.sin(i) end end
function svc:Notes() return ask("notes") end
function svc:Set(t) ask("set " .. t) end
function svc:At() return ask("at") end
function svc:Text() return "HAIR" end
function svc:Guard(on, i) assert(type(on) == "boolean" and type(i) == "number") return ask("guard " .. (on and "on" or "off") .. " " .. string.format("%d", i)) == "guard=true" end
function svc:Part(w, n) assert(type(w) == "string") busy(n) end
function svc:Fill() local f = assert(io.open("../../gamelog.log", "a")) f:write(os.date("[%Y-%m-%d %H:%M:%S UTC-03:00] [1] ") .. "[CCUIImprovements] Character Creator UI Improvements 1.3.0 ready\n") f:close() end
function svc:Empty() ask("empty") end
function svc:Where(w, i) assert(type(i) == "number") return ask("where " .. w .. " " .. string.format("%d", i)) end
function svc:Bar(on) assert(type(on) == "boolean") ask("bar " .. (on and "on" or "off")) end
svc.Keys = function(_, n) busy(n) end
svc.Ticks = function(_, n) assert(type(n) == "number") end
dofile("init.lua")
ev.onInit()
local M = "CPUIImprovements.CharacterCreator."
while true do
  local t = ask("tick")
  local dt = tonumber(t:match("^%S+"))
  for k, v in t:gmatch("(%a+)=(%d+)") do
    for i = 1, tonumber(v) do
      if k == "own" then obs[M .. "CCUIOptionSearch.OnInput"]() obs[M .. "CCUIOptionSearch.Filter"]()
      elseif k == "barclick" then      -- the mod's handler: other events of the same release first, then the click
        local n = M .. "CCUIOptionSearch.OnBarRelease"
        obs[n]() late[n]()
        obs[n]() obs[M .. "CCUIOptionSearch.ReadRows"]() obs[M .. "CCUIOptionSearch.Filter"]()
        local t = os.clock() while os.clock() - t < .0006 do end
        late[n]() obs[n]() late[n]()
      elseif k == "next" then obs["characterCreationBodyMorphMenu.OnRelease"]({ CCUIF56_NextHovered = function() return true end }, { IsAction = function(_, a) return a == "click" end })
      elseif k == "finished" then obs["characterCreationBodyMorphMenu.ConfirmCustomizedCharacter"]()
      elseif k == "rotate" then obs["inkPreviewGameController.Rotate"]()
      elseif k == "button" then local h = i <= tonumber(t:match("handled=(%d+)") or 0) obs["characterCreationBodyMorphOption.OnNext"](nil, { IsHandled = function() return h end }) end
    end
  end
  obs["Codeware.UI.TextInput.OnHoldTick"]({ IsA = function(_, c) return c ~= M .. "CCUISearchBar" end })
  ev.onUpdate(dt)
end
