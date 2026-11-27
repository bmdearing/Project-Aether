-- Cinder Lance: a narrow white-hot spear of cinders punching across the
-- frame, shedding embers and a scorched smoke wake.
return function(K, L)
  local F = K.RAMPS.fire
  K.backdrop(L.bg, F, 24, 8)
  -- Smoke wake.
  L.bg:fill(K.stroke({ -2, 34, 10, 22, 20, 12 }, function(t) return 7 - t * 4 end), function(x, y, ix, iy)
    if K.bayer(ix, iy, 0.55) then return "#1a1210" end
  end)
  K.glow(L.bg, 24, 8, 12, F[5], 0.6)
  -- The lance: flame sheath, cinder body, white core, a blazing head.
  L.art:fill(K.stroke({ 1, 31, 27, 5 }, function(t) return 1 + t * 3.4 end), F[4])
  L.art:fill(K.stroke({ 4, 28, 27, 5 }, function(t) return 0.6 + t * 2 end), F[6])
  L.fx:line(8, 24, 27, 5, F[7])
  L.art:fill(K.poly({ 23.5, 5, 31, 1, 27, 8.5 }), F[6])
  L.art:fill(K.poly({ 25.5, 5, 30, 2, 27, 6.5 }), F[7])
  L.outline_colour = F[1]
  for i = 0, 11 do
    local t = K.noise(i * 1.9, 3.3)
    local x, y = 3 + t * 22, 29 - t * 22
    local off = (K.noise(i * 3.1, 0.7) - 0.5) * 9
    L.fx:dot(x + off, y + off, i % 3 == 0 and F[7] or F[5])
  end
end
