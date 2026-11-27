-- Spark: three crackling sparks scuttling along the ground toward you,
-- leaving scorched jagged trails.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 16, 12)
  L.bg:fill(function(x, y) return y > 11 end, "#0e0c16")
  for _, s in ipairs({ { 4, 12, 7, 24, 1.8, 2 }, { 16, 12, 17, 28, 2.4, 5 }, { 28, 12, 26, 22, 1.5, 8 } }) do
    local trail = K.zigzag(s[1], s[2], s[3], s[4], 6, 1.1, s[6])
    L.bg:fill(K.stroke(trail, 1.2), "#2a2235")
    L.bg:path(trail, Y[3])
    local x, y, r = s[3], s[4], s[5]
    K.glow(L.bg, x, y, r * 3.2, Y[4], 0.7)
    L.art:fill(K.disc(x, y, r), Y[5])
    L.fx:fill(K.disc(x - r * 0.2, y - r * 0.2, r * 0.5), Y[7])
    for k = 0, 3 do
      local a = k * math.pi / 2 + s[6]
      L.fx:path(K.zigzag(x, y, x + math.cos(a) * r * 2.4, y + math.sin(a) * r * 2.4, 2, 0.6, k), Y[6])
    end
  end
  L.outline_colour = "#05040a"
end
