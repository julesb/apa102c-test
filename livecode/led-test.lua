---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global


local pb = require("pixelbuffer")
local plugins = require("pixelplugins")
local cs = require("colorspace")
local simplex = require("simplex")
local numleds = 144

local background = pb.new(numleds)
local dot_buf = pb.new(numleds)
local wave_buf = pb.new(bufsize)



function init()
  led.brightness(255)
  return true
end


function alpha_fade(buf, fade)
  return buf:map(function(x, i, c)
    return c.r, c.g, c.b, c.a * fade
   end)
end


local dot_pos_prev = numleds/2
function trail_dot(buf, col, speed,  fade, t )
  buf:apply_effect(plugins.conv.blur(2, 1.0))
  alpha_fade(buf, fade)
  local pos = math.floor(numleds/2 + simplex.noise3d(t*speed, 23.1, 83.1) * numleds / 2)
  local imin = math.min(pos, dot_pos_prev)
  local imax = math.max(pos, dot_pos_prev)
  for i = imin, imax do buf:set_pixel_idx(i, col) end
  dot_pos_prev = pos
  return buf
end



function animate(time)
  local bg_color = {r=0, g=0, b=0.0, a=1}
  local wave_color = {r=0.05, g=0.01, b=0.3, a=0.6}
  local wave_speed = 0.03
  local dot_color = {r=0.1, g=1.0, b=0, a=1}
  local dot_speed = 0.1
  local dot_fade = 0.97

  local wave_phase = 30 * simplex.noise3d(time*wave_speed, 3.1, 8.1)

  wave_buf
    :apply_effect(plugins.gen.square(wave_color, 25, 0.5, wave_phase))
    :map(function(_, _, c)
      if c.r == 0 and c.g == 0 and c.b == 0 then
        return 0, 0, 0, 0
      end
      return c.r, c.g, c.b, c.a
    end)

  local edges = wave_buf:clone()
    :apply_effect(plugins.conv.edge())
    :flatten(0.5)
    :blend("min")(wave_buf)
    -- :map(function(_, _, c) return 1-c.r, 1-c.g, 1-c.b, c.a end)
    :tint({r=0, g=0.25, b=0.5, a=1}, 1.0)


  dot_buf = trail_dot(dot_buf, dot_color, dot_speed, dot_fade, time)


  background:clear(bg_color)

  -- if math.random() < 0.9 then
  --   local pos = math.random() * 2 - 1
  --   local hue = math.random()
  --   local col = cs.hsv_to_rgb({h=hue, s=1, v=1})
  --   col.a = 1
  --   background:set_pixel(pos, col)
  -- end


  background
    :apply_effect(plugins.conv.blur(2, 1.0))
    -- :clear(bg_color)
    :blend("over")(dot_buf)
    -- :saturate(0.2)
    :blend("over")(wave_buf)
    :blend("normal")(edges)

  led.send(background)
  print(background:to_ansi_rgb())
end

