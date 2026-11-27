-- Static Discharge: a burst of electricity from the centre arcing from one
-- dark figure to the next.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 16, 16)
  K.glow(L.bg, 16, 16, 15, Y[4], 0.5)
  local foes = { { 6, 3, 13 }, { 26.5, 5, 12 }, { 23.5, 19, 14 }, { 7, 19, 13 } }
  local prev = { 16, 16 }
  for i, f in ipairs(foes) do
    local hit = { f[1], f[2] + f[3] * 0.45 }
    K.bolt(L.bg, L.art, L.fx, K.zigzag(16, 16, hit[1], hit[2], 4, 1.2, i * 3), Y, 1.2)
    if i > 1 then L.fx:path(K.zigzag(prev[1], prev[2], hit[1], hit[2], 5, 1.4, i * 5), Y[5]) end
    prev = hit
  end
  for _, f in ipairs(foes) do
    local body = K.hooded(f[1], f[2], f[3])
    L.art:fill(body, "#1b1726")
    L.art:rim(body, Y[5], 0, -1); L.art:rim(body, Y[3], -1, 0); L.art:rim(body, Y[3], 1, 0)
    L.fx:dot(f[1], f[2] + f[3] * 0.45, Y[7])
  end
  L.art:fill(K.disc(16, 16, 3.4), Y[5])
  L.fx:fill(K.disc(16, 16, 1.8), Y[7])
  L.outline_colour = "#05040a"
end
