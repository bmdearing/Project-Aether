-- Elemental Fragility: inside the curse ring, a thin membrane torn by three
-- claw marks of fire, frost and storm.
return function(K, L)
  local F, C, Y = K.RAMPS.fire, K.RAMPS.cold, K.RAMPS.lightning
  K.backdrop(L.bg, F, 16, 16)
  K.glow(L.bg, 16, 16, 14, F[3], 0.5)
  K.curse_ring(L.bg, 16, 16, 13.2, F[5], 0.85)
  -- The skin: a pale stretched disc, thin and veined.
  local skin = K.disc(16, 16, 9.5)
  L.art:fill(skin, K.radial(16, 14, 11, { "#3a2a2a", "#6b5049", "#987565", "#b8957f" }, true))
  for _, v in ipairs({ { 9, 12, 13, 15, 12, 19 }, { 22, 10, 19, 14, 21, 18 }, { 14, 24, 17, 20, 20, 23 } }) do
    L.art:path(v, "#6b3a35")
  end
  -- Three tears, each glowing in its element.
  local tears = { { 10.5, 8.5, 13.5, 22.5, F }, { 15, 7.5, 17.5, 24, C }, { 19.5, 8.5, 21.5, 22.5, Y } }
  for _, t in ipairs(tears) do
    local r = t[5]
    L.art:fill(K.stroke({ t[1], t[2], t[3], t[4] }, function(u) return 0.6 + math.sin(u * math.pi) * 2 end), r[2])
    L.art:fill(K.stroke({ t[1], t[2], t[3], t[4] }, function(u) return math.sin(u * math.pi) * 1 end), r[5])
    L.fx:line(t[1] + (t[3] - t[1]) * 0.3, t[2] + (t[4] - t[2]) * 0.3, t[1] + (t[3] - t[1]) * 0.6, t[2] + (t[4] - t[2]) * 0.6, r[7] or r[6])
  end
  L.outline_colour = "#0a0505"
end
