-- Purge: a burst of cleansing light bursting the chains and blight off the
-- caster, links flying apart.
return function(K, L)
  local G = K.RAMPS.gold
  K.backdrop(L.bg, G, 16, 16)
  K.glow(L.bg, 16, 16, 16, G[5], 0.7)
  for i = 0, 11 do
    local a = i * math.pi / 6 + 0.13
    L.bg:fill(K.poly({ 16, 16, 16 + math.cos(a - 0.09) * 24, 16 + math.sin(a - 0.09) * 24, 16 + math.cos(a + 0.09) * 24, 16 + math.sin(a + 0.09) * 24 }), G[6], 0.35)
  end
  -- Broken chain links flying outward, dark and smoking.
  local function link(cx, cy, a, s)
    local outer = K.ellipse(0, 0, 2.2 * s, 1.3 * s)
    local inner = K.ellipse(0, 0, 1.3 * s, 0.5 * s)
    local ca, sa = math.cos(a), math.sin(a)
    local shape = function(x, y)
      local dx, dy = x - cx, y - cy
      local u, v = dx * ca + dy * sa, -dx * sa + dy * ca
      return outer(u, v) and not inner(u, v) and not (u > 1.2 * s and v < 0)
    end
    L.art:fill(shape, "#2a2420")
    L.art:rim(shape, G[4], 0, -1)
  end
  for i, l in ipairs({ { 5.5, 6.5, 0.7 }, { 26.5, 6, -0.6 }, { 26.5, 25.5, 0.8 }, { 5.5, 25.5, -0.7 } }) do
    link(l[1], l[2], l[3], 2.3)
    local a = math.atan(l[2] - 16, l[1] - 16)
    L.bg:line(16 + math.cos(a) * 7, 16 + math.sin(a) * 7, l[1] - math.cos(a) * 2.5, l[2] - math.sin(a) * 2.5, "#3a3028", 0.6)
  end
  -- The bright core.
  L.art:fill(K.disc(16, 16, 5.4), G[5])
  L.art:fill(K.disc(16, 16, 4), G[6])
  L.fx:fill(K.disc(16, 16, 2.4), "#ffffff")
  L.fx:sparkle(16, 16, 4, "#ffffff", G[6])
  L.outline_colour = G[1]
end
