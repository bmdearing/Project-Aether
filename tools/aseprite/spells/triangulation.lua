-- Triangulation: three points of fire, frost and storm held in balance on a
-- triangle of light around a calm centre.
return function(K, L)
  local F, C, Y = K.RAMPS.fire, K.RAMPS.cold, K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night, 16, 17)
  K.glow(L.bg, 16, 17, 12, "#b0a080", 0.35)
  local pts = { { 16, 4.5, Y }, { 27.5, 24.5, C }, { 4.5, 24.5, F } }
  -- Orbit ring and the binding triangle.
  L.bg:fill(K.ring(16, 18, 11.8, 12.6), "#3a3550", 0.8)
  for i = 1, 3 do
    local a, b = pts[i], pts[i % 3 + 1]
    L.bg:fill(K.seg(a[1], a[2], b[1], b[2], 1.4), a[3][4], 0.35)
    L.fx:line(a[1], a[2], (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, a[3][6], 0.7)
    L.fx:line(b[1], b[2], (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, b[3][6], 0.7)
  end
  -- Each point: a glowing orb with its element's mark.
  for _, p in ipairs(pts) do
    local r = p[3]
    K.glow(L.bg, p[1], p[2], 7, r[4], 0.8)
    L.art:fill(K.disc(p[1], p[2], 3.6), K.sphere(p[1], p[2], 3.6, { r[3], r[4], r[5], r[6] }, -0.5, -0.6))
    L.fx:dot(p[1] - 1, p[2] - 1, r[7])
  end
  L.art:fill(K.flame(4.5, 26.5, 1.4, 4, 0), F[6])
  L.fx:line(26, 24.5, 29, 24.5, C[7]); L.fx:line(27.5, 23, 27.5, 26, C[7])
  L.fx:path({ 15, 3, 17, 4.5, 15.5, 5, 17, 7 }, Y[7])
  -- The calm centre.
  L.art:fill(K.disc(16, 18, 2.2), "#d8d0b8")
  L.outline_colour = "#05040a"
end
