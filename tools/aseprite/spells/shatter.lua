-- Shatter: a cracked crystal of ailments bursting apart, each shard flaring
-- in its own element.
return function(K, L)
  local C, F, Y, E = K.RAMPS.cold, K.RAMPS.fire, K.RAMPS.lightning, K.RAMPS.entropic
  K.backdrop(L.bg, C, 16, 16)
  K.glow(L.bg, 16, 16, 15, C[5], 0.5)
  -- Shockwave ring.
  L.bg:fill(K.ring(16, 16, 11, 12.2), C[5], 0.5)
  -- Core crystal, splitting along bright cracks.
  local core = K.poly({ 16, 7, 21, 13, 19.5, 22, 16, 25, 12.5, 22, 11, 13 })
  L.art:fill(core, K.linear(12, 8, 20, 24, { C[6], C[5], C[4], C[3] }, true))
  L.art:path({ 16, 8, 15, 14, 17, 18, 15.5, 24 }, C[7])
  L.art:path({ 15, 14, 12, 16 }, C[7]); L.art:path({ 17, 18, 20, 16 }, C[7])
  -- Element shards flying from the corners.
  local shards = { { 6, 6, F }, { 26, 6, Y }, { 26, 26, E }, { 6, 26, C } }
  for _, s in ipairs(shards) do
    local a = math.atan(s[2] - 16, s[1] - 16)
    local r = s[3]
    L.bg:line(16 + math.cos(a) * 9, 16 + math.sin(a) * 9, s[1], s[2], r[4], 0.8)
    L.art:fill(K.shard(s[1], s[2], a, 6, 1.9), r[5])
    L.art:fill(K.shard(s[1] + math.cos(a) * 0.5, s[2] + math.sin(a) * 0.5, a, 3.2, 0.8), r[6])
  end
  L.outline_colour = C[1]
  L.fx:sparkle(16, 16, 2, C[7], C[5])
end
