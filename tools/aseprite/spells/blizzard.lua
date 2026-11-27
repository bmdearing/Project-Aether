-- Blizzard: the sky over them turns to knives of ice, and keeps falling.
return function(K, L)
  local C, St = K.RAMPS.cold, K.RAMPS.storm
  K.backdrop(L.bg, C, 16, 26)
  -- Frosted ground.
  L.bg:fill(function(x, y) return y > 27 end, C[2])
  L.bg:fill(function(x, y) return y > 27 and y < 28.3 end, C[4])
  -- Falling ice daggers, slanted by the wind.
  for i = 0, 13 do
    local x = 1 + K.noise(i * 2.1, 0.3) * 30
    local y = 11 + K.noise(i * 1.4, 9.1) * 16
    local len = 3.5 + K.noise(i, 4) * 3
    local shape = K.shard(x, y, math.pi * 0.62, len, 0.75)
    L.art:fill(shape, i % 3 == 0 and C[7] or C[6])
    L.bg:line(x - 1.2, y - 3.5, x - 2.4, y - 7, C[4], 0.5)
  end
  for i = 0, 4 do
    local x = 4 + i * 6.3
    L.fx:line(x - 1.5, 27.5, x + 1.5, 27.5, C[7])
    L.fx:dot(x, 26.5, C[6])
  end
  -- The sky: a heavy dark cloud bank across the top.
  K.cloud(L.art, { { 4, 4, 6.5 }, { 13, 2, 7 }, { 22, 3.5, 7 }, { 30, 5, 6 }, { 9, 7.5, 5 }, { 19, 8, 5 }, { 27, 9, 4 } }, { St[2], St[3], St[4], St[5] })
  L.outline_colour = C[1]
end
