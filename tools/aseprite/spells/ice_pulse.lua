-- Ice Pulse: a shimmering wave of frost racing out over the ground, ice
-- spikes bursting up along its leading edge.
return function(K, L)
  local C = K.RAMPS.cold
  K.backdrop(L.bg, C, 16, 18)
  K.glow(L.bg, 16, 20, 15, C[4], 0.5)
  -- Frosted ground inside the wave.
  L.bg:fill(K.ellipse(16, 21, 14.5, 7), function(x, y, ix, iy)
    local d = math.sqrt(((x - 16) / 14.5) ^ 2 + ((y - 21) / 7) ^ 2)
    return K.at({ C[2], C[3], C[4] }, d, ix, iy, true)
  end)
  for i = 0, 7 do
    local a = i * math.pi / 4 + 0.3
    L.bg:line(16, 21, 16 + math.cos(a) * 12, 21 + math.sin(a) * 5.8, C[5], 0.6)
  end
  -- Spikes on the ring: tall at the front, short at the back.
  for i = 0, 17 do
    local a = i / 18 * math.pi * 2 + 0.1
    local x, y = 16 + math.cos(a) * 14, 21 + math.sin(a) * 7
    local h = 3 + (math.sin(a) + 1) * 2.6 + K.noise(i * 1.3, 2) * 1.5
    local lean = math.cos(a) * 0.6
    L.art:fill(K.poly({ x - 1.3, y, x + lean * h * 0.4, y - h, x + 1.3, y }), function(px)
      return px < x + lean * 0.5 and C[6] or C[4]
    end)
  end
  L.outline_colour = C[1]
  L.fx:sparkle(16, 12, 2, C[7], C[5])
  L.fx:dot(9, 15, C[6]); L.fx:dot(24, 14, C[6])
end
