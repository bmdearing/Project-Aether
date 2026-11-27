-- Entropic Decay: a field spreading over the ground in which the world's
-- structure comes apart, tiles of it lifting away and unravelling.
return function(K, L)
  local E = K.RAMPS.entropic
  K.backdrop(L.bg, E, 16, 22)
  K.glow(L.bg, 16, 22, 15, E[4], 0.55)
  -- The field: a perspective ellipse with an orderly grid, broken toward the rim.
  local field = K.ellipse(16, 23, 15, 6.5)
  L.bg:fill(field, function(x, y, ix, iy)
    local d = math.sqrt(((x - 16) / 15) ^ 2 + ((y - 23) / 6.5) ^ 2)
    if d > 0.55 and K.noise(x * 0.8, y * 1.6) < d - 0.35 then return nil end
    local gx, gy = (x - 16) / (0.6 + (y - 16) * 0.08), y
    local line = (math.abs(gx % 3) < 0.45) or (math.abs(gy % 2.2) < 0.4)
    return line and E[5] or E[3]
  end)
  -- Tiles lifted off the field, rising and twisting.
  for i = 0, 9 do
    local x = 3 + K.noise(i * 2.7, 0.2) * 26
    local y = 3 + K.noise(i * 1.9, 5) * 15
    local s = 0.9 + (y / 18) * 1.3
    local a = K.noise(i, 9) * math.pi
    L.art:fill(K.poly({
      x + math.cos(a) * s, y + math.sin(a) * s * 0.6,
      x + math.cos(a + 1.57) * s, y + math.sin(a + 1.57) * s * 0.6,
      x + math.cos(a + 3.14) * s, y + math.sin(a + 3.14) * s * 0.6,
      x + math.cos(a + 4.71) * s, y + math.sin(a + 4.71) * s * 0.6,
    }), i % 3 == 0 and E[6] or E[5])
  end
  L.art:fill(K.poly(K.jagged_ellipse(16, 23, 3.6, 1.6, 10, 0.5, 2)), "#000000")
  L.outline_colour = E[1]
end
