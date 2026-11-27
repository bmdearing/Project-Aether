-- Seismic Cry: the ground heaves under a shout, slabs of earth flung up and
-- outward on a rolling shockwave.
return function(K, L)
  local R, O = K.RAMPS.rock, K.RAMPS.warcry
  K.backdrop(L.bg, O, 16, 16)
  -- Ground plane.
  L.bg:fill(function(x, y) return y > 17 end, function(x, y, ix, iy)
    return K.at({ R[1], R[2], R[3] }, 0.3 + K.noise(x * 0.6, y) * 0.4, ix, iy, true)
  end)
  K.glow(L.bg, 16, 20, 14, O[4], 0.55)
  -- Shockwave rings rolling out across the ground.
  for i, r in ipairs({ 6, 10.5, 15 }) do
    L.bg:fill(K.diff(K.ellipse(16, 21, r, r * 0.38), K.ellipse(16, 21, r - 1, r * 0.38 - 0.5)), O[5], 1 - i * 0.2)
  end
  -- Cracks out of the epicentre.
  for _, c in ipairs({ { 16, 21, 11, 24, 6, 30 }, { 16, 21, 21, 25, 24, 31 }, { 16, 21, 9, 20, 2, 21 }, { 16, 21, 24, 19.5, 31, 20 } }) do
    L.art:fill(K.stroke(c, 1.2), "#0a0605")
    L.fx:path(c, O[5], 0.8)
  end
  -- Slabs and rocks flung up and out.
  for i, s in ipairs({ { 9, 11, 3.2, -0.5 }, { 23, 9, 3.6, 0.4 }, { 16, 5, 2.4, 0.1 }, { 4, 6, 1.8, -0.8 }, { 28, 4, 1.6, 0.9 }, { 13, 15, 1.8, -0.2 } }) do
    local x, y, s2, a = s[1], s[2], s[3], s[4]
    local slab = K.poly({
      x - s2, y - s2 * 0.4 + a, x + s2 * 0.3, y - s2 * 0.9, x + s2, y - s2 * 0.2 - a,
      x + s2 * 0.6, y + s2 * 0.8, x - s2 * 0.7, y + s2 * 0.6,
    })
    L.art:fill(slab, K.linear(x - s2, y - s2, x + s2, y + s2, { R[6], R[5], R[4], R[3] }, true))
    L.bg:line(x, y + s2, x - (x - 16) * 0.3, y + s2 + 4, R[4], 0.5)
  end
  L.outline_colour = "#060403"
  L.fx:dot(16, 20.5, O[6])
end
