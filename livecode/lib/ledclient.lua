-- ledclient.lua
local losc = require("losc")
local plugin = require("losc.plugins.udp-socket")

local ledclient = {}

function ledclient.init(remoteaddr, remoteport)
  local self = {}

  self.remoteaddr = remoteaddr
  self.remoteport = math.floor(tonumber(remoteport))

  if not self.remoteaddr or not self.remoteport then
    error("ERROR: ledclient.init(): need address and port")
  end

  local udp = plugin.new({sendAddr=self.remoteaddr, sendPort=self.remoteport})
  self.osc = losc.new({plugin=udp})

  self.gamma = 1

  print(string.format("ledclient: addr=%s, port=%s", self.remoteaddr, self.remoteport))

  -- Pack a PixelBuffer into RGB bytes for the LED strip
  function self.pack(pixelbuffer)
    local gamma = self.gamma
    local parts = {}
    for i = 1, pixelbuffer.size do
      local c = pixelbuffer.buffer[i]
      local r = math.floor(math.max(0, math.min(1, c[1])) ^ gamma * 255 + 0.5)
      local g = math.floor(math.max(0, math.min(1, c[2])) ^ gamma * 255 + 0.5)
      local b = math.floor(math.max(0, math.min(1, c[3])) ^ gamma * 255 + 0.5)
      parts[i] = string.char(r, g, b)
    end
    return table.concat(parts)
  end

  -- Send a PixelBuffer to the LED strip
  function self.send(pixelbuffer)
    local packed = self.pack(pixelbuffer)
    self.osc:send({
      address = "/leds",
      types = "b",
      packed
    })
  end

  -- Set brightness (0-255)
  function self.brightness(val)
    self.osc:send({
      address = "/brightness",
      types = "i",
      math.floor(val)
    })
  end

  return self
end

return ledclient
