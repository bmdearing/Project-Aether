-- Nova: a burst of lightning forked outward from a white-hot core.
return function(K, L)
  local Y = K.RAMPS.lightning
  K.backdrop(L.bg, K.RAMPS.night)
  K.glow(L.bg, 16, 16, 14, Y[4], 0.5)
  L.bg:fill(K.ring(16, 16, 12.3, 13.4), Y[4], 0.55)
  for i = 0, 7 do
    local a = i * math.pi / 4 + 0.2
    local dx, dy = math.cos(a), math.sin(a)
    local px, py = -dy, dx
    local pts = {}
    local radii = { 4.5, 7.5, 10.5, 13 }
    local jog = { 0, 1.6, -1.4, 0.4 }
    for k = 1, 4 do
      pts[#pts + 1] = 16 + dx * radii[k] + px * jog[k]
      pts[#pts + 1] = 16 + dy * radii[k] + py * jog[k]
    end
    L.art:fill(K.stroke(pts, 1.9), Y[5])
    L.fx:path(pts, Y[7])
  end
  L.art:fill(K.disc(16, 16, 4.6), Y[5])
  L.art:fill(K.disc(16, 16, 3.2), Y[6])
  L.fx:fill(K.disc(16, 16, 1.8), Y[7])
  L.outline_colour = Y[2]
end
