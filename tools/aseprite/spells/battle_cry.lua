-- Battle Cry: an armoured fist thrust up through the shockwave of a roar.
return function(K, L)
  local O, S, G, W = K.RAMPS.warcry, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, O, 16, 10)
  K.glow(L.bg, 16, 10, 16, O[4], 0.65)
  for i = 0, 15 do
    local a = i * math.pi / 8 + 0.2
    L.bg:line(16 + math.cos(a) * 10, 10 + math.sin(a) * 10, 16 + math.cos(a) * 22, 10 + math.sin(a) * 22, O[3], 0.6)
  end
  for i, r in ipairs({ 11, 14.5, 18 }) do
    for k = 0, 3 do
      local a0 = k * math.pi / 2 - math.pi * 0.95 + i * 0.3
      L.bg:fill(K.arc(16, 10, r - 0.5, r + 0.5, a0, a0 + 1.05), i == 1 and O[6] or O[5], 1.1 - i * 0.25)
    end
  end
  -- Forearm in a plain bracer, narrower than the fist.
  L.art:fill(K.poly({ 12.6, 17, 19.4, 17, 20.8, 33, 11.2, 33 }), function(x, y, ix, iy)
    return K.at({ S[5], S[4], S[3], S[2] }, (x - 11.5) / 9.5, ix, iy, true)
  end)
  L.art:line(12, 24, 20, 24, S[2]); L.art:line(12, 23.4, 20, 23.4, S[6])
  L.art:dot(13.2, 27, G[5]); L.art:dot(18.6, 27, G[4]); L.art:dot(13.2, 20.5, G[5]); L.art:dot(18.6, 20.5, G[4])
  L.art:fill(K.rect(12, 15.6, 20, 17.8), W[3])
  L.art:line(12.4, 16.2, 19.6, 16.2, W[4])
  -- Fist seen from the front: four curled fingers, knuckle row on top, the
  -- thumb folded across the middle of them.
  for k = 0, 3 do
    local x0 = 9 + k * 3.55
    L.art:fill(K.rect(x0, 6.4, x0 + 3.2, 11.6), K.linear(x0, 6, x0 + 3.4, 12, { S[6], S[5], S[4] }, true))
    L.art:fill(K.ellipse(x0 + 1.6, 6.6, 1.6, 1.05), S[6])
    L.art:dot(x0 + 0.9, 6.2, S[7])
    L.art:fill(K.rect(x0, 11.6, x0 + 3.2, 14), K.linear(x0, 11, x0 + 3.4, 14, { S[5], S[4], S[3] }))
    L.art:line(x0 + 0.1, 11.7, x0 + 3.1, 11.7, S[2])
  end
  for k = 1, 3 do
    local x = 9 + k * 3.55 - 0.3
    L.art:line(x, 6.5, x, 14, S[1])
  end
  L.art:fill(K.poly({ 8.6, 10.4, 10.5, 9.4, 18.6, 11.2, 18.6, 13.4, 10, 14.6, 8.4, 13.2 }), K.linear(8, 9, 19, 14, { S[6], S[5], S[4] }, true))
  L.art:line(10.5, 10, 18, 11.6, S[7])
  L.art:fill(K.poly({ 9, 14, 23, 14, 21.5, 16, 10.5, 16 }), S[3])
  L.outline_colour = O[1]
end
