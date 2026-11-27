-- Inferno: a roaring flame on a glowing bed of embers.
return function(K, L)
  local F = K.RAMPS.fire
  K.backdrop(L.bg, F)
  K.glow(L.bg, 16, 21, 13, F[4], 0.55)
  L.art:fill(K.ellipse(16, 25.5, 11, 3.2), F[3])
  L.art:fill(K.ellipse(16, 25, 7, 1.8), F[5])
  local function tongue(cx, base, w, h, lean)
    L.art:fill(K.flame(cx, base, w, h, lean), function(x, y)
      return ((base - y) / h > 0.62) and F[3] or F[4]
    end)
    L.art:fill(K.flame(cx + lean * 0.3, base, w * 0.62, h * 0.7, lean), F[5])
    L.art:fill(K.flame(cx + lean * 0.2, base, w * 0.32, h * 0.4, lean), F[7])
  end
  tongue(9, 26, 3.6, 11, -1.2)
  tongue(23.5, 26, 3.8, 12, 1.2)
  tongue(16, 26, 7.2, 22, 0.8)
  L.outline_colour = F[1]
  for _, p in ipairs({ { 6, 13 }, { 26, 10 }, { 11, 7 }, { 21, 5 } }) do L.fx:dot(p[1], p[2], F[6]) end
  L.fx:dot(5, 19, F[5]); L.fx:dot(27, 17, F[5])
end
