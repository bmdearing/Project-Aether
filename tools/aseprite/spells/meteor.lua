-- Meteor (Comet with Molten Core): a mass of molten slag plunging from the
-- sky in a trail of fire and smoke.
return function(K, L)
  local F, R = K.RAMPS.fire, K.RAMPS.rock
  K.backdrop(L.bg, F, 24, 6)
  local hx, hy = 13, 19
  L.bg:fill(K.poly({ hx - 6, hy - 5, 38, -4, 38, 10, hx + 5, hy + 6 }), function(x, y, ix, iy)
    if K.bayer(ix, iy, 0.7) then return "#1c1210" end
  end)
  L.bg:fill(K.poly({ hx - 4, hy - 4, 36, -1, 36, 6, hx + 4, hy + 4 }), K.linear(36, 0, hx, hy, { F[2], F[3], F[4], F[5] }, true), 0.9)
  K.glow(L.bg, hx, hy, 13, F[5], 0.6)
  -- Slag mass: dark crust with glowing seams, white-hot leading edge.
  local mass = K.poly({ 4.5, 17, 7, 11, 12.5, 9.5, 18.5, 11, 21.5, 16, 20.5, 22, 16.5, 27, 9.5, 27.5, 5, 23.5 })
  L.art:fill(mass, K.sphere(13, 18.5, 9, { R[2], R[3], R[4], R[5] }, 0.5, -0.7, true))
  for _, s in ipairs({ { 7, 14, 11, 17, 9, 22, 12, 26 }, { 12, 11, 14, 15, 18, 17, 20, 21 }, { 11, 17, 15, 20, 16, 25 } }) do
    L.art:fill(K.stroke(s, 1.2), F[5])
    L.art:path(s, F[6])
  end
  L.art:fill(K.diff(mass, K.disc(14.6, 17.4, 10.6)), F[6])
  L.outline_colour = F[1]
  for i = 0, 7 do
    L.fx:dot(16 + K.noise(i * 1.7, 2) * 15, 3 + K.noise(i * 2.9, 5) * 12, i % 2 == 0 and F[6] or F[5])
  end
end
