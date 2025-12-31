-- Spriter player

local base = (...):match("(.+)%.[^%.]+$")
local pose = require(base .. ".pose")
local util = require(base .. ".util")

---@class SpriterPlayer
---@field model table
---@field entity table
---@field anim table
---@field time number
---@field renderer table|nil
---@field mirrored boolean
local Player = {}

-- Custom __index to forward unknown methods to renderer
local function playerIndex(self, key)
  -- First check if it's a Player method
  local playerMethod = Player[key]
  if playerMethod then
    return playerMethod
  end

  -- Then check if renderer has this method
  if self.renderer and type(self.renderer[key]) == "function" then
    return function(_, ...)
      return self.renderer[key](self.renderer, ...)
    end
  end

  return nil
end

Player.__index = playerIndex

---@param model table
---@param entityName string
---@return SpriterPlayer
function Player.new(model, entityName)
  local entity = util.findByName(model.entities, entityName)
  assert(entity, "lua-spriter.player: entity not found: " .. tostring(entityName))
  return setmetatable({ model = model, entity = entity, anim = entity.animations[1], time = 0, renderer = nil, mirrored = false }, Player)
end

---@param name string
function Player:setAnimation(name)
  local anim = util.findByName(self.entity.animations, name)
  assert(anim, "lua-spriter.player: animation not found: " .. tostring(name))
  self.anim = anim
  self.time = 0
end

---@param dt number @delta time in seconds
function Player:update(dt)
  local length = self.anim.length or 0
  if length <= 0 then return end
  self.time = self.time + dt * 1000
  if self.anim.looping then
    self.time = self.time % length
  else
    self.time = util.clamp(self.time, 0, length)
  end
end

---@param t number
function Player:setTime(t)
  local length = (self.anim and self.anim.length) or 0
  local looping = (self.anim and self.anim.looping) or false
  local time = t or 0
  if looping and length > 0 then
    time = time % length
    if time < 0 then time = time + length end
  else
    time = util.clamp(time, 0, length)
  end
  self.time = time
end


---Mirror the character horizontally
---@param mirror boolean
function Player:setMirror(mirror)
  self.mirrored = mirror
end

---@return table sprites, table bones
function Player:getObjects()
  local sprites, bones = pose.sample(self.model, self.entity, self.anim, self.time)

  -- Apply mirroring transformation if enabled
  if self.mirrored and sprites then
    for i = 1, #sprites do
      local s = sprites[i]
      -- Negate X position to mirror horizontally
      s.x = -(s.x or 0)
      -- Negate scaleX to flip texture horizontally
      s.sx = -(s.sx or 1)
      -- Mirror the angle
      s.a = -(s.a or 0)
    end
  end

  return sprites, bones
end

---Add a renderer to this player
---@param rendererModule table @Renderer module with newRenderer function
function Player:addRenderer(rendererModule)
  assert(
    type(rendererModule) == "table" and type(rendererModule.newRenderer) == "function",
    "lua-spriter.player: renderer must implement a newRenderer function"
  )
  self.renderer = rendererModule.newRenderer(self)
end

return Player
