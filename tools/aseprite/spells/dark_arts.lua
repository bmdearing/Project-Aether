-- Dark Arts: a hand raised in refusal, an entropic sigil burning in the
-- palm, the Mantle's fragments breaking against its ward.
return function(K, L)
  local E = K.RAMPS.entropic
  K.backdrop(L.bg, E, 16, 16)
  K.glow(L.bg, 16, 15, 14, E[4], 0.55)
  -- Ward: a half-ring the fragments break against.
  L.bg:fill(K.arc(16, 18, 12, 13, math.pi * 1.0, math.pi * 2.0), E[5], 0.6)
  for i = 0, 8 do
    local a = math.pi + (i + 0.5) / 9 * math.pi
    local x, y = 16 + math.cos(a) * 14.5, 18 + math.sin(a) * 14.5
    L.art:fill(K.shard(x, y, a + math.pi, 3.4, 1), i % 2 == 0 and E[4] or E[5])
    L.fx:dot(16 + math.cos(a) * 12.5, 18 + math.sin(a) * 12.5, E[6])
  end
  -- Open hand, palm toward us.
  local hand = K.union(
    K.poly({ 10, 15, 22, 15, 21.5, 24, 19.5, 33, 12.5, 33, 10.5, 24 }),
    K.seg(11.5, 15, 11, 9, 2.4), K.seg(14.6, 15, 14.4, 6.5, 2.5), K.seg(17.6, 15, 17.8, 7, 2.5), K.seg(20.5, 15.5, 21.2, 10, 2.3),
    K.seg(10.8, 21, 7, 16.5, 2.6)
  )
  L.art:fill(hand, K.linear(8, 7, 22, 30, { "#4a3d52", "#352b3d", "#241d2b", "#17121c" }, true))
  L.art:rim(hand, E[5], 0, -1)
  for _, x in ipairs({ 11.3, 14.5, 17.7 }) do L.art:line(x + 1.5, 9, x + 1.5, 14.5, "#120e16") end
  -- The sigil: an eye inside a broken ring.
  L.art:fill(K.ring(16, 21, 3.4, 4.2), E[6])
  L.art:fill(K.inter(K.disc(16, 18.6, 3.2), K.disc(16, 23.4, 3.2)), E[6])
  L.art:fill(K.disc(16, 21, 1.1), "#000000")
  L.outline_colour = E[1]
end
