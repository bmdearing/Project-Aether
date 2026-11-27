-- Intimidating Shout: a horned war-helm bellowing, its blast of sound
-- sending red tremors through the air.
return function(K, L)
  local S, B = K.RAMPS.steel, K.RAMPS.blood
  K.backdrop(L.bg, B, 16, 18)
  K.glow(L.bg, 16, 19, 15, B[3], 0.6)
  -- Sound blast: arcs spreading down and out from the mouth.
  for i, r in ipairs({ 8, 11.5, 15 }) do
    L.bg:fill(K.arc(16, 18, r - 0.6, r + 0.6, math.pi * 0.15, math.pi * 0.85), B[5], 1 - i * 0.22)
    L.bg:fill(K.arc(16, 18, r - 0.6, r + 0.6, -math.pi * 0.3, math.pi * 0.05), B[4], 0.8 - i * 0.2)
    L.bg:fill(K.arc(16, 18, r - 0.6, r + 0.6, math.pi * 0.95, math.pi * 1.3), B[4], 0.8 - i * 0.2)
  end
  -- Horns curling up and out.
  local horns = K.union(
    K.stroke({ 10, 9, 5.5, 6.5, 4, 2, 6, -1 }, function(t) return 3.2 - t * 2.6 end),
    K.stroke({ 22, 9, 26.5, 6.5, 28, 2, 26, -1 }, function(t) return 3.2 - t * 2.6 end)
  )
  L.art:fill(horns, function(x, y, ix, iy) return K.at({ "#d6c8a8", "#a89878", "#6e624c" }, (y - 1) / 9, ix, iy, true) end)
  -- Helm with a heavy brow and a gaping, shouting mouth.
  local helm = K.union(K.ellipse(16, 12, 7, 7), K.poly({ 9, 12, 23, 12, 21, 22, 16, 24.5, 11, 22 }))
  L.art:fill(helm, K.linear(9, 6, 23, 24, { S[5], S[4], S[3], S[2] }, true))
  L.art:fill(K.rect(10, 10.5, 22, 11.8), S[6])
  L.art:fill(K.poly({ 11, 13.2, 15, 13.6, 15, 14.6, 11.5, 14.4 }), "#050405")
  L.art:fill(K.poly({ 21, 13.2, 17, 13.6, 17, 14.6, 20.5, 14.4 }), "#050405")
  L.fx:dot(13, 13.9, B[6]); L.fx:dot(19, 13.9, B[6])
  L.art:fill(K.ellipse(16, 19.2, 3, 3.2), "#120204")
  L.art:fill(K.ellipse(16, 20, 1.8, 1.8), B[3])
  for x = 14, 18, 2 do L.art:dot(x, 16.4, "#e6e0d0") end
  L.outline_colour = "#060203"
end
