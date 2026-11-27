-- Comet: an ice ball streaking down-left, frost chips breaking off.
return function(K, L)
  local C = K.RAMPS.cold
  K.backdrop(L.bg, C)
  local hx, hy = 12, 20
  K.glow(L.bg, hx, hy, 11, C[4], 0.45)
  -- Tail: a tapered wedge from the head to the upper right.
  L.bg:fill(K.poly({ hx - 4.5, hy - 4.5, 28, 4, hx + 4.5, hy + 4.5 }), K.linear(28, 4, hx, hy, { C[2], C[3], C[4], C[5] }, true), 0.85)
  L.art:fill(K.poly({ hx - 2.2, hy - 2.2, 25, 7, hx + 2.2, hy + 2.2 }), K.linear(25, 7, hx, hy, { C[4], C[5], C[6] }, true))
  L.art:fill(K.disc(hx, hy, 6.6), K.sphere(hx, hy, 6.6, { C[2], C[3], C[4], C[5], C[6], C[7] }, -0.35, -0.75, true))
  L.art:fill(K.shard(hx - 8.5, hy + 4, math.pi * 0.85, 4, 1.4), C[5])
  L.art:fill(K.shard(hx - 3, hy + 9, math.pi * 0.6, 4, 1.3), C[5])
  L.art:fill(K.shard(hx + 5, hy + 7.5, math.pi * 0.3, 3.5, 1.2), C[4])
  L.outline_colour = C[1]
  L.fx:dot(hx - 2, hy - 3, C[7]); L.fx:dot(hx - 3, hy - 2, C[7]); L.fx:dot(hx - 2, hy - 2, C[7])
  L.fx:sparkle(24, 14, 1, C[7], C[5])
  L.fx:sparkle(19, 5, 1, C[6], C[4])
end
