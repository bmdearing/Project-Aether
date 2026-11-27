-- Invocation of Arach: the Weaver of the Deep descending on her thread over
-- a web, her brood hatching from a sac below.
return function(K, L)
  local E = K.RAMPS.entropic
  K.backdrop(L.bg, E, 16, 12)
  -- Web behind everything.
  for k = 0, 7 do
    local a = k * math.pi / 4 + 0.2
    L.bg:line(16, 12, 16 + math.cos(a) * 22, 12 + math.sin(a) * 22, E[3], 0.9)
  end
  for _, r in ipairs({ 6, 10, 14.5 }) do
    local pts = {}
    for k = 0, 8 do
      local a = k * math.pi / 4 + 0.2
      pts[#pts + 1] = 16 + math.cos(a) * r; pts[#pts + 1] = 12 + math.sin(a) * r
    end
    L.bg:path(pts, E[3], 0.9)
  end
  K.glow(L.bg, 16, 13, 11, E[4], 0.55)
  L.fx:line(16, 0, 16, 7, E[5])
  -- The Weaver: abdomen, head, eight legs.
  local legs = {}
  for side = -1, 1, 2 do
    for i = 0, 3 do
      local ky = 10 + i * 1.6
      local kx = 16 + side * (6 + i * 0.5)
      local fx, fy = 16 + side * (9 + i * 1.2), ky + 4 + i * 1.5
      legs[#legs + 1] = K.stroke({ 16 + side * 1.5, 11.5 + i * 0.8, kx, ky - 3 + i, fx, fy }, 1.5)
    end
  end
  local leg_shape = K.union(table.unpack(legs))
  L.art:fill(leg_shape, "#3a2848")
  L.art:rim(leg_shape, E[5], 0, -1)
  L.art:fill(K.ellipse(16, 16, 4.2, 5), K.sphere(16, 16, 5, { "#120c18", "#2a1838", E[3], E[4] }, -0.4, -0.7, true))
  L.art:fill(K.ellipse(16, 9.5, 2.6, 2.4), "#1b1222")
  L.art:path({ 16, 13.5, 15, 16, 16, 18.5, 17, 16, 16, 13.5 }, E[6])
  for _, e in ipairs({ { 15, 9 }, { 17, 9 }, { 15.5, 10.3 }, { 16.5, 10.3 } }) do L.fx:dot(e[1], e[2], "#ff66d0") end
  -- Egg sac splitting open, spiderlings spilling out.
  L.art:fill(K.ellipse(16, 27, 5, 3.6), K.radial(16, 26, 5, { E[3], E[4], E[5], "#d8c0e0" }, true))
  L.art:path({ 13, 25, 15, 27, 14.5, 29 }, "#0a060e")
  for _, s in ipairs({ { 9, 28 }, { 23, 27 }, { 21, 30.5 }, { 11, 31 } }) do
    L.art:fill(K.disc(s[1], s[2], 0.9), "#1b1222")
    L.fx:dot(s[1], s[2] - 0.6, "#ff66d0")
  end
  L.outline_colour = E[1]
end
