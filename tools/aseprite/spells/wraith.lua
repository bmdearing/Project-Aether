-- Wraith: a spectral hunter poured out of Ward, lunging claws first, its
-- tattered body trailing away behind it.
return function(K, L)
  local A = K.RAMPS.aetheric
  K.backdrop(L.bg, A, 14, 12)
  K.glow(L.bg, 15, 13, 15, A[4], 0.55)
  -- Body: hood, shoulders, and a tail that thins and tatters toward the lower right.
  local tail = K.stroke({ 16, 14, 19, 21, 24, 26, 31, 29 }, function(t) return 11 - t * 9 end)
  local hood = K.union(K.ellipse(15, 9, 5, 5.5), K.poly({ 10.5, 8, 15, 1.5, 19.5, 8 }))
  local tatters = function(x, y)
    return not (y > 20 and K.noise(x * 0.9, y * 0.3) > 0.62)
  end
  local body = K.inter(K.union(hood, tail), tatters)
  L.art:fill(body, function(x, y, ix, iy) return K.at({ A[6], A[5], A[4], A[3] }, (y - 2) / 28 + (x - 15) / 60, ix, iy, true) end)
  -- Reaching arm and claws, out toward the left.
  L.art:fill(K.stroke({ 13, 14, 8, 17, 4, 16 }, function(t) return 3 - t * 1.4 end), A[5])
  for _, c in ipairs({ { 4, 16, 1, 13 }, { 4, 16, 0.5, 16.5 }, { 4, 16, 1.5, 19.5 } }) do
    L.art:fill(K.seg(c[1], c[2], c[3], c[4], 1), A[6])
  end
  -- Hollow face with burning eyes.
  L.art:fill(K.ellipse(14.6, 10, 3, 3.3), "#03110f")
  L.fx:dot(13.3, 9.6, "#ffffff"); L.fx:dot(15.8, 9.6, "#ffffff")
  L.fx:dot(13.3, 10.6, A[6]); L.fx:dot(15.8, 10.6, A[6])
  L.outline_colour = A[1]
  for i = 0, 6 do
    L.fx:dot(18 + K.noise(i * 1.9, 3) * 13, 18 + K.noise(i * 2.6, 1) * 13, A[5])
  end
end
