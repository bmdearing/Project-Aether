-- Manasaber: Mana poured into the edge of a blade and loosed as one huge
-- crescent wave sweeping across the frame.
return function(K, L)
  local B, S, G, W = K.RAMPS.blink, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, B, 20, 14)
  K.glow(L.bg, 19, 14, 15, B[4], 0.6)
  -- Motion arc behind the wave.
  L.bg:fill(K.diff(K.disc(10, 18, 17), K.disc(8, 19, 15)), function(x, y, ix, iy)
    if K.bayer(ix, iy, K.clamp((x - 6) / 20, 0, 1)) then return B[4] end
  end, 0.8)
  -- The crescent wave.
  local wave = K.diff(K.disc(11, 17, 15), K.disc(7.5, 18, 13.5))
  L.art:fill(wave, function(x, y, ix, iy)
    local d = math.sqrt((x - 11) ^ 2 + (y - 17) ^ 2)
    return K.at({ B[4], B[5], B[6], B[7] }, (d - 11) / 4, ix, iy, true)
  end)
  -- The blade that loosed it, held low in the corner.
  K.sword(L.art, 1, 31, 10, 20, 3.4, S, G, W)
  L.art:fill(K.stroke({ 4, 27, 10, 20 }, 1.2), B[6])
  L.outline_colour = B[1]
  L.fx:sparkle(25.5, 5, 2, B[7], B[5])
  L.fx:sparkle(24, 27, 1, B[7], B[5])
end
