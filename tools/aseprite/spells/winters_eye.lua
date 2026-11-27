-- Winter's Eye: a slow orb of frozen energy with a glaring iris, flinging a
-- spiral of icicles around itself.
return function(K, L)
  local C = K.RAMPS.cold
  K.backdrop(L.bg, C, 16, 16)
  K.glow(L.bg, 16, 16, 14, C[4], 0.55)
  for i = 0, 10 do
    local t = i / 10
    local a = t * math.pi * 2.4 + 0.5
    local r = 8.5 + t * 6
    local x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r
    L.art:fill(K.shard(x, y, a + math.pi * 0.5, 3 + t * 2.6, 0.7 + t * 0.4), t > 0.5 and C[6] or C[5])
  end
  L.art:fill(K.disc(16, 16, 7.5), K.sphere(16, 16, 7.5, { C[2], C[3], C[4], C[5], C[6] }, -0.5, -0.6, true))
  -- The eye: an almond iris with a slit pupil.
  local eye = K.inter(K.disc(16, 12.5, 6.2), K.disc(16, 19.5, 6.2))
  L.art:fill(eye, C[7])
  L.art:fill(K.disc(16, 16, 2.6), C[3])
  L.art:fill(K.ellipse(16, 16, 0.7, 2.4), C[1])
  L.outline_colour = C[1]
  L.fx:dot(14.5, 14.5, C[7])
end
