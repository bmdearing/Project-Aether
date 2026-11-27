-- Thunder Sweep: lightning tearing outward along the ground in every
-- direction from a scorched impact point.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 16, 16)
  L.bg:fill(function(x, y) return y > 10 end, "#0e0c16")
  K.glow(L.bg, 16, 19, 15, Y[4], 0.55)
  L.bg:fill(K.ellipse(16, 19, 5, 2), "#1d1726")
  -- Bolts in perspective: squashed vertically, longer toward the viewer.
  for i = 0, 9 do
    local a = i / 10 * math.pi * 2 + 0.15
    local reach = 13 + math.max(0, math.sin(a)) * 6
    local ex, ey = 16 + math.cos(a) * reach, 19 + math.sin(a) * reach * 0.48
    K.bolt(L.bg, L.art, L.fx, K.zigzag(16, 19, ex, ey, 5, 0.9, i * 2), Y, 1 + math.max(0, math.sin(a)) * 0.8)
  end
  L.art:fill(K.ellipse(16, 19, 3, 1.4), Y[6])
  L.outline_colour = "#05040a"
  L.fx:sparkle(16, 18.5, 2, Y[7], Y[6])
end
