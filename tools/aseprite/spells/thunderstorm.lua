-- Thunderstorm: a storm cloud gathered over the Freeblood's head, flickering
-- inside and spitting bolts round them, refusing to break.
return function(K, L)
  local Y, St = K.RAMPS.lightning, K.RAMPS.storm
  K.backdrop(L.bg, K.RAMPS.night, 16, 10)
  K.glow(L.bg, 16, 9, 13, Y[3], 0.6)
  -- Rain.
  for i = 0, 15 do
    local x = 2 + K.noise(i * 1.7, 0.4) * 28
    local y = 14 + K.noise(i * 2.3, 7) * 14
    L.bg:line(x, y, x - 0.6, y + 2.5, St[6], 0.6)
  end
  -- The Freeblood below, rim-lit by the flashes.
  local body = K.hooded(16, 18, 15)
  L.art:fill(body, "#1b1726")
  L.art:rim(body, Y[5], 0, -1); L.art:rim(body, Y[3], -1, 0); L.art:rim(body, Y[3], 1, 0)
  -- Bolts lancing down either side.
  K.bolt(L.bg, L.art, L.fx, K.zigzag(7, 10, 5, 29, 5, 1.2, 1), Y, 1.3)
  K.bolt(L.bg, L.art, L.fx, K.zigzag(25, 10, 27.5, 27, 5, 1.2, 9), Y, 1.1)
  -- The cloud, lit from inside.
  K.cloud(L.art, { { 5, 8, 5.5 }, { 12, 5, 6.5 }, { 20, 5, 6.5 }, { 27, 8, 5.5 }, { 16, 10, 5 } }, { St[2], St[3], St[4], St[5] })
  L.fx:path(K.zigzag(11, 9, 20, 10, 4, 0.8, 4), Y[6])
  L.outline_colour = "#05040a"
end
