-- Caltrops: iron caltrops strewn over the ground, one close up in front,
-- a spike wet with blood.
return function(K, L)
  local S, B = K.RAMPS.steel, K.RAMPS.blood
  K.backdrop(L.bg, K.RAMPS.rock, 16, 12)
  L.bg:fill(function(x, y) return y > 9 end, function(x, y, ix, iy)
    return K.at(K.RAMPS.rock, 0.25 + K.noise(x * 0.5, y * 0.9) * 0.35 - (y - 9) / 60, ix, iy, true)
  end)
  -- A caltrop: three spikes splayed on the ground, one pointing up.
  local function caltrop(cx, cy, s, rot)
    local up = K.poly({ cx - 0.9 * s, cy, cx, cy - 4.6 * s, cx + 0.9 * s, cy })
    local feet = {}
    for k = 0, 2 do
      local a = rot + k * math.pi * 2 / 3
      local tx, ty = cx + math.cos(a) * 4.6 * s, cy + math.sin(a) * 2.1 * s
      local px, py = -math.sin(a) * 0.9 * s, math.cos(a) * 0.4 * s
      feet[#feet + 1] = K.poly({ cx + px, cy + py, tx, ty, cx - px, cy - py })
    end
    L.bg:fill(K.ellipse(cx + 0.6 * s, cy + 1.2 * s, 4.5 * s, 1.6 * s), "#000000", 0.45)
    L.art:fill(K.union(table.unpack(feet)), function(x, y) return y < cy and S[5] or S[4] end)
    L.art:fill(up, function(x) return x < cx and S[6] or S[4] end)
    L.fx:dot(cx - 0.4 * s, cy - 3.4 * s, S[7])
  end
  caltrop(6, 14, 1.1, 0.4)
  caltrop(26.5, 14.5, 1.1, 1.1)
  caltrop(23, 23, 1.4, 2.2)
  caltrop(11.5, 27, 2.3, 0.9)
  -- Blood on the near spike and a few drops beneath.
  L.art:fill(K.poly({ 10.4, 21, 11.5, 16.4, 12.6, 21 }), B[4])
  L.fx:dot(11.4, 17.6, B[6])
  L.art:fill(K.drop(16.5, 29.5, 1), B[3])
  L.outline_colour = "#050404"
end
