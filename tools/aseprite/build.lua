-- Builds pixel-art icons with Aseprite in batch mode.
--   Aseprite.exe -b --script-param set=spells --script-param ids=nova,comet
--                --script-param stage=all --script-param sheet=<png> --script build.lua
-- set    folder under tools/aseprite/ holding one <id>.lua per icon (default spells)
-- ids    comma list, or "all" (default) for every script in the set
-- stage  draw   = run the scripts into assets/icons/<set>/src/<id>.aseprite
--        export = flatten each .aseprite into assets/icons/<set>/<id>.png (8x)
--        all    = both (default). Hand-edited .aseprite files: use export only.
-- sheet  optional PNG path for a contact sheet (4x, 2x, 1x per icon)

local here = debug.getinfo(1, "S").source:sub(2):gsub("\\", "/"):match("(.*/)")
local K = dofile(here .. "iconkit.lua")
local root = here .. "../../"

local set = app.params["set"] or "spells"
local stage = app.params["stage"] or "all"
local script_dir = here .. set .. "/"
local src_dir = root .. "assets/icons/" .. set .. "/src/"
local out_dir = root .. "assets/icons/" .. set .. "/"
local SCALE = 8

local ids = {}
local param = app.params["ids"] or "all"
if param == "all" then
  for _, name in ipairs(app.fs.listFiles(script_dir)) do
    local id = name:match("^(.+)%.lua$")
    if id then table.insert(ids, id) end
  end
  table.sort(ids)
else
  for id in param:gmatch("[^,]+") do table.insert(ids, id) end
end

app.fs.makeAllDirectories(src_dir)
local flats = {}
for _, id in ipairs(ids) do
  if stage == "draw" or stage == "all" then
    local draw = dofile(script_dir .. id .. ".lua")
    local L = K.layers()
    draw(K, L)
    K.save(L, src_dir .. id .. ".aseprite")
  end
  if stage == "export" or stage == "all" then
    flats[#flats + 1] = K.export(src_dir .. id .. ".aseprite", out_dir .. id .. ".png", SCALE)
  end
  print("built " .. id)
end

local sheet = app.params["sheet"]
if sheet and #flats > 0 then
  local cols = math.min(#flats, tonumber(app.params["cols"] or "6"))
  local rows = math.ceil(#flats / cols)
  local cw, ch = K.N * 4 + 12, K.N * 6 + 24
  local img = Image(cols * cw, rows * ch, ColorMode.RGB)
  img:clear(app.pixelColor.rgba(27, 34, 48, 255))
  for i, flat in ipairs(flats) do
    local ox = ((i - 1) % cols) * cw + 6
    local oy = ((i - 1) // cols) * ch + 6
    local function blit(scale, bx, by)
      for y = 0, K.N - 1 do
        for x = 0, K.N - 1 do
          local p = flat:getPixel(x, y)
          if app.pixelColor.rgbaA(p) > 0 then
            for yy = 0, scale - 1 do
              for xx = 0, scale - 1 do img:drawPixel(bx + x * scale + xx, by + y * scale + yy, p) end
            end
          end
        end
      end
    end
    blit(4, ox, oy)
    blit(2, ox, oy + K.N * 4 + 8)
    blit(1, ox + K.N * 2 + 8, oy + K.N * 4 + 8 + K.N / 2)
  end
  img:saveAs(sheet)
  print("sheet " .. sheet)
end
