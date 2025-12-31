-- Spriter loader

local base = (...):match("(.+)%.[^%.]+$")
local util = require(base .. ".util")

---@class SpriterFile
---@field id integer
---@field name string
---@field width integer
---@field height integer
---@field pivot_x number
---@field pivot_y number

---@class SpriterFolder
---@field id integer
---@field name string
---@field files table<integer, SpriterFile>

---@class SpriterTimelineKey
---@field time number
---@field spin integer|nil
---@field object table

---@class SpriterTimeline
---@field id integer
---@field name string
---@field object_type string|nil
---@field keys SpriterTimelineKey[]

---@class SpriterAnimation
---@field id integer
---@field name string
---@field length number
---@field looping boolean
---@field mainline table[]
---@field timelines table<integer, SpriterTimeline>

---@class SpriterEntity
---@field id integer
---@field name string
---@field animations SpriterAnimation[]
---@field obj_info table|nil

---@class SpriterModel
---@field folders table<integer, SpriterFolder>
---@field entities table<integer, SpriterEntity>

local loader = {}

---Load a Spriter model from data table
---@param data table @Lua table with Spriter data
---@param basePath string|nil @Optional base path for assets
---@return table model
function loader.load(data, basePath)
  local model = {
    folders = {},
    entities = {},
    basePath = basePath,
  }

  assert(type(data) == "table", "lua-spriter.loader: expected Lua table")

  -- Folders / files
  for _, f in ipairs(data.folder or {}) do
    local folder = { id = f.id, name = f.name, files = {} }
    for _, file in ipairs(f.file or {}) do
      local fileId = file.id
      folder.files[fileId] = {
        id = fileId,
        name = file.name,
        width = file.width or 0,
        height = file.height or 0,
        pivot_x = file.pivot_x or 0,
        pivot_y = file.pivot_y or 0,
      }
    end
    model.folders[folder.id] = folder
  end

  -- Entities / animations
  for _, ent in ipairs(data.entity or {}) do
    local entity = { id = ent.id, name = ent.name, animations = {}, obj_info = ent.obj_info }
    for _, anim in ipairs(ent.animation or {}) do
      local a = {
        id = anim.id,
        name = anim.name,
        length = tonumber(anim.length) or 0,
        looping = (anim.looping ~= "false"),
        mainline = (anim.mainline and anim.mainline.key) or {},
        timelines = {},
        soundline = anim.soundline
      }
      -- sort mainline by time
      table.sort(a.mainline, function(x, y) return (tonumber(x.time) or 0) < (tonumber(y.time) or 0) end)

      -- normalize mainline refs
      for _, mk in ipairs(a.mainline) do
        mk.time = tonumber(mk.time) or mk.time
        if mk.bone_ref then
          for _, br in ipairs(mk.bone_ref) do
            if br.key ~= nil then br.key = (tonumber(br.key) or 0) + 1 end
            if br.timeline ~= nil then br.timeline = tonumber(br.timeline) or br.timeline end
          end
        end
        if mk.object_ref then
          for _, orf in ipairs(mk.object_ref) do
            orf.z_index = tonumber(orf.z_index) or 0
            if orf.key ~= nil then orf.key = (tonumber(orf.key) or 0) + 1 end
            if orf.timeline ~= nil then orf.timeline = tonumber(orf.timeline) or orf.timeline end
          end
        end
      end

      for _, tl in ipairs(anim.timeline or {}) do
        local tline = {
          id = tonumber(tl.id) or tl.id,
          name = tl.name,
          object_type = tl.object_type,
          keys = tl.key or {}
        }
        table.sort(tline.keys, function(x, y) return (tonumber(x.time) or 0) < (tonumber(y.time) or 0) end)
        -- normalize timeline keys
        for _, k in ipairs(tline.keys) do
          k.time = tonumber(k.time) or k.time
          k.spin = (k.spin ~= nil) and (tonumber(k.spin) or k.spin) or k.spin
        end
        a.timelines[tline.id] = tline
      end
      table.insert(entity.animations, a)
    end
    table.insert(model.entities, entity)
  end

  return model
end

return loader
