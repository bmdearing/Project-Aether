-- Mage Armour: a skin of woven Aether over the Freeblood, a blade glancing
-- off the weave before it can reach flesh.
return function(K, L)
  local A, S = K.RAMPS.aetheric, K.RAMPS.steel
  K.backdrop(L.bg, A, 16, 14)
  K.glow(L.bg, 16, 16, 15, A[4], 0.5)
  -- Figure.
  local body = K.hooded(16, 5, 30)
  L.art:fill(body, "#0d1a1c")
  L.art:fill(K.ellipse(16, 11, 2.6, 1.9), "#030909")
  L.art:dot(15, 11, A[6]); L.art:dot(17.2, 11, A[6])
  -- The weave: a shell just outside the body, hex-lattice of light.
  local shell = K.diff(K.ellipse(16, 18, 13.5, 15), K.ellipse(16, 18, 12.3, 13.8))
  L.bg:fill(K.ellipse(16, 18, 13.5, 15), function(x, y, ix, iy)
    local u, v = x * 0.55, y * 0.64
    local hex = (math.abs((u + (math.floor(v) % 2) * 0.5) % 1 - 0.5) < 0.08) or (math.abs(v % 1 - 0.5) < 0.07)
    if hex then return A[5] end
  end, 0.55)
  L.fx:fill(shell, A[6], 0.9)
  -- The blade striking the shell and glancing off.
  L.art:fill(K.poly({ 34, -1, 35, 1, 25.5, 7.8, 24.2, 6.4 }), S[5])
  L.art:line(33, 0, 25, 7, S[7])
  L.outline_colour = A[1]
  L.fx:sparkle(25, 7, 3, "#ffffff", A[6])
  for i = 0, 4 do
    local a = -math.pi * 0.6 + i * 0.35
    L.fx:line(25 + math.cos(a) * 2, 7 + math.sin(a) * 2, 25 + math.cos(a) * 5, 7 + math.sin(a) * 5, A[6])
  end
end
