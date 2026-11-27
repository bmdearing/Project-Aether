-- Comet: a jagged mass of ice plunging out of the sky, trailing frozen vapour.
return function(K, L)
  local C = K.RAMPS.cold
  K.backdrop(L.bg, C, 24, 6)
  local hx, hy = 13, 19
  -- Vapour trail widening back toward the upper-right corner.
  L.bg:fill(K.poly({ hx - 6, hy - 5, 38, -4, 38, 10, hx + 5, hy + 6 }), K.linear(36, 0, hx, hy, { C[2], C[3], C[4] }, true), 0.75)
  L.bg:fill(K.poly({ hx - 3, hy - 3, 36, 0, 36, 5, hx + 3, hy + 3 }), K.linear(36, 0, hx, hy, { C[3], C[4], C[5] }, true), 0.7)
  for i, o in ipairs({ -6, -2, 3, 7 }) do
    local sx, sy = 22 + o * 0.7, 8 + o * 0.7
    L.fx:line(sx, sy, sx + 7 + i, sy - 7 - i, C[5], 0.7)
  end
  K.glow(L.bg, hx, hy, 12, C[5], 0.5)
  -- Faceted boulder, lit from the trail side.
  -- Irregular chunks: a lit crown (upper right), a mid band, a shadowed belly.
  L.art:fill(K.poly({ 4.5, 17, 7, 11, 12.5, 9.5, 18.5, 11, 21.5, 16, 20.5, 22, 16.5, 27, 9.5, 27.5, 5, 23.5 }), C[2])
  L.art:fill(K.poly({ 7, 11, 12.5, 9.5, 18.5, 11, 21.5, 16, 15.5, 15, 11, 16.5 }), C[5])
  L.art:fill(K.poly({ 12.5, 9.5, 18.5, 11, 15.5, 15, 13, 12.5 }), C[6])
  L.art:fill(K.poly({ 21.5, 16, 20.5, 22, 15, 21, 15.5, 15 }), C[4])
  L.art:fill(K.poly({ 4.5, 17, 7, 11, 11, 16.5, 9, 21 }), C[3])
  L.art:fill(K.poly({ 11, 16.5, 15.5, 15, 15, 21, 9, 21 }), C[4])
  L.art:fill(K.poly({ 9, 21, 15, 21, 20.5, 22, 16.5, 27, 9.5, 27.5 }), C[3])
  L.art:fill(K.poly({ 15, 17, 17, 16.5, 16.5, 19.5, 14.8, 19.8 }), C[5])
  L.art:line(13, 12.5, 15.5, 15, C[7]); L.art:line(7.5, 11.5, 12.2, 10, C[6])
  -- Crystal spikes torn off the back of the mass.
  L.art:fill(K.shard(21, 9.5, -0.85, 7, 1.6), C[6])
  L.art:fill(K.shard(24, 15.5, -0.4, 5, 1.3), C[5])
  L.art:fill(K.shard(14, 6.5, -1.3, 5, 1.3), C[5])
  L.outline_colour = C[1]
  L.fx:sparkle(8, 13, 1, C[7], C[5])
  L.fx:dot(17, 13, C[7]); L.fx:dot(18, 12, C[7])
end
