-- Lua Spriter

local base = ...
local loader = require(base .. ".loader")
local Player = require(base .. ".player")
local pose = require(base .. ".pose")
local util = require(base .. ".util")

local M = {}

---Load a Spriter model
---@param source table|string @Lua table with Spriter data OR module path string
---@return table model
function M.load(source)
  local data = source
  local basePath

  -- If source is a string, treat it as a module path
  if type(source) == "string" then
    data = require(source)
    -- Extract directory from module path
    basePath = source:gsub("%.", "/"):match("(.*/)")
  end

  local model = loader.load(data, basePath)
  return model
end

---@param model table
---@param entity string @Entity name
---@param rendererModule string|table|nil @Optional: Renderer module name or module
---@return table
function M.newPlayer(model, entity, rendererModule)
  local player = Player.new(model, entity)

  if rendererModule then
    if type(rendererModule) == "string" then
      local ok, module = pcall(require, base .. "." .. rendererModule)
      if ok then
        player:addRenderer(module)
      end
    else
      player:addRenderer(rendererModule)
    end
  end

  return player
end

M.loader = loader
M.Player = Player
M.pose = pose
M.util = util

return M
