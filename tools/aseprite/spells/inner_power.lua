-- Inner Power: the Freeblood, head bowed, drawing streams of Aether in from
-- all round into a burning core in the chest.
return function(K, L)
  local A = K.RAMPS.aetheric
  K.backdrop(L.bg, A, 16, 21)
  K.glow(L.bg, 16, 21, 12, A[4], 0.6)
  -- Streams curving in from the frame's edges.
  for i, s in ipairs({ { 0, 4, 6, 12 }, { 32, 4, 26, 12 }, { 0, 30, 6, 26 }, { 32, 30, 26, 26 }, { 16, -1, 11, 7 } }) do
    local pts = { s[1], s[2], s[3], s[4], 16, 21 }
    L.bg:fill(K.stroke(pts, 2.2), A[4], 0.45)
    L.bg:path(pts, A[5], 0.9)
    L.fx:dot((s[1] + s[3]) / 2, (s[2] + s[4]) / 2, A[6])
  end
  -- Bust, hood lowered over the face.
  local body = K.hooded(16, 7, 30)
  L.art:fill(body, "#0d1a1c")
  L.art:rim(body, A[4], 0, -1)
  L.art:rim(body, A[3], -1, 0); L.art:rim(body, A[3], 1, 0)
  L.art:fill(K.ellipse(16, 13.6, 2.6, 2), "#030909")
  -- The core: veins of light spreading from it.
  for _, v in ipairs({ { 16, 21, 12, 24, 10, 29 }, { 16, 21, 20, 24, 22, 29 }, { 16, 21, 16, 26, 15, 31 } }) do
    L.art:path(v, A[5])
  end
  L.art:fill(K.disc(16, 21, 3.2), A[6])
  L.fx:fill(K.disc(16, 21, 1.7), "#ffffff")
  L.outline_colour = A[1]
end
