-- Death Shroud: the Freeblood wrapped in a grave-pale shroud, face lost in
-- shadow, pallid mist pooling round their feet.
return function(K, L)
  local P = K.RAMPS.pale
  K.backdrop(L.bg, P, 16, 14)
  K.glow(L.bg, 16, 16, 14, P[4], 0.45)
  -- Mist ring on the ground.
  L.bg:fill(K.ellipse(16, 27.5, 14, 4), function(x, y, ix, iy)
    if K.bayer(ix, iy, 0.5 + K.noise(x * 0.4, y) * 0.4) then return P[5] end
  end, 0.7)
  -- Shrouded figure, cloth hanging in long folds, frayed at the hem.
  local body = K.inter(K.hooded(16, 3, 28), function(x, y)
    return not (y > 27 and K.noise(x * 1.2, 2) > 0.5)
  end)
  L.art:fill(body, function(x, y, ix, iy)
    local fold = math.sin((x - 16) * 1.3) * 0.18
    return K.at({ P[3], P[4], P[5], P[6] }, 0.85 - (y - 3) / 40 + fold - (x - 16) / 40, ix, iy, true)
  end)
  for _, f in ipairs({ { 12.5, 14, 11, 30 }, { 19.5, 14, 21, 30 }, { 16, 16, 16, 30 } }) do
    L.art:line(f[1], f[2], f[3], f[4], P[3])
  end
  -- Empty dark face, two faint points of light.
  L.art:fill(K.ellipse(16, 9, 3.4, 3.8), "#050505")
  L.fx:dot(14.8, 9, P[5]); L.fx:dot(17.2, 9, P[5])
  L.outline_colour = "#060606"
  for i = 0, 7 do
    L.fx:dot(3 + K.noise(i * 2.3, 1) * 26, 18 + K.noise(i * 1.7, 4) * 8, P[6])
  end
end
