-- Thunder Javelin: a javelin made of lightning, hurled and piercing,
-- trailing speed lines.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 24, 8)
  K.glow(L.bg, 22, 10, 14, Y[4], 0.55)
  for i, o in ipairs({ -4, -1.5, 1.5, 4 }) do
    L.bg:line(2 + o, 26 + o, 12 + o, 16 + o, Y[3], 0.7)
  end
  -- Shaft: a jagged bolt; head: a solid spearpoint of light.
  K.bolt(L.bg, L.art, L.fx, K.zigzag(3, 29, 24, 8, 9, 1.1, 6), Y, 1.6)
  L.art:fill(K.poly({ 21, 7, 31, 1, 25, 11 }), Y[6])
  L.art:fill(K.poly({ 23, 7, 30, 2, 25, 9 }), Y[7])
  L.art:fill(K.poly({ 19.5, 10, 22, 5.5, 23, 7, 21, 11.5 }), Y[5])
  L.outline_colour = "#05040a"
  L.fx:sparkle(29, 3, 2, Y[7], Y[5])
  for i = 0, 5 do
    L.fx:dot(6 + K.noise(i * 2.3, 1) * 14, 14 + K.noise(i * 1.7, 3) * 14, Y[5])
  end
end
