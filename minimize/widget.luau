-- Bar widget: shows how many windows are minimized.
--   left click   -> restore the most recently minimized window
--   right click  -> restore all
--   middle click -> minimize the focused window

local SERVICE = "DRIVANnega/minimize:service"
local hideEmpty = barWidget.getConfig("hide_when_empty") == true
local items = noctalia.state.get("minimized") or {}

local function short(s, n)
  if #s <= n then return s end
  return string.sub(s, 1, n - 1) .. "…"
end

local function render()
  local n = #items
  barWidget.setGlyph("minimize")
  barWidget.setText(n > 0 and tostring(n) or "")
  barWidget.setVisible(not (hideEmpty and n == 0))

  if n == 0 then
    barWidget.setTooltip(noctalia.tr("tooltip.empty"))
  else
    local lines = { noctalia.tr("tooltip.title") }
    for _, w in ipairs(items) do
      local name = (w.title ~= "" and w.title) or w.class
      table.insert(lines, "• " .. short(name, 40))
    end
    barWidget.setTooltip(table.concat(lines, "\n"))
  end
end

noctalia.state.watch("minimized", function(value)
  items = value or {}
  render()
end)
render()

local function send(event)
  noctalia.runAsync("noctalia msg plugin " .. SERVICE .. " all " .. event)
end

function onClick() send("restore") end
function onRightClick() send("restore-all") end
function onMiddleClick() send("minimize") end

function update()
  noctalia.setUpdateInterval(2000)
  items = noctalia.state.get("minimized") or {}
  render()
end
