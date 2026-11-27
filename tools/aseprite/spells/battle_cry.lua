-- Battle Cry: a raised sword ringed by sound waves.
return function(K, L)
  local O, S, G, W = K.RAMPS.warcry, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, O)
  K.glow(L.bg, 16, 14, 10, O[4], 0.45)
  for i, r in ipairs({ 9.5, 12.5 }) do
    local c = i == 1 and O[6] or O[5]
    L.fx:fill(K.arc(16, 15, r - 0.6, r + 0.6, -0.55, 0.55), c)
    L.fx:fill(K.arc(16, 15, r - 0.6, r + 0.6, math.pi - 0.55, math.pi + 0.55), c)
  end
  -- Blade, lit from the left edge, with a central fuller.
  L.art:fill(K.poly({ 14, 21, 14, 8, 16, 4, 18, 8, 18, 21 }), function(x) return x < 16 and S[6] or S[4] end)
  L.art:line(16, 7, 16, 20, S[3])
  L.art:fill(K.rect(10.5, 21, 21.5, 22.9), function(x) return x < 16 and G[5] or G[4] end)
  L.art:fill(K.rect(15, 23, 17, 26.9), W[3])
  L.art:dot(15, 24, W[4]); L.art:dot(15, 26, W[4])
  L.art:fill(K.disc(16, 28, 1.7), G[4])
  L.outline_colour = O[1]
  L.fx:dot(15, 6, S[7]); L.fx:dot(11, 21, G[6])
end
