-- Flame Wall: a wall of fire raised across the ground, receding into the
-- distance, too tall to see over.
return function(K, L)
  local F = K.RAMPS.fire
  K.backdrop(L.bg, F, 16, 18)
  -- Dark ground with the burning line it stands on.
  L.bg:fill(function(x, y) return y > 22 - x * 0.18 end, "#120908")
  K.glow(L.bg, 14, 19, 17, F[4], 0.65)
  -- Tongues of fire along a line from near-left (big) to far-right (small).
  for i = 0, 11 do
    local t = i / 11
    local x = 1 + t * 31
    local base = 28 - t * 8
    local h = (22 - t * 13) * (0.75 + K.noise(i * 2.7, 0.3) * 0.5)
    local w = 3.4 - t * 1.6
    L.art:fill(K.flame(x, base, w, h, (K.noise(i, 4) - 0.5) * 3), F[3])
    L.art:fill(K.flame(x, base, w * 0.66, h * 0.72, 0), F[4])
    L.art:fill(K.flame(x, base, w * 0.36, h * 0.42, 0), F[6])
  end
  L.art:fill(K.stroke({ -1, 28.6, 33, 19.6 }, 1.6), F[6])
  L.fx:line(0, 28.2, 32, 19.6, F[7])
  L.outline_colour = F[1]
end
