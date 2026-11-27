-- Frost Armour: the Freeblood sheathed in ice. An enemy blade strikes the
-- shoulder and the crust bursts back at it.
return function(K, L)
  local C, S = K.RAMPS.cold, K.RAMPS.steel
  K.backdrop(L.bg, C, 20, 10)
  K.glow(L.bg, 24, 11, 9, C[5], 0.6)
  -- Bust filling the lower frame.
  L.art:fill(K.hooded(15, 5, 30), "#0c1220")
  L.art:fill(K.ellipse(15, 10.8, 2.6, 1.8), "#04060a")
  L.art:dot(14, 10.8, C[6]); L.art:dot(16.2, 10.8, C[6])
  -- Ice plates over shoulders and chest.
  local plates = {
    { 4, 21, 7.5, 16.5, 12, 15.5, 11, 20.5 },
    { 18, 15.5, 22.5, 16.5, 26, 21, 19, 20.5 },
    { 11, 20.5, 15, 18.5, 19, 20.5, 17.5, 26, 12.5, 26 },
    { 3, 26, 4, 21, 11, 20.5, 12.5, 26, 9, 32 },
    { 17.5, 26, 19, 20.5, 26, 21, 27, 26, 21, 32 },
  }
  L.art:facets(plates, 15, 20, { C[2], C[3], C[4], C[5] }, -0.6, -0.8)
  for _, p in ipairs(plates) do
    L.art:path({ p[1], p[2], p[3], p[4], p[5], p[6] }, C[6])
    L.art:path(p, C[1])
  end
  -- Hood and cloak edges frosted over.
  L.art:rim(K.hooded(15, 5, 30), C[4], 0, -1)
  -- Icicle spikes off the shoulders.
  L.art:fill(K.shard(5, 15.5, -2.3, 6, 1.4), C[5])
  L.art:fill(K.shard(25.5, 15, -0.75, 6, 1.4), C[5])
  L.art:fill(K.shard(8.5, 14.5, -1.9, 4.5, 1.1), C[4])
  -- The striking blade, coming in from the upper right.
  L.art:fill(K.poly({ 33, 0, 34, 1.5, 25.5, 11.5, 24.5, 10 }), S[5])
  L.art:line(32, 1, 25.5, 10.2, S[7])
  L.outline_colour = C[1]
  -- Retaliation burst at the point of impact.
  for i = 0, 6 do
    local a = -math.pi * 0.95 + i * 0.42
    L.fx:fill(K.shard(24.5 + math.cos(a) * 4, 12.5 + math.sin(a) * 4, a, 3.2, 0.8), C[6])
  end
  L.fx:sparkle(24.5, 12, 2, C[7], C[5])
end
