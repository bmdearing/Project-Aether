-- Inferno: a column of fire erupting from a burning sigil on the ground,
-- running off the top of the frame.
return function(K, L)
  local F = K.RAMPS.fire
  K.backdrop(L.bg, F, 16, 22)
  K.glow(L.bg, 16, 24, 16, F[4], 0.7)
  -- Scorched ground disc with a glowing sigil ring and cracks.
  L.bg:fill(K.ellipse(16, 26.5, 15, 4.6), "#140a08")
  L.bg:fill(K.diff(K.ellipse(16, 26.5, 12.5, 3.7), K.ellipse(16, 26.5, 11.2, 3.1)), F[4])
  for _, c in ipairs({ { 4, 27, 9, 26.5 }, { 23, 26, 28, 28 }, { 10, 29.5, 13, 28 }, { 20, 29, 24, 30.5 } }) do
    L.bg:line(c[1], c[2], c[3], c[4], F[5])
  end
  -- The column: flares at the base and the top, licks out at the sides.
  local function width(y) return 4.4 + math.max(0, (y - 20) * 0.45) + math.max(0, (8 - y) * 0.28) + math.sin(y * 0.9) * 0.6 end
  local function mid(y) return 16 + math.sin(y * 0.45 + 1) * 0.9 end
  local column = function(x, y) return y < 27 and math.abs(x - mid(y)) <= width(y) end
  L.art:fill(column, function(x, y, ix, iy)
    local r = math.abs(x - mid(y)) / width(y)
    if r > 0.78 then return F[3] end
    if r > 0.5 then return K.at({ F[4], F[5] }, (y - 4) / 26, ix, iy, true) end
    if r > 0.22 then return F[6] end
    return F[7]
  end)
  for _, t in ipairs({ { 9.5, 22, 2.4, 9, -2 }, { 22.5, 21, 2.4, 10, 2 }, { 11, 12, 1.8, 7, -2.5 }, { 21, 9, 1.8, 7, 2.5 }, { 6, 27, 2, 6, -1 }, { 26, 27, 2, 6, 1 } }) do
    L.art:fill(K.flame(t[1], t[2], t[3], t[4], t[5]), F[4])
    L.art:fill(K.flame(t[1] + t[5] * 0.15, t[2], t[3] * 0.5, t[4] * 0.6, t[5]), F[5])
  end
  L.outline_colour = F[1]
  for i = 0, 13 do
    local x = 3 + K.noise(i * 3.3, 1.2) * 26
    local y = 2 + K.noise(i * 2.1, 7.7) * 20
    if math.abs(x - 16) > 6.5 then L.fx:dot(x, y, i % 3 == 0 and F[7] or F[6]) end
  end
end
