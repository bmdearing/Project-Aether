-- Fracturing: inside the curse ring, a great helm splitting open along a
-- glowing crack, chips of it breaking away.
return function(K, L)
  local S, B = K.RAMPS.steel, K.RAMPS.blood
  K.backdrop(L.bg, B, 16, 16)
  K.glow(L.bg, 16, 15, 13, B[3], 0.5)
  K.curse_ring(L.bg, 16, 16, 13.2, B[5], 0.85)
  -- Great helm: rounded top, flat cheeks, eye slit, breaths.
  local helm = K.union(K.ellipse(16, 11, 7, 6), K.rect(9, 11, 23, 23), K.poly({ 9, 23, 23, 23, 21, 25, 11, 25 }))
  L.art:fill(helm, K.linear(9, 6, 23, 25, { S[6], S[5], S[4], S[3], S[2] }, true))
  L.art:fill(K.rect(10, 13.2, 22, 14.8), "#050405")
  L.art:line(16, 6, 16, 12.5, S[3])
  for _, y in ipairs({ 18, 20 }) do for x = 18.5, 21, 1.4 do L.art:dot(x, y, "#050405") end end
  -- The crack: dark gash with a red glow inside.
  local crack = K.zigzag(13, 4.5, 15.5, 25.5, 6, 1.3, 7)
  L.art:fill(K.stroke(crack, 1.6), "#050405")
  L.fx:path(crack, B[5])
  L.fx:path({ 14.5, 16, 11, 19, 10, 22 }, B[4])
  -- Chips flying off.
  L.art:fill(K.shard(7, 8.5, -2.4, 2.4, 0.9), S[4])
  L.art:fill(K.shard(25, 22, 0.6, 2.2, 0.8), S[3])
  L.outline_colour = "#060406"
end
