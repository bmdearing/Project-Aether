-- iconkit: pixel-art icon toolkit for Aseprite's Lua API.
-- Icons are drawn into RGBA buffers of K.N x K.N pixels. Scripts work in a
-- 32x32 design space (K.U) whatever K.N is: shapes are tested at pixel centres
-- mapped back to design units, and line/dot coordinates are scaled up, then written as a layered .aseprite file:
--   backdrop  dark disc + glows (alpha blending allowed)
--   outline   generated 1px outline around `art`
--   art       the opaque subject
--   fx        sparks/highlights drawn over everything, no outline
-- Shapes are predicates over pixel centres; paints are a colour or a
-- function(px, py, x, y) -> colour.

local K = {}
K.U = 32           -- design units across
K.N = 48           -- pixels across
K.S = K.N / K.U    -- pixels per design unit
K.C = 16           -- canvas centre, design units
K.SAT = 0.72       -- global saturation (moodier than the raw ramps)
K.VAL = 0.9        -- global brightness
K.GLOW = 0.65      -- scales every glow

-- --- colour ------------------------------------------------------------------

function K.hex(h)
  if type(h) == "table" then return h end
  h = h:gsub("#", "")
  local a = #h >= 8 and tonumber(h:sub(7, 8), 16) or 255
  local r, g, b = tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)
  local lum = 0.3 * r + 0.59 * g + 0.11 * b
  local function mood(v) return math.floor(math.max(0, math.min(255, (lum + (v - lum) * K.SAT) * K.VAL)) + 0.5) end
  return { mood(r), mood(g), mood(b), a }
end

-- Hue-shifted ramps, darkest first: shadows lean cool, highlights warm.
K.RAMPS = {
  fire      = { "#2a0d12", "#5c1a14", "#a3281a", "#e0521f", "#f79a2e", "#ffd96a", "#fff4c2" },
  cold      = { "#0f1a33", "#1f3d66", "#2f6fa3", "#4fa8d6", "#8fdcf2", "#e0fbff", "#ffffff" },
  lightning = { "#1a1530", "#3a2f5c", "#8a6f1f", "#d9b52a", "#ffe75a", "#fff8c2", "#ffffff" },
  aetheric  = { "#0c1f24", "#14404a", "#1f6e73", "#36a39b", "#6fd6c0", "#c9fff0", "#ffffff" },
  entropic  = { "#120a1c", "#2a1340", "#4a1f6b", "#7a3399", "#b05fd1", "#e3a8ff", "#fff0ff" },
  pale      = { "#1a1a1f", "#3d3b38", "#6e6a60", "#a8a392", "#d6d1bf", "#f5f2e6", "#ffffff" },
  steel     = { "#121318", "#2b2e38", "#4d525f", "#7a8090", "#b1b6c2", "#e6e9ef", "#ffffff" },
  blink     = { "#0e1a2e", "#1d3557", "#2f5f8f", "#4f93c9", "#8cc6ff", "#d6eeff", "#ffffff" },
  warcry    = { "#2a140a", "#55260f", "#8f3f17", "#d06a25", "#f2994a", "#ffd08a", "#fff1d6" },
  gold      = { "#2e1f0a", "#5e3f12", "#9c6b1e", "#d19a34", "#eec66a", "#fff0b0", "#ffffff" },
  coin_gold = { "#3a2204", "#6e4306", "#b07408", "#e6a812", "#ffd23a", "#fff08a", "#ffffff" },
  silver    = { "#15171d", "#30343f", "#565c6b", "#8a91a0", "#bcc2cd", "#e6e9ef", "#ffffff" },
  copper    = { "#1f0d08", "#4a1f12", "#7f3a1d", "#b5612e", "#d98c4f", "#f2bf8a", "#fff0dc" },
  wood      = { "#1f130b", "#3d2615", "#64401f", "#8c5d2e", "#b07d45" },
  leather   = { "#1c120c", "#3a2416", "#5c3a22", "#7d5232" },
  night     = { "#0a0a12", "#151528", "#22223d", "#33335a" },
  storm     = { "#0b0d14", "#1a1f2c", "#2b3243", "#414a5f", "#5d6780", "#8590a8" },
  blood     = { "#1a0508", "#3d0a10", "#6e1219", "#a3202a", "#d4434a", "#f08a80" },
  rock      = { "#100b09", "#241a15", "#3e2e25", "#5f4737", "#83654f", "#a88a70" },
  rot       = { "#0e1009", "#1f2612", "#38431b", "#5d6a27", "#8c973a", "#c4c76e" },
}

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
K.clamp = clamp

-- Colour from a ramp at t in [0, 1]. With `dither`, the middle of each step
-- boundary is checkered so bands blend instead of stepping.
function K.at(ramp, t, x, y, dither)
  local n = #ramp
  local f = clamp(t, 0, 1) * (n - 1)
  local i = math.floor(f)
  local fr = f - i
  if dither and x and fr > 0.35 and fr < 0.65 then
    if (x + y) % 2 == 0 then i = i + 1 end
  elseif fr >= 0.5 then
    i = i + 1
  end
  return ramp[clamp(i, 0, n - 1) + 1]
end

-- --- buffers -----------------------------------------------------------------

local Buf = {}
Buf.__index = Buf

function K.buffer() return setmetatable({ px = {} }, Buf) end

function Buf:get(x, y)
  if x < 0 or y < 0 or x >= K.N or y >= K.N then return nil end
  return self.px[y * K.N + x]
end

-- Composites colour `c` (with extra alpha `a`) over the pixel.
function Buf:put(x, y, c, a)
  if x < 0 or y < 0 or x >= K.N or y >= K.N then return end
  c = K.hex(c)
  local alpha = (c[4] / 255) * (a or 1)
  if alpha <= 0.001 then return end
  local k = y * K.N + x
  local d = self.px[k]
  if alpha >= 0.999 or not d then
    self.px[k] = { c[1], c[2], c[3], math.floor(alpha * 255 + 0.5) }
    return
  end
  local da = d[4] / 255
  local oa = alpha + da * (1 - alpha)
  local function mix(s, t) return math.floor((s * alpha + t * da * (1 - alpha)) / oa + 0.5) end
  self.px[k] = { mix(c[1], d[1]), mix(c[2], d[2]), mix(c[3], d[3]), math.floor(oa * 255 + 0.5) }
end

function Buf:erase(x, y) self.px[y * K.N + x] = nil end

function Buf:fill(shape, paint, a)
  for y = 0, K.N - 1 do
    for x = 0, K.N - 1 do
      local px, py = (x + 0.5) / K.S, (y + 0.5) / K.S
      if shape(px, py) then
        local c = paint
        if type(paint) == "function" then c = paint(px, py, x, y) end
        if c then self:put(x, y, c, a) end
      end
    end
  end
end

-- Removes every pixel inside `shape` (cut-outs).
function Buf:cut(shape)
  for y = 0, K.N - 1 do
    for x = 0, K.N - 1 do
      if shape((x + 0.5) / K.S, (y + 0.5) / K.S) then self:erase(x, y) end
    end
  end
end

-- Crisp 1px line between design-unit points (Bresenham).
function Buf:line(x0, y0, x1, y1, c, a)
  local s = K.S
  x0, y0, x1, y1 = math.floor(x0 * s), math.floor(y0 * s), math.floor(x1 * s), math.floor(y1 * s)
  local dx, dy = math.abs(x1 - x0), -math.abs(y1 - y0)
  local sx, sy = x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
  local err = dx + dy
  while true do
    self:put(x0, y0, c, a)
    if x0 == x1 and y0 == y1 then break end
    local e2 = 2 * err
    if e2 >= dy then err = err + dy; x0 = x0 + sx end
    if e2 <= dx then err = err + dx; y0 = y0 + sy end
  end
end

-- Crisp 1px polyline through {x, y, x, y, ...}.
function Buf:path(pts, c, a)
  for i = 1, #pts - 3, 2 do self:line(pts[i], pts[i + 1], pts[i + 2], pts[i + 3], c, a) end
end

-- One pixel at a design-unit point.
function Buf:dot(x, y, c, a) self:put(math.floor((x + 0.5) * K.S), math.floor((y + 0.5) * K.S), c, a) end

-- 4-point sparkle at a design-unit point, arms `len` design units long.
function Buf:sparkle(x, y, len, c, arm)
  local px, py = math.floor((x + 0.5) * K.S), math.floor((y + 0.5) * K.S)
  local n = math.max(1, math.floor(len * K.S + 0.5))
  self:put(px, py, c)
  for i = 1, n do
    local col = (i == n and arm) or c
    self:put(px + i, py, col); self:put(px - i, py, col); self:put(px, py + i, col); self:put(px, py - i, col)
  end
end

-- New buffer holding a 1px outline round every opaque pixel of `self`.
function Buf:outline(c, diagonal)
  local out = K.buffer()
  for y = 0, K.N - 1 do
    for x = 0, K.N - 1 do
      if not self:get(x, y) then
        local hit = self:get(x - 1, y) or self:get(x + 1, y) or self:get(x, y - 1) or self:get(x, y + 1)
        if not hit and diagonal then
          hit = self:get(x - 1, y - 1) or self:get(x + 1, y - 1) or self:get(x - 1, y + 1) or self:get(x + 1, y + 1)
        end
        if hit then out:put(x, y, c) end
      end
    end
  end
  return out
end

-- --- shapes ------------------------------------------------------------------

function K.disc(cx, cy, r) return function(x, y) return (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r end end

function K.ellipse(cx, cy, rx, ry)
  return function(x, y) return ((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2 <= 1 end
end

function K.ring(cx, cy, r0, r1)
  return function(x, y)
    local d = (x - cx) ^ 2 + (y - cy) ^ 2
    return d >= r0 * r0 and d <= r1 * r1
  end
end

function K.rect(x0, y0, x1, y1) return function(x, y) return x >= x0 and x <= x1 and y >= y0 and y <= y1 end end

local function seg_dist(x, y, ax, ay, bx, by)
  local vx, vy = bx - ax, by - ay
  local l2 = vx * vx + vy * vy
  local t = l2 > 0 and clamp(((x - ax) * vx + (y - ay) * vy) / l2, 0, 1) or 0
  return math.sqrt((x - ax - t * vx) ^ 2 + (y - ay - t * vy) ^ 2), t
end
K.seg_dist = seg_dist

-- Capsule of width `w` from a to b.
function K.seg(ax, ay, bx, by, w)
  return function(x, y) return seg_dist(x, y, ax, ay, bx, by) <= w * 0.5 end
end

-- Polyline {x, y, ...}; `w` is a number or a function(t along the line).
function K.stroke(pts, w)
  local n = #pts / 2 - 1
  return function(x, y)
    for i = 1, n do
      local j = i * 2 - 1
      local d, t = seg_dist(x, y, pts[j], pts[j + 1], pts[j + 2], pts[j + 3])
      local width = type(w) == "function" and w((i - 1 + t) / n) or w
      if d <= width * 0.5 then return true end
    end
    return false
  end
end

-- Even-odd point-in-polygon for {x, y, ...}.
function K.poly(pts)
  local n = #pts / 2
  return function(x, y)
    local inside = false
    local j = n
    for i = 1, n do
      local xi, yi, xj, yj = pts[i * 2 - 1], pts[i * 2], pts[j * 2 - 1], pts[j * 2]
      if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then inside = not inside end
      j = i
    end
    return inside
  end
end

-- Ring section between angles a0..a1 (radians, y down, clockwise positive).
function K.arc(cx, cy, r0, r1, a0, a1)
  local ring = K.ring(cx, cy, r0, r1)
  return function(x, y)
    if not ring(x, y) then return false end
    local a = math.atan(y - cy, x - cx)
    return (a - a0) % (2 * math.pi) <= (a1 - a0)
  end
end

function K.union(...)
  local s = { ... }
  return function(x, y)
    for _, f in ipairs(s) do if f(x, y) then return true end end
    return false
  end
end

function K.diff(a, b) return function(x, y) return a(x, y) and not b(x, y) end end
function K.inter(a, b) return function(x, y) return a(x, y) and b(x, y) end end

-- Diamond shard centred near (cx, cy) pointing along `ang`.
function K.shard(cx, cy, ang, len, half)
  local dx, dy = math.cos(ang), math.sin(ang)
  local sx, sy = -dy * half, dx * half
  return K.poly({
    cx - dx * len * 0.35, cy - dy * len * 0.35,
    cx + sx, cy + sy,
    cx + dx * len * 0.65, cy + dy * len * 0.65,
    cx - sx, cy - sy,
  })
end

-- Flame tongue standing on (cx, base): round bottom, tapering, leaning tip.
function K.flame(cx, base, w, h, lean)
  lean = lean or 0
  return function(x, y)
    local u = (base - y) / h
    if u < -0.12 or u > 1 then return false end
    local hw
    if u < 0.3 then
      local k = (0.3 - u) / 0.42
      hw = w * math.sqrt(math.max(0, 1 - k * k))
    else
      hw = w * ((1 - u) / 0.7) ^ 1.25
    end
    local mid = cx + lean * u * u * h * 0.35
    return math.abs(x - mid) <= hw
  end
end

-- Hooded, cloaked figure (the Freeblood) standing `h` tall from `top`.
function K.hooded(cx, top, h)
  return K.union(
    K.ellipse(cx, top + 0.2 * h, 0.15 * h, 0.19 * h),
    K.poly({ cx - 0.12 * h, top + 0.16 * h, cx + 0.01 * h, top - 0.02 * h, cx + 0.12 * h, top + 0.16 * h }),
    K.poly({
      cx - 0.15 * h, top + 0.3 * h, cx + 0.15 * h, top + 0.3 * h,
      cx + 0.3 * h, top + 0.42 * h, cx + 0.36 * h, top + h,
      cx - 0.36 * h, top + h, cx - 0.3 * h, top + 0.42 * h,
    })
  )
end

-- Paints the pixels of `shape` whose neighbour (dx, dy) pixels away lies
-- outside it: a rim light (or shadow) on that side.
function Buf:rim(shape, c, dx, dy, a)
  local s = K.S
  for y = 0, K.N - 1 do
    for x = 0, K.N - 1 do
      if shape((x + 0.5) / s, (y + 0.5) / s) and not shape((x + dx + 0.5) / s, (y + dy + 0.5) / s) then
        self:put(x, y, c, a)
      end
    end
  end
end

-- Faceted solid: `facets` is a list of polygons; each is lit by how much its
-- centre faces light direction (lx, ly) away from the solid's centre.
function Buf:facets(facets, cx, cy, ramp, lx, ly)
  for _, pts in ipairs(facets) do
    local mx, my = 0, 0
    for i = 1, #pts, 2 do mx = mx + pts[i]; my = my + pts[i + 1] end
    mx, my = mx / (#pts / 2), my / (#pts / 2)
    local nx, ny = mx - cx, my - cy
    local l = math.sqrt(nx * nx + ny * ny)
    local t = l > 0 and (nx * lx + ny * ly) / l * 0.5 + 0.5 or 0.5
    self:fill(K.poly(pts), K.at(ramp, t))
  end
end

-- Jagged closed ellipse as a point list (for lightning rings and cracks).
function K.jagged_ellipse(cx, cy, rx, ry, steps, jitter, seed)
  local pts = {}
  for i = 0, steps do
    local a = i / steps * math.pi * 2
    local j = (i % steps == 0) and 0 or (K.noise(i * 1.7 + (seed or 0), 3.1) - 0.5) * 2 * jitter
    pts[#pts + 1] = cx + math.cos(a) * (rx + j)
    pts[#pts + 1] = cy + math.sin(a) * (ry + j * ry / rx)
  end
  return pts
end

-- Ordered-dither fade: true where a 4x4 Bayer threshold is under `amount`.
local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
function K.bayer(ix, iy, amount)
  return (BAYER[(iy % 4) * 4 + (ix % 4) + 1] + 0.5) / 16 < amount
end

-- Zigzag point list from a to b with `segments` jogs of up to `amp`.
function K.zigzag(ax, ay, bx, by, segments, amp, seed)
  local pts = {}
  local dx, dy = bx - ax, by - ay
  local l = math.sqrt(dx * dx + dy * dy)
  local px, py = -dy / l, dx / l
  for i = 0, segments do
    local t = i / segments
    local j = (i == 0 or i == segments) and 0 or (K.noise(i * 2.3 + (seed or 0), 1.7) - 0.5) * 2 * amp
    pts[#pts + 1] = ax + dx * t + px * j
    pts[#pts + 1] = ay + dy * t + py * j
  end
  return pts
end

-- Lightning along `pts`: a glow stroke into `glow_buf`, a coloured body into
-- `body_buf`, and a 1px white-hot core into `core_buf`.
function K.bolt(glow_buf, body_buf, core_buf, pts, ramp, width)
  width = width or 1.6
  glow_buf:fill(K.stroke(pts, width * 2.6), ramp[4], 0.45)
  body_buf:fill(K.stroke(pts, width), ramp[5])
  core_buf:path(pts, ramp[7] or ramp[#ramp])
end

-- Billowing cloud bank: discs shaded lighter toward their tops.
function K.cloud(buf, puffs, ramp)
  for _, p in ipairs(puffs) do
    buf:fill(K.disc(p[1], p[2], p[3]), function(x, y, ix, iy)
      return K.at(ramp, 0.75 - (y - p[2]) / p[3] * 0.5, ix, iy, true)
    end)
  end
end

-- Curse sigil: broken rune ring with tick marks, shared by every curse.
function K.curse_ring(buf, cx, cy, r, c, a)
  for k = 0, 7 do
    local a0 = k * math.pi / 4 + 0.12
    buf:fill(K.arc(cx, cy, r - 0.6, r + 0.6, a0, a0 + 0.5), c, a)
    local am = a0 + 0.66
    buf:line(cx + math.cos(am) * (r - 1.6), cy + math.sin(am) * (r - 1.6), cx + math.cos(am) * (r + 1.4), cy + math.sin(am) * (r + 1.4), c, a)
  end
end

-- Teardrop (blood, water) hanging from its point at (cx, cy - 2r).
function K.drop(cx, cy, r)
  return K.union(K.disc(cx, cy, r), K.poly({ cx - r * 0.85, cy - r * 0.45, cx, cy - r * 2.3, cx + r * 0.85, cy - r * 0.45 }))
end

-- Straight sword from pommel (x0, y0) to tip (x1, y1).
function K.sword(buf, x0, y0, x1, y1, blade_w, steel, gold, grip)
  local dx, dy = x1 - x0, y1 - y0
  local l = math.sqrt(dx * dx + dy * dy)
  local ux, uy = dx / l, dy / l
  local px, py = -uy, ux
  local gx, gy = x0 + ux * l * 0.22, y0 + uy * l * 0.22
  local bw = blade_w * 0.5
  local tipx, tipy = x1, y1
  local sx, sy = tipx - ux * bw * 2.2, tipy - uy * bw * 2.2
  buf:fill(K.poly({ gx + px * bw, gy + py * bw, sx + px * bw, sy + py * bw, tipx, tipy, sx - px * bw, sy - py * bw, gx - px * bw, gy - py * bw }),
    function(x, y)
      local side = (x - gx) * px + (y - gy) * py
      return side > 0 and steel[6] or steel[4]
    end)
  buf:line(gx + ux, gy + uy, sx, sy, steel[3])
  buf:fill(K.seg(x0 + ux * 1.2, y0 + uy * 1.2, gx, gy, 1.6), grip[3])
  buf:fill(K.seg(gx + px * 3.2, gy + py * 3.2, gx - px * 3.2, gy - py * 3.2, 1.5), gold[4])
  buf:fill(K.disc(x0, y0, 1.3), gold[4])
end

-- --- paints ------------------------------------------------------------------

-- Lit sphere: light from (lx, ly) on screen (default upper-left).
function K.sphere(cx, cy, r, ramp, lx, ly, dither)
  lx, ly = lx or -0.55, ly or -0.6
  local lz = math.sqrt(math.max(0, 1 - lx * lx - ly * ly))
  return function(x, y, ix, iy)
    local nx, ny = (x - cx) / r, (y - cy) / r
    local nz = math.sqrt(math.max(0, 1 - nx * nx - ny * ny))
    local t = clamp(nx * lx + ny * ly + nz * lz, 0, 1)
    return K.at(ramp, t, ix, iy, dither)
  end
end

-- Gradient from point a (t = 0) to b (t = 1).
function K.linear(ax, ay, bx, by, ramp, dither)
  local vx, vy = bx - ax, by - ay
  local l2 = vx * vx + vy * vy
  return function(x, y, ix, iy)
    return K.at(ramp, ((x - ax) * vx + (y - ay) * vy) / l2, ix, iy, dither)
  end
end

-- Radial gradient: t = 1 at the centre, 0 at radius r.
function K.radial(cx, cy, r, ramp, dither)
  return function(x, y, ix, iy)
    return K.at(ramp, 1 - math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / r, ix, iy, dither)
  end
end

-- Soft round glow composited onto `buf` (backdrop only).
function K.glow(buf, cx, cy, r, c, strength)
  strength = (strength or 0.5) * K.GLOW
  buf:fill(K.disc(cx, cy, r), function(x, y)
    local t = 1 - math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / r
    local c2 = K.hex(c)
    return { c2[1], c2[2], c2[3], math.floor(255 * strength * t * t + 0.5) }
  end)
end

-- --- standard parts ----------------------------------------------------------

-- Smooth value noise in [0, 1].
local function hash(ix, iy)
  local h = (ix * 374761393 + iy * 668265263) % 2147483647
  h = (h ~ (h >> 13)) * 1274126177 % 2147483647
  return (h % 10007) / 10006
end

function K.noise(x, y)
  local ix, iy = math.floor(x), math.floor(y)
  local fx, fy = x - ix, y - iy
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local a = hash(ix, iy) + (hash(ix + 1, iy) - hash(ix, iy)) * fx
  local b = hash(ix, iy + 1) + (hash(ix + 1, iy + 1) - hash(ix, iy + 1)) * fx
  return a + (b - a) * fy
end

-- Full-bleed square backdrop: a murky cloud of the spell's colour lit from
-- (cx, cy), vignetted to near-black corners, inside a bevelled frame.
function K.backdrop(buf, ramp, cx, cy)
  cx, cy = cx or 16, cy or 14
  local bg = { "#040406", ramp[1], ramp[2], ramp[3] }
  buf:fill(function() return true end, function(x, y, ix, iy)
    local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / 21
    local n = K.noise(x * 0.3, y * 0.3) * 0.65 + K.noise(x * 0.8 + 9, y * 0.8 + 4) * 0.35
    return K.at(bg, (1 - d) * 0.8 + (n - 0.5) * 0.45, ix, iy, true)
  end)
  local last = K.N - 1
  for i = 0, last do
    buf:put(i, 0, "#020203"); buf:put(i, last, "#020203"); buf:put(0, i, "#020203"); buf:put(last, i, "#020203")
    if i > 0 and i < last then
      buf:put(i, 1, ramp[3], 0.55); buf:put(1, i, ramp[3], 0.4)
      buf:put(i, last - 1, "#000000", 0.6); buf:put(last - 1, i, "#000000", 0.6)
    end
  end
end

function K.layers()
  return { bg = K.buffer(), art = K.buffer(), fx = K.buffer(), outline_colour = "#06060a" }
end

-- Writes the four layers to `path` as a .aseprite file.
function K.save(L, path)
  local spr = Sprite(K.N, K.N, ColorMode.RGB)
  local list = {
    { "backdrop", L.bg },
    { "outline", L.art:outline(L.outline_colour, L.outline_diagonal) },
    { "art", L.art },
    { "fx", L.fx },
  }
  for i, entry in ipairs(list) do
    local layer = i == 1 and spr.layers[1] or spr:newLayer()
    layer.name = entry[1]
    local img = Image(K.N, K.N, ColorMode.RGB)
    for k, c in pairs(entry[2].px) do
      img:drawPixel(k % K.N, k // K.N, app.pixelColor.rgba(c[1], c[2], c[3], c[4]))
    end
    spr:newCel(layer, 1, img, Point(0, 0))
  end
  spr:saveAs(path)
  spr:close()
end

-- Flattens a .aseprite file and writes it as a PNG at integer `scale`.
function K.export(src, dst, scale)
  local spr = app.open(src)
  local flat = Image(spr.spec)
  flat:drawSprite(spr, 1)
  local w, h = spr.width, spr.height
  local big = Image(w * scale, h * scale, ColorMode.RGB)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local p = flat:getPixel(x, y)
      if app.pixelColor.rgbaA(p) > 0 then
        for yy = 0, scale - 1 do
          for xx = 0, scale - 1 do big:drawPixel(x * scale + xx, y * scale + yy, p) end
        end
      end
    end
  end
  big:saveAs(dst)
  spr:close()
  return flat
end

-- Coin seen face-on with a milled edge showing below: raised rim, recessed
-- field, and `emblem` (a shape) struck raised in the middle. No backdrop.
function K.coin(L, ramp, emblem)
  local cx, cy, r = 16, 15, 13
  local field = K.disc(cx, cy, r - 2.6)
  L.art:fill(K.disc(cx, cy + 1.6, r), function(x, y, ix) return ix % 2 == 0 and ramp[2] or ramp[3] end)
  L.art:fill(K.disc(cx, cy, r), K.linear(cx - 9, cy - 9, cx + 9, cy + 9, { ramp[6], ramp[5], ramp[4], ramp[3] }, false))
  L.art:fill(field, K.linear(cx - 8, cy - 8, cx + 8, cy + 8, { ramp[3], ramp[4], ramp[4], ramp[5] }, false))
  L.art:rim(field, ramp[2], -1, -1)
  L.art:rim(field, ramp[6], 1, 1)
  if emblem then
    L.art:fill(emblem, K.linear(cx - 6, cy - 6, cx + 6, cy + 6, { ramp[7], ramp[6], ramp[5] }, false))
    L.art:rim(emblem, ramp[2], 1, 1)
    L.art:rim(emblem, ramp[7], -1, -1)
  end
  L.outline_colour = ramp[1]
  L.fx:sparkle(8.5, 7.5, 1, ramp[7], ramp[6])
end

return K
