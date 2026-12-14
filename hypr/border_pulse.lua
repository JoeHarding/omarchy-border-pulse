-- Theme-agnostic animated active window border styles.
-- Reads toggle state from ~/.local/state/omarchy/toggles/border-pulse
-- and colors from ~/.local/state/omarchy/current/theme/colors.toml on every reload.

local home = os.getenv("HOME") or ""
local state_home = os.getenv("XDG_STATE_HOME")
if not state_home or state_home == "" then
  state_home = home .. "/.local/state"
end

local state_path = state_home .. "/omarchy/toggles/border-pulse"
local colors_path = state_home .. "/omarchy/current/theme/colors.toml"

local function read_kv(path)
  local result = {}
  local file = io.open(path, "r")
  if not file then
    return result
  end
  for line in file:lines() do
    local k, v = line:match('^%s*([%w_]+)%s*=%s*"([^"]+)"')
    if not k then
      k, v = line:match('^%s*([%w_]+)%s*=%s*([^#%s]+)')
    end
    if k and v then
      result[k] = v
    end
  end
  file:close()
  return result
end

local function clamp(n, lo, hi)
  if n < lo then
    return lo
  elseif n > hi then
    return hi
  end
  return n
end

local function parse_hex(hex)
  if type(hex) ~= "string" then
    return nil
  end
  local clean = hex:gsub("^#", "")
  if #clean ~= 6 then
    return nil
  end
  local r = tonumber(clean:sub(1, 2), 16)
  local g = tonumber(clean:sub(3, 4), 16)
  local b = tonumber(clean:sub(5, 6), 16)
  if not r or not g or not b then
    return nil
  end
  return { r = r, g = g, b = b }
end

local function mix(a, b, t)
  return {
    r = math.floor(clamp(a.r + (b.r - a.r) * t + 0.5, 0, 255)),
    g = math.floor(clamp(a.g + (b.g - a.g) * t + 0.5, 0, 255)),
    b = math.floor(clamp(a.b + (b.b - a.b) * t + 0.5, 0, 255)),
  }
end

local function rgba(c, alpha)
  return string.format("rgba(%02x%02x%02x%02x)", c.r, c.g, c.b, clamp(alpha, 0, 255))
end

local function color_dist(a, b)
  local dr = a.r - b.r
  local dg = a.g - b.g
  local db = a.b - b.b
  return math.sqrt(dr * dr + dg * dg + db * db)
end

local function pick_secondary(palette, accent)
  local candidates = { "cyan", "green", "magenta", "blue", "yellow", "orange" }
  local best_color = nil
  local best_dist = -1

  for _, key in ipairs(candidates) do
    local c = parse_hex(palette[key])
    if c then
      local d = color_dist(c, accent)
      if d >= 65 then
        return c
      end
      if d > best_dist then
        best_dist = d
        best_color = c
      end
    end
  end

  return best_color or mix(accent, { r = 255, g = 255, b = 255 }, 0.35)
end

local state = read_kv(state_path)
local is_enabled = (state.enabled == "1" or state.enabled == "true") and state.style ~= "off"

if not is_enabled then
  -- Keep angle animations enabled in "once" mode even while off so every newly
  -- mapped window registers Hyprland's loop end-callback on borderangle,
  -- shadowangle, and glowangle (Hyprland only attaches it in onWindowMap when
  -- enabled=true). "once" stops immediately with zero continuous repaints.
  hl.animation({ leaf = "borderangle", enabled = true, speed = 1, bezier = "linear", style = "once" })
  hl.animation({ leaf = "shadowangle", enabled = true, speed = 1, bezier = "linear", style = "once" })
  hl.animation({ leaf = "glowangle", enabled = true, speed = 1, bezier = "linear", style = "once" })
  return
end

local style = state.style or "pulse"

local palette = read_kv(colors_path)
local is_light = palette.mode == "light"
local accent = parse_hex(palette.hyprland_active_border)
  or parse_hex(palette.accent)
  or { r = 0x7f, g = 0xbb, b = 0xb3 }
local bg = parse_hex(palette.background)
  or (is_light and { r = 0xef, g = 0xf1, b = 0xf5 } or { r = 0x2d, g = 0x35, b = 0x3b })

local white = { r = 255, g = 255, b = 255 }
local black = { r = 0, g = 0, b = 0 }

local crest = is_light and mix(accent, black, 0.22) or mix(accent, white, 0.42)
local mid = mix(accent, bg, 0.32)
local dim = mix(accent, bg, 0.65)

local active_border
local loop_speed = nil
local shadow_cfg = { enabled = false }
local glow_cfg = { enabled = false }
local sync_shadow_angle = false
local sync_glow_angle = false

if style == "pulse" then
  active_border = {
    colors = {
      rgba(crest, 0xff),
      rgba(accent, 0xf2),
      rgba(mid, 0xaa),
      rgba(dim, 0x55),
      rgba(dim, 0x44),
      rgba(dim, 0x55),
    },
    angle = 45,
  }
  loop_speed = 75
elseif style == "halo" then
  active_border = {
    colors = {
      rgba(crest, 0xff),
      rgba(accent, 0xf2),
      rgba(mid, 0xaa),
      rgba(dim, 0x55),
      rgba(dim, 0x44),
      rgba(dim, 0x55),
    },
    angle = 45,
  }
  loop_speed = 75
  shadow_cfg = {
    enabled = true,
    range = 16,
    render_power = 3,
    color = rgba(accent, is_light and 0x55 or 0x7a),
    color_inactive = "rgba(00000000)",
  }
elseif style == "orbit" then
  active_border = {
    colors = {
      rgba(dim, 0x40),
      rgba(dim, 0x40),
      rgba(dim, 0x48),
      rgba(accent, 0xd8),
      rgba(crest, 0xff),
      rgba(accent, 0xd8),
      rgba(dim, 0x48),
      rgba(dim, 0x40),
      rgba(dim, 0x40),
    },
    angle = 45,
  }
  loop_speed = 55
elseif style == "neon-orbit" then
  local shadow_hi = is_light and 0x78 or 0xb0
  local shadow_mid = is_light and 0x38 or 0x58
  local glow_hi = is_light and 0x3c or 0x60
  local glow_mid = is_light and 0x18 or 0x2c
  active_border = {
    colors = {
      rgba(dim, 0x38),
      rgba(dim, 0x38),
      rgba(dim, 0x48),
      rgba(accent, 0xe0),
      rgba(crest, 0xff),
      rgba(accent, 0xe0),
      rgba(dim, 0x48),
      rgba(dim, 0x38),
      rgba(dim, 0x38),
    },
    angle = 45,
  }
  loop_speed = 55
  shadow_cfg = {
    enabled = true,
    range = 22,
    render_power = 3,
    color = {
      colors = {
        "rgba(00000000)",
        "rgba(00000000)",
        rgba(dim, 0x10),
        rgba(accent, shadow_mid),
        rgba(crest, shadow_hi),
        rgba(accent, shadow_mid),
        rgba(dim, 0x10),
        "rgba(00000000)",
        "rgba(00000000)",
      },
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  glow_cfg = {
    enabled = true,
    range = 9,
    render_power = 3,
    color = {
      colors = {
        "rgba(00000000)",
        "rgba(00000000)",
        "rgba(00000000)",
        rgba(accent, glow_mid),
        rgba(crest, glow_hi),
        rgba(accent, glow_mid),
        "rgba(00000000)",
        "rgba(00000000)",
        "rgba(00000000)",
      },
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  sync_shadow_angle = true
  sync_glow_angle = true
elseif style == "drift" then
  local secondary = pick_secondary(palette, accent)
  local dim_sec = mix(secondary, bg, 0.65)
  active_border = {
    colors = {
      rgba(crest, 0xff),
      rgba(accent, 0xe0),
      rgba(dim, 0x38),
      rgba(dim_sec, 0x38),
      rgba(secondary, 0xe0),
      rgba(secondary, 0xff),
    },
    angle = 45,
  }
  loop_speed = 80
elseif style == "neon-drift" then
  local secondary = pick_secondary(palette, accent)
  local sec_crest = is_light and mix(secondary, black, 0.18) or mix(secondary, white, 0.32)
  local dim_sec = mix(secondary, bg, 0.65)
  local shadow_hi = is_light and 0x6c or 0x9c
  local glow_hi = is_light and 0x34 or 0x54
  active_border = {
    colors = {
      rgba(crest, 0xff),
      rgba(accent, 0xe6),
      rgba(dim, 0x38),
      rgba(dim_sec, 0x38),
      rgba(secondary, 0xe6),
      rgba(sec_crest, 0xff),
    },
    angle = 45,
  }
  loop_speed = 80
  shadow_cfg = {
    enabled = true,
    range = 22,
    render_power = 3,
    color = {
      colors = {
        rgba(crest, shadow_hi),
        rgba(accent, math.floor(shadow_hi * 0.65)),
        "rgba(00000000)",
        "rgba(00000000)",
        rgba(secondary, math.floor(shadow_hi * 0.65)),
        rgba(sec_crest, shadow_hi),
      },
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  glow_cfg = {
    enabled = true,
    range = 9,
    render_power = 3,
    color = {
      colors = {
        rgba(crest, glow_hi),
        rgba(accent, math.floor(glow_hi * 0.55)),
        "rgba(00000000)",
        "rgba(00000000)",
        rgba(secondary, math.floor(glow_hi * 0.55)),
        rgba(sec_crest, glow_hi),
      },
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  sync_shadow_angle = true
  sync_glow_angle = true
elseif style == "rainbow" then
  local rgb_stops = {
    { r = 0xff, g = 0x5e, b = 0x7e },
    { r = 0xff, g = 0xb3, b = 0x47 },
    { r = 0xf7, g = 0xf0, b = 0x6d },
    { r = 0x52, g = 0xf2, b = 0x9e },
    { r = 0x43, g = 0xd9, b = 0xf7 },
    { r = 0x7f, g = 0x8c, b = 0xff },
    { r = 0xe8, g = 0x6c, b = 0xf7 },
    { r = 0xff, g = 0x5e, b = 0x7e },
  }
  local border_cols = {}
  local shadow_cols = {}
  local glow_cols = {}
  local shadow_alpha = is_light and 0x58 or 0x82
  local glow_alpha = is_light and 0x2a or 0x42
  for _, c in ipairs(rgb_stops) do
    table.insert(border_cols, rgba(c, 0xf2))
    table.insert(shadow_cols, rgba(c, shadow_alpha))
    table.insert(glow_cols, rgba(c, glow_alpha))
  end

  active_border = {
    colors = border_cols,
    angle = 45,
  }
  loop_speed = 85
  shadow_cfg = {
    enabled = true,
    range = 20,
    render_power = 3,
    color = {
      colors = shadow_cols,
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  glow_cfg = {
    enabled = true,
    range = 8,
    render_power = 3,
    color = {
      colors = glow_cols,
      angle = 45,
    },
    color_inactive = "rgba(00000000)",
  }
  sync_shadow_angle = true
  sync_glow_angle = true
elseif style == "solid" then
  active_border = rgba(accent, 0xff)
  loop_speed = nil
else
  -- Unknown style falls back to pulse.
  active_border = {
    colors = {
      rgba(crest, 0xff),
      rgba(accent, 0xf2),
      rgba(mid, 0xaa),
      rgba(dim, 0x55),
      rgba(dim, 0x44),
      rgba(dim, 0x55),
    },
    angle = 45,
  }
  loop_speed = 75
end

hl.config({
  general = {
    border_size = 3,
    col = {
      active_border = active_border,
    },
  },

  group = {
    col = {
      border_active = active_border,
    },
  },

  decoration = {
    shadow = shadow_cfg,
    glow = glow_cfg,
  },
})

hl.animation({
  leaf = "borderangle",
  enabled = true,
  speed = loop_speed or 1,
  bezier = "linear",
  style = loop_speed and "loop" or "once",
})

hl.animation({
  leaf = "shadowangle",
  enabled = true,
  speed = (sync_shadow_angle and loop_speed) or 1,
  bezier = "linear",
  style = (sync_shadow_angle and loop_speed) and "loop" or "once",
})

hl.animation({
  leaf = "glowangle",
  enabled = true,
  speed = (sync_glow_angle and loop_speed) or 1,
  bezier = "linear",
  style = (sync_glow_angle and loop_speed) and "loop" or "once",
})
