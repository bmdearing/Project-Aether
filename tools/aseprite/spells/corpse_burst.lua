-- Corpse Burst: a body on the ground bursting in a gout of flame, bones and
-- embers thrown up with it.
return function(K, L)
  local F, R = K.RAMPS.fire, K.RAMPS.rock
  K.backdrop(L.bg, F, 16, 20)
  L.bg:fill(function(x, y) return y > 25 end, "#120a08")
  K.glow(L.bg, 16, 22, 16, F[4], 0.7)
  -- The gout: a wide burst of fire rising from the body.
  local burst = K.union(
    K.flame(16, 27, 9, 25, 0.5), K.flame(8, 27, 4.5, 15, -2.5), K.flame(24, 27, 4.5, 16, 2.5)
  )
  L.art:fill(burst, function(x, y, ix, iy)
    local u = (27 - y) / 25
    return K.at({ F[6], F[5], F[4], F[3] }, u + K.noise(x * 0.5, y * 0.5) * 0.3, ix, iy, true)
  end)
  L.art:fill(K.flame(16, 27, 5, 15, 0.3), F[6])
  L.art:fill(K.flame(16, 27, 2.5, 8, 0), F[7])
  -- The corpse: skull and a ribcage lying at the base, charred.
  L.art:fill(K.ellipse(6.5, 26.5, 3, 2.6), "#d8c8a8")
  L.art:fill(K.ellipse(5.6, 26.5, 0.8, 0.8), "#1a0c08"); L.art:fill(K.ellipse(7.6, 26.5, 0.8, 0.8), "#1a0c08")
  for i = 0, 3 do
    local x = 11 + i * 2.6
    L.art:fill(K.arc(x, 29, 2.2, 3, math.pi, math.pi * 2), "#c8b898")
  end
  L.art:fill(K.rect(9.5, 28.5, 22, 29.3), "#a89878")
  -- Bones and embers thrown into the air.
  L.art:fill(K.seg(25, 7, 28.5, 4.5, 1.1), "#d8c8a8")
  L.art:fill(K.seg(4, 9, 6.5, 12, 1.1), "#d8c8a8")
  L.outline_colour = F[1]
  for i = 0, 11 do
    L.fx:dot(2 + K.noise(i * 2.3, 1) * 28, 1 + K.noise(i * 1.7, 4) * 16, i % 3 == 0 and F[7] or F[6])
  end
end
