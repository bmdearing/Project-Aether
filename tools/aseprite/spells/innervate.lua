-- Innervate: a phial of Aether refilling faster than it can be emptied,
-- motes streaming up into it and spilling over the lip.
return function(K, L)
  local A = K.RAMPS.aetheric
  K.backdrop(L.bg, A, 16, 18)
  K.glow(L.bg, 16, 19, 14, A[4], 0.6)
  -- Motes spiralling upward into the phial.
  for i = 0, 13 do
    local t = i / 13
    local a = t * math.pi * 3
    local x, y = 16 + math.cos(a) * (12 - t * 6), 31 - t * 10
    L.fx:dot(x, y, i % 2 == 0 and A[6] or A[5])
  end
  -- Glass: round body, neck, lip.
  local glass = K.union(K.disc(16, 19, 8.5), K.rect(13, 5.5, 19, 12), K.rect(12, 4, 20, 6))
  L.art:fill(glass, "#16302f")
  -- Liquid nearly to the neck, bright surface.
  L.art:fill(K.inter(K.union(K.disc(16, 19, 7.5), K.rect(14, 7, 18, 12)), function(x, y) return y > 8 end), function(x, y, ix, iy)
    return K.at({ A[6], A[5], A[4], A[3] }, (y - 8) / 19 + (x - 16) / 30, ix, iy, true)
  end)
  L.art:line(14, 8, 18, 8, A[7])
  -- Glass highlights.
  L.art:fill(K.arc(16, 19, 6.6, 7.6, math.pi * 1.05, math.pi * 1.45), "#e8fff8")
  L.art:line(13.6, 6, 13.6, 11, "#cfeee8")
  -- Overflow running down the side.
  L.fx:fill(K.drop(21.5, 10.5, 1), A[6])
  L.fx:line(20.5, 5, 21.5, 9, A[6])
  L.outline_colour = A[1]
end
