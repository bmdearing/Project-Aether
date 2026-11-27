-- Rake: three raking slashes torn across the frame, every wound they cross
-- ripped wide and bleeding.
return function(K, L)
  local S, B = K.RAMPS.steel, K.RAMPS.blood
  K.backdrop(L.bg, B, 16, 16)
  K.glow(L.bg, 16, 16, 15, B[3], 0.55)
  -- Old wounds underneath: short dark cuts the slashes cross.
  for _, w in ipairs({ { 6, 8, 10, 13 }, { 21, 6, 24, 11 }, { 9, 21, 13, 25 }, { 22, 20, 26, 26 } }) do
    L.bg:fill(K.seg(w[1], w[2], w[3], w[4], 1.4), B[2])
  end
  -- Three curved slashes, each a tapering streak of steel-white over a red gash.
  for i = 0, 2 do
    local o = (i - 1) * 7
    local pts = { 3 + o * 0.4, 28 + o * 0.5, 12 + o, 18 + o * 0.6, 20 + o, 10 + o * 0.6, 29 + o * 0.4, 4 + o * 0.5 }
    L.art:fill(K.stroke(pts, function(t) return math.sin(t * math.pi) * 4 + 0.4 end), B[4])
    L.art:fill(K.stroke(pts, function(t) return math.sin(t * math.pi) * 2 end), B[2])
    L.fx:fill(K.stroke(pts, function(t) return math.sin(t * math.pi) * 0.9 end), S[6])
  end
  -- Blood flung off the strokes.
  for i = 0, 9 do
    local x, y = 4 + K.noise(i * 2.1, 3) * 24, 4 + K.noise(i * 1.3, 8) * 24
    L.fx:dot(x, y, i % 2 == 0 and B[5] or B[4])
  end
  L.art:fill(K.drop(23.5, 27.5, 1), B[4])
  L.art:fill(K.drop(8.5, 15, 0.8), B[4])
  L.outline_colour = "#060203"
end
