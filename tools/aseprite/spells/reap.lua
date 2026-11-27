-- Reap: an aetheric scythe, blade hooking left off the top of the haft.
return function(K, L)
  local A, Wd = K.RAMPS.aetheric, K.RAMPS.wood
  K.backdrop(L.bg, A)
  K.glow(L.bg, 13, 11, 11, A[4], 0.5)
  L.art:fill(K.seg(22, 28, 17.5, 4.5, 2.4), function(x) return x < 19.5 and Wd[4] or Wd[3] end)
  -- Crescent blade: one disc minus a second shifted down, kept left of the haft.
  local outer = K.disc(14, 15, 11)
  local keep = function(x, y) return x < 18.5 and y < 13 end
  local blade = K.inter(K.diff(outer, K.disc(13, 18.8, 10.6)), keep)
  L.art:fill(blade, K.linear(18, 5, 5, 12, { A[6], A[5], A[4] }, true))
  L.art:fill(K.inter(blade, K.diff(outer, K.disc(14, 15, 10))), A[7])
  L.art:fill(K.rect(16.5, 4, 19.5, 6.9), K.RAMPS.steel[4])
  L.outline_colour = A[1]
  L.fx:dot(8, 17, A[5]); L.fx:dot(11, 20, A[6]); L.fx:dot(6, 21, A[4]); L.fx:dot(13, 24, A[4])
end
