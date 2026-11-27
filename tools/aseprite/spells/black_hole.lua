-- Black Hole: three accretion arms spiralling into a lightless core.
return function(K, L)
  local E = K.RAMPS.entropic
  K.backdrop(L.bg, E)
  K.glow(L.bg, 16, 16, 12, E[4], 0.6)
  for arm = 0, 2 do
    local pts = {}
    for i = 0, 18 do
      local t = i / 18
      local a = arm * math.pi * 2 / 3 + t * math.pi * 1.5
      local r = 13.5 - t * 8.5
      pts[#pts + 1] = 16 + math.cos(a) * r
      pts[#pts + 1] = 16 + math.sin(a) * r
    end
    local shape = K.stroke(pts, function(t) return 1.4 + t * 2.2 end)
    L.art:fill(shape, function(x, y, ix, iy)
      local d = math.sqrt((x - 16) ^ 2 + (y - 16) ^ 2)
      return K.at({ E[3], E[4], E[5], E[6] }, 1 - (d - 5) / 9, ix, iy, true)
    end)
  end
  L.art:fill(K.disc(16, 16, 5.6), E[6])
  L.art:fill(K.disc(16, 16, 4.4), "#05020a")
  L.outline_colour = E[1]
  L.fx:dot(13, 12, E[7]); L.fx:dot(14, 11, E[7])
  L.fx:dot(5, 9, E[5]); L.fx:dot(27, 22, E[5]); L.fx:dot(9, 26, E[4])
end
