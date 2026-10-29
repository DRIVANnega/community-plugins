-- Launcher provider: type "/min" to list minimized windows and restore one.

local SERVICE = "DRIVANnega/minimize:service"

function onQuery(text)
  local items = noctalia.state.get("minimized") or {}
  local results = {}

  for _, w in ipairs(items) do
    local name = (w.title ~= "" and w.title) or w.class
    local score = 1
    if text ~= "" then
      score = noctalia.fuzzyScore(text, w.class .. " " .. w.title)
    end
    if score then
      table.insert(results, {
        id = w.address,
        title = name,
        subtitle = w.class,
        glyph = "app-window",
        score = score,
      })
    end
  end

  if #results == 0 then
    results = { { id = "none", title = noctalia.tr("launcher.empty"), glyph = "minimize" } }
  end
  launcher.setResults(text, results)
end

function onActivate(id)
  if type(id) ~= "string" or not id:match("^0x%x+$") then return end
  noctalia.runAsync("noctalia msg plugin " .. SERVICE .. " all restore " .. id)
end
