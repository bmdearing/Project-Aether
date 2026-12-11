-- Gold coin: a crown struck on the face.
return function(K, L)
  local crown = K.union(
    K.poly({ 9.5, 19, 9, 11.5, 12.8, 15, 16, 9.5, 19.2, 15, 23, 11.5, 22.5, 19 }),
    K.rect(9.5, 18.5, 22.5, 21))
  K.coin(L, K.RAMPS.coin_gold, crown)
  local R = K.RAMPS.coin_gold
  L.art:dot(16, 9.6, R[7]); L.art:dot(9.2, 11.6, R[7]); L.art:dot(22.8, 11.6, R[7])
  L.art:line(11, 19.7, 21, 19.7, R[3])
end
