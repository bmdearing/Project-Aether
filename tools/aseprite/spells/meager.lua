-- Meager: inside the curse ring, a blade snapped and drained of colour,
-- its broken point falling away.
return function(K, L)
  local P, S, G, W = K.RAMPS.pale, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, P, 16, 16)
  K.glow(L.bg, 16, 16, 13, P[3], 0.45)
  K.curse_ring(L.bg, 16, 16, 13.2, P[5], 0.85)
  -- Hilt and the stub of blade, hanging point-down.
  K.sword(L.art, 16, 4, 16, 30, 4, P, P, W)
  L.art:cut(function(x, y) return y > 17.5 + (x - 14) * 0.5 and y < 21 + (x - 14) * 0.4 end)
  -- The broken-off point, tumbling to one side.
  L.art:fill(K.poly({ 20.5, 22.5, 24, 21.2, 26.5, 28.5, 23.5, 27 }), K.linear(20, 21, 26, 28, { P[5], P[4], P[3] }))
  -- Chips falling between.
  L.fx:dot(18.5, 20.5, P[6]); L.fx:dot(19.6, 23, P[5]); L.fx:dot(17.5, 24, P[4])
  L.outline_colour = "#060606"
end
