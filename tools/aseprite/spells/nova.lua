-- Nova: the Freeblood, arms flung out, at the eye of a ring of lightning.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 16, 16)
  K.glow(L.bg, 16, 17, 15, Y[4], 0.55)
  local ring = K.jagged_ellipse(16, 23, 14, 5, 22, 1.3, 4)
  -- Back half of the ring (upper arc) sits behind the figure.
  local back, front = {}, {}
  for i = 1, #ring - 1, 2 do
    local list = ring[i + 1] < 23 and back or front
    list[#list + 1] = ring[i]; list[#list + 1] = ring[i + 1]
  end
  L.bg:fill(K.stroke(back, 1.6), Y[4], 0.8)
  L.bg:path(back, Y[6])
  -- Figure with arms out, hands crackling.
  local body = K.union(K.hooded(16, 6, 18), K.seg(11, 13.5, 6.5, 17.5, 2.2), K.seg(21, 13.5, 25.5, 17.5, 2.2))
  L.art:fill(body, "#0b0912")
  L.art:rim(body, Y[4], 0, -1)
  L.art:rim(body, Y[3], -1, 0)
  L.art:rim(body, Y[3], 1, 0)
  L.art:fill(K.ellipse(16, 10, 1.6, 1.1), Y[2])
  L.fx:dot(15.3, 10, Y[6]); L.fx:dot(16.8, 10, Y[6])
  L.outline_colour = "#05040a"
  L.fx:fill(K.stroke(front, 1.6), Y[5])
  L.fx:path(front, Y[7])
  -- Bolts leaping off the ring and from the hands.
  for _, b in ipairs({ { 2.5, 22, 1, 15, -1, 10 }, { 29.5, 22, 31, 14, 32, 9 }, { 6, 27, 2, 31, 1, 33 }, { 26, 27.5, 29, 31, 31, 33 } }) do
    L.fx:path(b, Y[6])
  end
  L.fx:path({ 6.5, 17.5, 4, 15, 3, 12 }, Y[6]); L.fx:path({ 25.5, 17.5, 28, 15, 29, 12 }, Y[6])
  L.fx:sparkle(6.5, 17.5, 1, Y[7], Y[5]); L.fx:sparkle(25.5, 17.5, 1, Y[7], Y[5])
end
