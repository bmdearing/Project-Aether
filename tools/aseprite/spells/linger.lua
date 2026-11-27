-- Linger: a pale blight, a coiling knot of rot, already splitting into two
-- smaller knots that reach for the next victims.
return function(K, L)
  local P = K.RAMPS.pale
  K.backdrop(L.bg, P, 16, 12)
  K.glow(L.bg, 16, 12, 12, P[4], 0.5)
  local function knot(cx, cy, r, turns, seed)
    local pts = {}
    for i = 0, 30 do
      local t = i / 30
      local a = t * math.pi * 2 * turns + seed
      local rr = r * (0.2 + t * 0.8) * (0.85 + K.noise(i * 0.7, seed) * 0.3)
      pts[#pts + 1] = cx + math.cos(a) * rr
      pts[#pts + 1] = cy + math.sin(a) * rr
    end
    K.glow(L.bg, cx, cy, r * 1.8, P[5], 0.4)
    L.art:fill(K.disc(cx, cy, r * 0.95), K.radial(cx, cy, r, { "#1c1b1e", "#2a282c", P[2] }, true))
    L.art:fill(K.stroke(pts, r * 0.22), P[5])
    L.fx:path(pts, P[7])
  end
  -- Threads from the big knot down to the two small ones.
  for _, t in ipairs({ { 12, 15, 9, 20, 7, 23.5 }, { 20, 15, 23, 20, 25, 23.5 } }) do
    L.bg:fill(K.stroke(t, 1.8), P[4], 0.6)
    L.fx:path(t, P[6])
  end
  knot(16, 10.5, 7, 2.2, 0.4)
  knot(7, 25, 3.8, 1.6, 2.1)
  knot(25, 25, 3.8, 1.6, 4.3)
  L.outline_colour = "#060606"
  for i = 0, 7 do
    L.fx:dot(3 + K.noise(i * 2.1, 3) * 26, 2 + K.noise(i * 1.5, 7) * 28, P[5])
  end
end
