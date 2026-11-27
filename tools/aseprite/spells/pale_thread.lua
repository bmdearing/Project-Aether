-- Pale Thread: a pale thread drawn out of a Hollowed's gaping mouth, its
-- strength flowing down it into a ward sigil held up close.
return function(K, L)
  local P = K.RAMPS.pale
  K.backdrop(L.bg, P, 9, 9)
  K.glow(L.bg, 24, 23, 10, P[5], 0.5)
  -- The Hollowed: a gaunt, sunken head in the upper left.
  local head = K.union(K.ellipse(9.5, 9, 6.5, 8), K.poly({ 5, 14, 14, 14, 12.5, 20, 7, 20 }))
  L.art:fill(head, K.linear(4, 2, 15, 20, { P[4], P[3], P[2], "#1c1b1e" }, true))
  L.art:fill(K.ellipse(7, 8.5, 1.8, 2.3), "#050505")
  L.art:fill(K.ellipse(12, 8.5, 1.8, 2.3), "#050505")
  L.art:fill(K.ellipse(9.5, 16, 2.2, 3.2), "#050505")
  L.art:path({ 4, 11, 5.5, 13, 5, 16 }, P[2]); L.art:path({ 15, 11, 13.5, 13, 14, 16 }, P[2])
  L.fx:dot(7, 8.5, P[5]); L.fx:dot(12, 8.5, P[5])
  -- The thread, sagging out of the mouth, with motes flowing down it.
  local thread = { 9.5, 16, 13, 21, 18, 23.5, 22, 23.5 }
  L.bg:fill(K.stroke(thread, 2.4), P[4], 0.5)
  L.fx:path(thread, P[7])
  for _, t in ipairs({ { 11.6, 19.6 }, { 15.5, 22.8 }, { 19.5, 23.7 } }) do L.fx:fill(K.disc(t[1], t[2], 0.9), P[6]) end
  -- Ward sigil: a shield filling with pale light.
  L.art:fill(K.poly({ 19, 18.5, 29, 18.5, 29, 25, 24, 30.5, 19, 25 }), K.linear(19, 18, 29, 31, { P[6], P[5], P[4], P[3] }, true))
  L.art:fill(K.poly({ 21, 20.5, 27, 20.5, 27, 24.4, 24, 27.8, 21, 24.4 }), P[3])
  L.art:line(24, 21.5, 24, 26.5, P[6]); L.art:line(22, 23, 26, 23, P[6])
  L.outline_colour = "#060606"
end
