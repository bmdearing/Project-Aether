-- Frost Armour: an ice shield bearing a snowflake, shards orbiting it.
return function(K, L)
  local C = K.RAMPS.cold
  K.backdrop(L.bg, C)
  K.glow(L.bg, 16, 16, 13, C[4], 0.45)
  for i = 0, 7 do
    local a = i * math.pi / 4 + math.pi / 8
    L.art:fill(K.shard(16 + math.cos(a) * 11, 16 + math.sin(a) * 11, a, 4.4, 1.5), C[5])
  end
  local shield = { 9, 8, 23, 8, 23.5, 15, 20.5, 21, 16, 25.5, 11.5, 21, 8.5, 15 }
  L.art:fill(K.poly(shield), C[3])
  local inner = {}
  for i = 1, #shield, 2 do
    inner[i] = 16 + (shield[i] - 16) * 0.78
    inner[i + 1] = 16 + (shield[i + 1] - 16) * 0.78
  end
  L.art:fill(K.poly(inner), K.linear(10, 9, 21, 22, { C[6], C[5], C[4] }, true))
  local cx, cy = 16, 15
  for i = 0, 2 do
    local a = i * math.pi / 3 + math.pi / 2
    local dx, dy = math.cos(a) * 4.5, math.sin(a) * 4.5
    L.fx:line(cx - dx, cy - dy, cx + dx, cy + dy, C[7])
  end
  L.fx:dot(cx, cy, C[7])
  L.outline_colour = C[1]
end
