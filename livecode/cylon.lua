---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global


local pb = require("pixelbuffer")
local plugins = require("pixelplugins")
local cs = require("colorspace")
local simplex = require("simplex")
local numleds = 144

local background = pb.new(numleds)
local dot_buf = pb.new(numleds)



function init()
  led.brightness(1)
  -- led.brightness(255)
  return true
end


function alpha_fade(buf, fade)
  return buf:map(function(x, i, c)
    return c.r, c.g, c.b, c.a * fade
   end)
end


local dot_pos_prev = numleds/2
function trail_dot(buf, col, speed,  fade, t )
  buf:apply_effect(plugins.conv.blur(2, 2.0))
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
  local dot_color = {r=0.35, g=0.0, b=1, a=1}
  local dot_speed = 0.2
  local dot_fade = 0.90


  -- dot_buf:clear(bg_color)
  trail_dot(dot_buf, dot_color, dot_speed, dot_fade, time)


  background
    :clear(bg_color)
    :blend("over")(dot_buf)

  led.send(background)
  print(background:to_ansi_rgb())
end

