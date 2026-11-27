-- Enchantment: a raised blade wreathed in flame, burning runes (the words)
-- rising off it.
return function(K, L)
  local F, S, G, W = K.RAMPS.fire, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, F, 18, 12)
  K.glow(L.bg, 18, 13, 15, F[4], 0.6)
  -- Flame sheath along the blade.
  L.art:fill(K.stroke({ 11, 23, 26.5, 3.5 }, function(t) return 5 - t * 2 end), function(x, y, ix, iy)
    return K.at({ F[3], F[4], F[5] }, K.noise(x * 0.7, y * 0.7), ix, iy, true)
  end)
  K.sword(L.art, 6, 28, 26.5, 3.5, 3, S, G, W)
  L.art:fill(K.stroke({ 12.5, 20.5, 25, 5 }, 0.9), F[6])
  L.outline_colour = F[1]
  -- Runes: three small burning glyphs drifting up the left.
  local runes = {
    { 5, 13, { 0, 0, 0, 4, 0, 2, 2, 0 } },
    { 9, 6, { 0, 4, 1, 0, 2, 4, 0.2, 2.3, 1.8, 2.3 } },
    { 15, 2, { 0, 0, 2, 2, 0, 4 } },
  }
  for _, r in ipairs(runes) do
    local pts = {}
    for i = 1, #r[3], 2 do pts[#pts + 1] = r[1] + r[3][i]; pts[#pts + 1] = r[2] + r[3][i + 1] end
    L.bg:fill(K.disc(r[1] + 1, r[2] + 2, 3), F[4], 0.35)
    L.fx:path(pts, F[6])
  end
  L.fx:dot(28, 9, F[6]); L.fx:dot(22, 16, F[6]); L.fx:dot(29, 2, F[7])
end
