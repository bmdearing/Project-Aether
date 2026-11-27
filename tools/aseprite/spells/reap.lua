-- Reap: a spectral scythe mid-sweep, its arc tearing Aether wisps loose.
return function(K, L)
  local A = K.RAMPS.aetheric
  K.backdrop(L.bg, A, 18, 14)
  K.glow(L.bg, 22, 14, 13, A[4], 0.55)
  -- The sweep: a fading crescent of motion behind the blade.
  local sweep = K.diff(K.disc(16, 22, 15), K.disc(16, 24.5, 13.5))
  L.bg:fill(K.inter(sweep, function(x, y) return y < 21 end), function(x, y, ix, iy)
    local t = K.clamp((x - 1) / 26, 0, 1)
    if K.bayer(ix, iy, t) then return t > 0.6 and A[5] or A[4] end
  end, 0.85)
  -- Haft rising from the lower left, bound in pale cord.
  L.art:fill(K.seg(5, 31, 19.5, 9, 2.2), function(x) return x < 12 and "#2a2a30" or "#3d3d46" end)
  for _, t in ipairs({ 0.55, 0.62 }) do
    L.art:dot(5 + (19.5 - 5) * t, 31 + (9 - 31) * t, A[6])
  end
  -- Ghostly crescent blade hooking right and down.
  local outer = K.disc(19, 20, 11)
  local blade = K.inter(K.diff(outer, K.disc(17, 22.6, 10.5)), function(x, y) return x > 18.5 and y < 23 end)
  L.art:fill(blade, K.linear(19, 9, 29, 22, { A[7], A[6], A[5], A[4] }, true))
  L.art:fill(K.inter(blade, K.diff(outer, K.disc(19, 20, 10.1))), "#ffffff")
  L.art:fill(K.rect(17.8, 8, 20.6, 10.8), K.RAMPS.steel[4])
  L.outline_colour = A[1]
  -- Wisps being pulled along the arc.
  for _, w in ipairs({ { 5, 15, 0.6 }, { 9, 10.5, 0.8 }, { 14, 8, 1 } }) do
    local x, y, s = w[1], w[2], w[3]
    L.fx:fill(K.disc(x, y, 1.3 * s), A[6])
    L.fx:line(x - 1, y + 1, x - 3.5 * s, y + 3 * s, A[5], 0.8)
    L.fx:dot(x - 0.3, y - 0.3, "#ffffff")
  end
end
