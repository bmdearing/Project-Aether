-- Blink: afterimage chevrons ending in a flash where you land.
return function(K, L)
  local B = K.RAMPS.blink
  K.backdrop(L.bg, B)
  K.glow(L.bg, 23, 16, 9, B[5], 0.5)
  local function chevron(x)
    return K.stroke({ x - 3, 8, x + 3, 16, x - 3, 24 }, 3.2)
  end
  L.bg:fill(chevron(8), B[3], 0.8)
  L.bg:fill(chevron(13), B[4], 0.9)
  L.art:fill(chevron(18.5), K.linear(14, 8, 22, 24, { B[6], B[5], B[4] }, true))
  L.outline_colour = B[1]
  L.fx:sparkle(25, 16, 3, B[7], B[5])
  L.fx:dot(24, 15, B[6]); L.fx:dot(26, 17, B[6]); L.fx:dot(24, 17, B[6]); L.fx:dot(26, 15, B[6])
end
