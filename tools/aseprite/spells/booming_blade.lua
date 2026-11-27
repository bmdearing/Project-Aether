-- Booming Blade: a thunder-charged sword striking down, lightning racing
-- away from it along the ground in a straight line.
return function(K, L)
  local Y, S, G, W = K.RAMPS.lightning, K.RAMPS.steel, K.RAMPS.gold, K.RAMPS.leather
  K.backdrop(L.bg, K.RAMPS.night, 16, 14)
  -- Ground plane and the straight bolt running into the distance.
  L.bg:fill(function(x, y) return y > 20 end, "#0e0c16")
  K.glow(L.bg, 13, 22, 14, Y[4], 0.55)
  local run = K.zigzag(11, 23, 31, 19, 8, 0.9, 3)
  K.bolt(L.bg, L.art, L.fx, run, Y, 1.4)
  L.art:fill(K.ellipse(11, 23, 4, 1.4), Y[5])
  -- The sword, point down into the strike.
  K.sword(L.art, 3, 0.5, 11, 22.5, 4.6, S, G, W)
  for _, b in ipairs({ { 7, 8, 5, 11, 7.5, 13, 6, 16 }, { 10.5, 12, 13, 14, 11.5, 16.5, 13.5, 19 } }) do
    L.fx:path(b, Y[6])
  end
  L.outline_colour = "#05040a"
  L.fx:sparkle(11, 22.5, 2, Y[7], Y[5])
end
