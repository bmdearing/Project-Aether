-- Puncture: a precise stiletto thrust buried in flesh, the wound around it
-- bleeding and refusing to close.
return function(K, L)
  local S, B, G, W = K.RAMPS.steel, K.RAMPS.blood, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, B, 11, 11)
  -- Flesh: a dark curved surface across the upper left, the blade sunk into it.
  local flesh = K.disc(-4, -4, 22)
  L.bg:fill(flesh, K.radial(2, 2, 20, { "#2a0d10", "#45161a", "#5e2226" }, true))
  L.bg:fill(K.diff(K.disc(-4, -4, 22), K.disc(-4, -4, 21)), B[4])
  K.glow(L.bg, 11, 11, 10, B[4], 0.6)
  -- Thrust lines behind the blade.
  for _, o in ipairs({ -3, 0, 3 }) do
    L.bg:line(21 + o, 25 - o, 29 + o, 33 - o, B[4], 0.7)
  end
  -- The wound: a puckered red mouth where the blade enters.
  L.art:fill(K.ellipse(11.5, 11.5, 3.4, 2.4), B[4])
  L.art:fill(K.ellipse(11.5, 11.5, 2.2, 1.3), "#120204")
  -- Stiletto: only the exposed length shows, hilt in the lower right.
  L.art:fill(K.poly({ 12, 11, 24, 21.5, 23, 23, 11, 12.5 }), function(x, y)
    return (y - 11) - (x - 12) * 0.875 < 0.6 and S[6] or S[4]
  end)
  L.art:fill(K.seg(21, 25.5, 26.5, 19.5, 1.4), G[4])
  L.art:fill(K.seg(24.5, 23, 29.5, 28.5, 1.9), W[3])
  L.art:fill(K.disc(30, 29, 1.3), G[4])
  -- Blood running from the wound, down over the edge of the flesh.
  for _, d in ipairs({ { 9.5, 18, 1.1 }, { 13.5, 16, 0.9 }, { 7.5, 14.5, 0.8 } }) do
    L.art:line(d[1], 12.5, d[1], d[2] - d[3] * 2, B[4])
    L.art:fill(K.drop(d[1], d[2], d[3]), B[4])
    L.fx:dot(d[1] - 0.3, d[2] - 0.4, B[6])
  end
  L.fx:fill(K.drop(10, 24, 1), B[4])
  L.outline_colour = "#060203"
end
