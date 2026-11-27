-- Decompose: inside the curse ring, a skull letting go of itself, its lower
-- half crumbling into motes of rot.
return function(K, L)
  local E, R = K.RAMPS.entropic, K.RAMPS.rot
  K.backdrop(L.bg, E, 16, 14)
  K.glow(L.bg, 16, 14, 13, R[3], 0.5)
  K.curse_ring(L.bg, 16, 16, 13.2, R[5], 0.8)
  -- Skull, eaten away from the bottom by dither.
  local skull = K.union(K.ellipse(16, 12.5, 7.5, 7), K.rect(11.5, 15, 20.5, 22))
  L.art:fill(skull, function(x, y, ix, iy)
    local keep = 1 - K.clamp((y - 15) / 8, 0, 1)
    if keep >= 1 or K.bayer(ix, iy, keep) then
      return K.at({ R[3], R[4], R[5], R[6] }, 1 - (y - 5) / 20 - (x - 16) / 40, ix, iy, true)
    end
  end)
  L.art:fill(K.ellipse(13, 13.5, 2.2, 2.4), "#08060a")
  L.art:fill(K.ellipse(19, 13.5, 2.2, 2.4), "#08060a")
  L.art:fill(K.poly({ 16, 15.5, 17.2, 18.2, 14.8, 18.2 }), "#08060a")
  for x = 13, 19, 1.5 do L.art:line(x, 19.5, x, 21, "#120e10") end
  L.art:path({ 16, 5.5, 17, 8, 15.5, 10 }, R[2])
  L.fx:dot(12.5, 12.8, E[6]); L.fx:dot(18.5, 12.8, E[6])
  L.outline_colour = E[1]
  -- Motes drifting down and away.
  for i = 0, 11 do
    local x = 10 + K.noise(i * 2.1, 0.3) * 12
    local y = 22 + K.noise(i * 1.6, 4) * 8
    L.fx:dot(x, y, i % 2 == 0 and R[5] or R[4])
  end
end
