---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global


local pb = require("pixelbuffer")
local plugins = require("pixelplugins")
local cs = require("colorspace")
local simplex = require("simplex")
local numleds = 144

local background = pb.new(numleds)
local hue = 0.0


function init()
  led.brightness(1)
  return true
end


function animate(time)
  hue = (10 * simplex.noise2d(time*0.001, 54.1245)) % 1
  local bg_color = cs.hsv_to_rgb({h=hue, s=1, v=1})
  bg_color.a = 1
  background:clear(bg_color)

  led.send(background)
  print(background:to_ansi_rgb())
end

