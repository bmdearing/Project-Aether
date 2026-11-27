-- Tornado: a churning funnel tearing up the ground, debris whirling round it.
return function(K, L)
  local St, R = K.RAMPS.storm, K.RAMPS.rock
  K.backdrop(L.bg, St, 16, 10)
  L.bg:fill(function(x, y) return y > 26 end, R[2])
  -- Dust kicked up at the base.
  L.bg:fill(K.ellipse(17, 27, 9, 3), function(x, y, ix, iy)
    if K.bayer(ix, iy, 0.6) then return R[4] end
  end)
  -- Funnel: wide at the top, pinched at the ground, wandering as it goes.
  local function mid(y) return 16 + math.sin(y * 0.18 + 0.5) * 2.5 + (y - 14) * 0.08 end
  local function half(y) return 1.6 + (27 - y) * 0.42 end
  local funnel = function(x, y) return y > -1 and y < 27.5 and math.abs(x - mid(y)) < half(y) end
  L.art:fill(funnel, function(x, y, ix, iy)
    local u = (x - mid(y)) / half(y)
    local band = math.sin(y * 1.4 - u * 2.2) * 0.18
    return K.at({ St[2], St[3], St[4], St[5], St[6] }, 0.65 - u * 0.35 + band, ix, iy, true)
  end)
  -- Swirl lines wrapping the funnel.
  for i = 0, 6 do
    local y = 3 + i * 3.4
    local h = half(y)
    L.fx:path({ mid(y) - h * 0.9, y - 0.6, mid(y), y + 0.7, mid(y) + h * 0.9, y - 0.4 }, St[6], 0.7)
  end
  L.outline_colour = "#050608"
  -- Debris caught in the wind.
  for i, d in ipairs({ { 4, 10 }, { 28, 14 }, { 6, 20 }, { 27, 23 }, { 26, 5 } }) do
    L.fx:fill(K.shard(d[1], d[2], i * 1.3, 2, 0.8), R[4])
    L.fx:dot(d[1] - 0.5, d[2] - 0.5, R[6])
  end
end
