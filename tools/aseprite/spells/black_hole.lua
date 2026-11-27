-- Black Hole: a hole in the world where the Mantle shows through. Broken
-- fragments of reality are dragged into it and the space around it glitches.
return function(K, L)
  local E = K.RAMPS.entropic
  K.backdrop(L.bg, E, 16, 16)
  K.glow(L.bg, 16, 16, 13, E[4], 0.6)
  -- Glitch bands: rows of the backdrop torn sideways.
  for _, b in ipairs({ { 7, 2.5, 3 }, { 21.5, 1.5, -4 }, { 26, 1, 2 } }) do
    local y0 = math.floor(b[1] * K.S)
    for y = y0, y0 + math.floor(b[2] * K.S) do
      local row = {}
      for x = 0, K.N - 1 do row[x] = L.bg:get(x, y) end
      for x = 0, K.N - 1 do
        local src = row[(x - b[3]) % K.N]
        if src then L.bg.px[y * K.N + x] = { src[1], src[2], src[3], 255 } end
      end
    end
  end
  -- Fragments: small slabs stretched toward the centre, brighter as they near it.
  for i = 0, 15 do
    local a = i * 2.39996 + 0.3
    local r = 6.5 + K.noise(i * 1.9, 0.4) * 8.5
    local x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r
    local len = 1.5 + (15 - r) * 0.35
    local shape = K.shard(x, y, a + math.pi, len * 2, 0.8 + K.noise(i, 5) * 0.7)
    local c = r < 10 and E[6] or (i % 3 == 0 and E[5] or E[4])
    L.art:fill(shape, c)
    L.bg:line(x, y, 16 + math.cos(a) * (r + 3.5), 16 + math.sin(a) * (r + 3.5), E[3], 0.8)
  end
  -- Broken lensing ring, split into two offset hues.
  for k = 0, 5 do
    local a0 = k * math.pi / 3 + 0.2
    L.fx:fill(K.arc(16.6, 16, 6.6, 7.3, a0, a0 + 0.7), "#7fd6c4", 0.55)
    L.fx:fill(K.arc(16, 16, 6.6, 7.3, a0, a0 + 0.7), E[6])
  end
  -- The hole: ragged, lightless.
  L.art:fill(K.poly(K.jagged_ellipse(16, 16, 4.8, 4.8, 14, 0.9, 11)), "#000000")
  L.outline_colour = E[1]
end
