-- Stormcall: one thick bolt dropped from the clouds that splits into forks
-- across the ground where it lands.
return function(K, L)
  local Y, St = K.RAMPS.lightning, K.RAMPS.storm
  K.backdrop(L.bg, K.RAMPS.night, 16, 24)
  L.bg:fill(function(x, y) return y > 24 end, "#0e0c16")
  K.glow(L.bg, 16, 25, 14, Y[4], 0.7)
  K.bolt(L.bg, L.art, L.fx, K.zigzag(15, 6, 16, 25, 5, 1.6, 2), Y, 2.4)
  for i, e in ipairs({ { 2, 27 }, { 7, 31 }, { 25, 31 }, { 31, 26 }, { 11, 29.5 }, { 22, 28.5 } }) do
    K.bolt(L.bg, L.art, L.fx, K.zigzag(16, 25, e[1], e[2], 4, 0.9, i * 4), Y, 1)
  end
  L.art:fill(K.ellipse(16, 25, 4.5, 1.6), Y[6])
  K.cloud(L.art, { { 3, 2, 6 }, { 11, 1, 6.5 }, { 20, 1.5, 6.5 }, { 29, 2.5, 6 }, { 15, 5, 4.5 } }, { St[2], St[3], St[4], St[5] })
  L.outline_colour = "#05040a"
  L.fx:sparkle(16, 25, 2, Y[7], Y[6])
end
