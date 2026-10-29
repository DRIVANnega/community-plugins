-- Minimize service: owns all window logic. Widget and launcher are thin clients.
-- IPC (service is a singleton, address it with "all"):
--   noctalia msg plugin DRIVANnega/minimize:service all minimize
--   noctalia msg plugin DRIVANnega/minimize:service all restore [0xADDRESS]
--   noctalia msg plugin DRIVANnega/minimize:service all restore-all

local order = {}      -- minimized addresses, oldest first
local lastSig = nil

local function park()
  local s = noctalia.getConfig("park_workspace")
  if type(s) ~= "string" or s == "" then s = "special:minimized" end
  return s
end

-- Does this client (from `hyprctl clients -j`) sit on the parking workspace?
-- Accepts special:foo, a number (10), or name:foo.
local function isParked(ws)
  if type(ws) ~= "table" then return false end
  local p = park()
  if ws.name == p then return true end
  local named = p:match("^name:(.+)$")
  if named and ws.name == named then return true end
  if tostring(ws.id) == p then return true end
  return false
end

-- Addresses end up inside shell commands, so only accept Hyprland's 0x<hex> form.
local function validAddr(a)
  return type(a) == "string" and a:match("^0x%x+$") ~= nil
end

local function fill(tmpl, addr)
  local s = tmpl:gsub("{park}", function() return park() end)
  s = s:gsub("{addr}", function() return addr end)
  return s
end

local function refresh()
  noctalia.runAsync("hyprctl clients -j", function(res)
    if not res or res.exitCode ~= 0 then return end
    local data = noctalia.json.decode(res.stdout)
    if type(data) ~= "table" then return end

    local present = {}
    for _, c in ipairs(data) do
      if type(c) == "table" and isParked(c.workspace) and validAddr(c.address) then
        present[c.address] = c
      end
    end

    -- keep known order, drop windows that are gone, add unknown ones as oldest
    local newOrder, seen = {}, {}
    for _, a in ipairs(order) do
      if present[a] and not seen[a] then
        table.insert(newOrder, a)
        seen[a] = true
      end
    end
    for a in pairs(present) do
      if not seen[a] then
        table.insert(newOrder, 1, a)
        seen[a] = true
      end
    end
    order = newOrder

    -- publish newest first
    local list, sig = {}, ""
    for i = #order, 1, -1 do
      local c = present[order[i]]
      local item = { address = c.address, class = c.class or "", title = c.title or "" }
      table.insert(list, item)
      sig = sig .. item.address .. "|" .. item.title .. "\n"
    end
    if sig ~= lastSig then
      lastSig = sig
      noctalia.state.set("minimized", list)
    end
  end)
end

local function minimizeActive()
  noctalia.runAsync("hyprctl activewindow -j", function(res)
    if not res or res.exitCode ~= 0 then return end
    local w = noctalia.json.decode(res.stdout)
    if type(w) ~= "table" or not validAddr(w.address) then
      noctalia.notify(noctalia.tr("notify.title"), noctalia.tr("notify.no_window"))
      return
    end
    if isParked(w.workspace) then
      return -- already minimized
    end
    local cmd = fill(noctalia.getConfig("minimize_cmd"), w.address)
    noctalia.runAsync(cmd, function()
      table.insert(order, w.address)
      refresh()
    end)
  end)
end

local function restore(addr)
  if not validAddr(addr) then return end
  noctalia.runAsync(fill(noctalia.getConfig("restore_cmd"), addr), function()
    refresh()
  end)
end

local function restoreLast()
  local addr = order[#order]
  if not addr then
    noctalia.notify(noctalia.tr("notify.title"), noctalia.tr("notify.none"))
    return
  end
  restore(addr)
end

local function restoreAll()
  if #order == 0 then
    noctalia.notify(noctalia.tr("notify.title"), noctalia.tr("notify.none"))
    return
  end
  local cmds = {}
  for _, a in ipairs(order) do
    table.insert(cmds, fill(noctalia.getConfig("restore_cmd"), a))
  end
  noctalia.runAsync(table.concat(cmds, " ; "), function()
    refresh()
  end)
end

function onIpc(event, payload)
  if event == "minimize" then
    minimizeActive()
  elseif event == "restore" then
    if payload and payload ~= "" then restore(payload) else restoreLast() end
  elseif event == "restore-all" then
    restoreAll()
  elseif event == "refresh" then
    refresh()
  else
    noctalia.log("unknown ipc event: " .. tostring(event))
  end
end

local haveHyprctl = noctalia.commandExists("hyprctl")
if not haveHyprctl then
  noctalia.notifyError("Minimize", "hyprctl not found - this plugin only supports Hyprland.")
end

function update()
  if not haveHyprctl then return end
  noctalia.setUpdateInterval(noctalia.getConfig("poll_ms") or 1500)
  refresh()
end
