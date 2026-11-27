-- Blink: the Freeblood dissolving into motes on the left and snapping back
-- together a step away on the right.
return function(K, L)
  local B = K.RAMPS.blink
  K.backdrop(L.bg, B, 23, 16)
  K.glow(L.bg, 23, 17, 12, B[5], 0.55)
  -- Departure: a ghost of the figure, eaten away by dither from the left.
  L.bg:fill(K.hooded(9.5, 7, 25), function(x, y, ix, iy)
    local t = K.clamp((x - 2.5) / 9, 0, 1)
    if K.bayer(ix, iy, 0.15 + t * 0.85) then return t > 0.7 and B[4] or B[3] end
  end)
  L.bg:rim(K.hooded(9.5, 7, 25), B[5], 1, 0, 0.8)
  for i = 0, 11 do
    local x = 3 + K.noise(i * 2.7, 0.5) * 9
    local y = 8 + K.noise(i * 1.3, 4.1) * 20
    L.fx:dot(x, y, i % 2 == 0 and B[5] or B[4])
  end
  -- The path between: a thin streak with motes pulled along it.
  L.bg:fill(K.seg(11, 15.5, 20, 15.5, 1.4), B[5], 0.6)
  L.fx:line(11, 15.5, 19, 15.5, B[6])
  for _, x in ipairs({ 12.5, 15, 17.5 }) do L.fx:dot(x, 14, B[5]); L.fx:dot(x + 1, 17, B[4]) end
  -- Arrival: solid figure, rim-lit by the flash it lands in.
  local body = K.hooded(23, 7, 25)
  L.art:fill(body, "#0a0f1a")
  L.art:rim(body, B[6], -1, 0)
  L.art:rim(body, B[5], 0, -1)
  L.art:fill(K.ellipse(23, 11.2, 1.8, 1.2), B[2])
  L.fx:dot(22.2, 11.2, B[6]); L.fx:dot(23.8, 11.2, B[6])
  L.outline_colour = "#04060c"
  L.fx:sparkle(28.5, 8, 2, B[7], B[5])
end
