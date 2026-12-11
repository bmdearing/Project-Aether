-- Silver coin: a crescent moon cradling a star.
return function(K, L)
  local moon = K.diff(K.disc(14.5, 15.5, 7), K.disc(18, 13.4, 5.8))
  local sx, sy, o, i = 19.2, 13.4, 3, 0.9
  local star = K.poly({ sx, sy - o, sx + i, sy - i, sx + o, sy, sx + i, sy + i, sx, sy + o, sx - i, sy + i, sx - o, sy, sx - i, sy - i })
  K.coin(L, K.RAMPS.silver, K.union(moon, star))
end
