-- Charged Reflexes: a revolver alive with lightning, the trigger caught in
-- a blur of rapid pulls.
return function(K, L)
  local Y, S, Wd = K.RAMPS.lightning, K.RAMPS.steel, K.RAMPS.wood
  K.backdrop(L.bg, K.RAMPS.night, 16, 15)
  K.glow(L.bg, 16, 15, 15, Y[4], 0.5)
  -- Barrel and frame, side on, muzzle to the right.
  L.art:fill(K.rect(9, 9.5, 29.5, 12.6), K.linear(0, 9.5, 0, 12.6, { S[6], S[5], S[4] }))
  L.art:fill(K.rect(28, 8.6, 29.5, 9.6), S[5])
  L.art:fill(K.poly({ 6, 8.5, 14, 8.5, 15, 12.6, 15, 17, 7, 17 }), K.linear(6, 8, 14, 17, { S[5], S[4], S[3] }, true))
  -- Cylinder with chamber holes.
  L.art:fill(K.rect(13.5, 10, 20, 16), K.linear(0, 10, 0, 16, { S[5], S[4], S[3], S[2] }, true))
  for _, y in ipairs({ 11.2, 13.2, 15.2 }) do L.art:line(14.5, y, 19, y, S[2]) end
  -- Hammer and grip.
  L.art:fill(K.poly({ 5, 7.5, 7.5, 6, 8.5, 9, 6.5, 9.5 }), S[4])
  L.art:fill(K.poly({ 6, 16, 12, 16, 10, 28, 3.5, 27, 4.5, 21 }), K.linear(3, 17, 11, 28, { Wd[5], Wd[4], Wd[3], Wd[2] }, true))
  L.art:dot(7.5, 20, S[5]); L.art:dot(6.5, 24, S[5])
  -- Trigger guard and the blurred trigger.
  L.art:fill(K.diff(K.disc(12.5, 18.5, 3.2), K.disc(12.5, 18.5, 2.2)), S[3])
  for i, x in ipairs({ 13.6, 12.8, 12 }) do
    L.bg:fill(K.seg(x, 17, x - 0.6, 20, 1), Y[5], 0.25 + i * 0.2)
  end
  L.art:fill(K.seg(11.6, 17, 11.2, 20, 1), Y[6])
  L.outline_colour = "#05040a"
  -- Lightning crawling over the frame and out of the muzzle.
  L.fx:path(K.zigzag(8, 9.5, 27, 10.5, 9, 0.8, 3), Y[6])
  L.fx:path(K.zigzag(5, 26, 13, 17, 5, 0.9, 5), Y[6])
  K.bolt(L.bg, L.bg, L.fx, K.zigzag(30, 11, 31, 20, 3, 1, 8), Y, 1)
  L.fx:sparkle(30, 11, 2, Y[7], Y[5])
end
