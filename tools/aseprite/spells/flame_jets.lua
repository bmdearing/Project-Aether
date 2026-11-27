-- Flame Jets: a gauntleted hand thrust forward, a torrent of fire roaring
-- out of the palm and widening into the frame.
return function(K, L)
  local F, S = K.RAMPS.fire, K.RAMPS.steel
  K.backdrop(L.bg, F, 20, 12)
  K.glow(L.bg, 20, 13, 17, F[4], 0.6)
  -- Cone of fire from the palm at (8, 24) to the upper right.
  local function cone(spread, len)
    return K.poly({ 8, 24, 8 + len - spread * 0.5, 24 - len - spread * 0.5, 8 + len + spread * 0.6, 24 - len + spread * 0.6 })
  end
  local billow = function(x, y)
    local d = math.sqrt((x - 8) ^ 2 + (y - 24) ^ 2)
    return K.noise(x * 0.45, y * 0.45) * 3 > (d * 0.12)
  end
  L.art:fill(K.union(cone(20, 26), K.inter(cone(28, 30), billow)), function(x, y, ix, iy)
    local d = math.sqrt((x - 8) ^ 2 + (y - 24) ^ 2) / 30
    return K.at({ F[7], F[6], F[5], F[4], F[3] }, d + (K.noise(x * 0.5, y * 0.5) - 0.5) * 0.35, ix, iy, true)
  end)
  L.art:fill(cone(6, 14), F[7])
  -- Open hand, palm out, fingers splayed round the source of the jet.
  local hand = K.union(
    K.ellipse(5, 27, 5.5, 5),
    K.seg(4, 24, 2, 15.5, 2.2), K.seg(6.5, 23.5, 7, 14.5, 2.2), K.seg(9, 24.5, 11.5, 17, 2.1),
    K.seg(10, 27.5, 15, 23.5, 2), K.seg(1, 29, -2, 23, 2.4),
    K.poly({ -1, 34, 0, 28, 9, 29, 10, 34 })
  )
  L.art:fill(hand, "#1c1414")
  L.art:rim(hand, F[5], 1, -1)
  L.art:rim(hand, F[4], 0, -1)
  L.outline_colour = F[1]
  for i = 0, 8 do
    L.fx:dot(12 + K.noise(i * 2.2, 1) * 19, 2 + K.noise(i * 1.3, 6) * 16, F[6])
  end
end
