-- Copper coin: square-holed, with a raised border round the hole and four studs.
return function(K, L)
  local cx, cy = 16, 15
  local studs = K.union(K.disc(cx - 5.3, cy - 5.3, 1.3), K.disc(cx + 5.3, cy - 5.3, 1.3), K.disc(cx - 5.3, cy + 5.3, 1.3), K.disc(cx + 5.3, cy + 5.3, 1.3))
  local border = K.diff(K.rect(cx - 4.6, cy - 4.6, cx + 4.6, cy + 4.6), K.rect(cx - 2.4, cy - 2.4, cx + 2.4, cy + 2.4))
  K.coin(L, K.RAMPS.copper, K.union(border, studs))
  L.art:cut(K.rect(cx - 2.4, cy - 2.4, cx + 2.4, cy + 2.4))
end
