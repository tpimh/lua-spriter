-- Spriter pose sampler

local base = (...):match("(.+)%.[^%.]+$")
local util = require(base .. ".util")

---@class SpriterTransform
---@field x number
---@field y number
---@field a number @angle in degrees
---@field sx number
---@field sy number
---@field alpha number

local pose = {}

---@param tl table
---@param time number
---@param length number
---@param looping boolean
---@return SpriterTransform, table @transform, meta (folder,file,pivot_x,pivot_y)
local function sampleTimeline(tl, time, length, looping)
  local keys = tl.keys or {}
  local i, j, t = util.findKeyPair(keys, time, length, looping)
  local k1 = keys[i] or { object = {} }
  local k2 = keys[j] or k1
  -- Support both sprite keys (`object`) and bone keys (`bone`)
  local kobj1 = k1.object or k1.bone or {}
  local kobj2 = k2.object or k2.bone or {}
  local spin = k1.spin
  local x = util.lerp(kobj1.x or 0, kobj2.x or 0, t)
  local y = util.lerp(kobj1.y or 0, kobj2.y or 0, t)
  local a = util.lerpAngleDeg(kobj1.angle or 0, kobj2.angle or 0, spin, t)
  local sx = util.lerp(kobj1.scale_x or 1, kobj2.scale_x or 1, t)
  local sy = util.lerp(kobj1.scale_y or 1, kobj2.scale_y or 1, t)
  local alpha = util.lerp(kobj1.a or 1, kobj2.a or 1, t)
  -- Meta only from object (sprite) keys
  local o1 = k1.object or {}
  local o2 = k2.object or {}
  local meta = {
    folder = o1.folder or o2.folder,
    file = o1.file or o2.file,
    pivot_x = (o1.pivot_x ~= nil) and o1.pivot_x or o2.pivot_x,
    pivot_y = (o1.pivot_y ~= nil) and o1.pivot_y or o2.pivot_y,
  }
  return { x = x, y = y, a = a, sx = sx, sy = sy, alpha = alpha }, meta
end

---@param parent SpriterTransform|nil
---@param child SpriterTransform
---@param scalePos boolean|nil
---@return SpriterTransform
local function compose(parent, child, scalePos)
  if not parent then
    return {
      x = child.x or 0,
      y = child.y or 0,
      a = child.a or 0,
      sx = child.sx or 1,
      sy = child.sy or 1,
      alpha = child.alpha or 1
    }
  end
  local pa = parent.a or 0
  local rad = math.rad(pa)
  local cosA, sinA = math.cos(rad), math.sin(rad)
  local px, py = (child.x or 0), (child.y or 0)
  if scalePos ~= false then
    px = px * (parent.sx or 1)
    py = py * (parent.sy or 1)
  end
  local rx = px
  local ry = py
  local x = (parent.x or 0) + rx * cosA - ry * sinA
  local y = (parent.y or 0) + rx * sinA + ry * cosA
  local a = pa + (child.a or 0)
  local sx = (parent.sx or 1) * (child.sx or 1)
  local sy = (parent.sy or 1) * (child.sy or 1)
  local alpha = (parent.alpha or 1) * (child.alpha or 1)
  return { x = x, y = y, a = a, sx = sx, sy = sy, alpha = alpha }
end

---@param model table
---@param entity table
---@param anim table
---@param time number
---@return table sprites, table bones
function pose.sample(model, entity, anim, time)
  local sprites = {}
  local bones = {}

  local length = anim.length or 0
  local looping = anim.looping ~= false

  -- Current and next mainline keys determine parenting and interpolation span
  local mainKeys = anim.mainline or {}
  local curIdx, nextIdx, _ = util.findKeyPair(mainKeys, time, length, looping)
  curIdx = curIdx or 1
  nextIdx = nextIdx or curIdx
  local curKey = mainKeys[curIdx] or {}
  local nextKey = mainKeys[nextIdx] or curKey
  local curTime = curKey.time or 0
  local nextTime = nextKey.time or curTime
  local span
  if looping and curIdx == #mainKeys and nextIdx == 1 and length and length > 0 then
    span = (length - curTime) + nextTime
  else
    span = nextTime - curTime
  end
  local tOff
  if looping and curIdx == #mainKeys and nextIdx == 1 and length and length > 0 and time < curTime then
    tOff = time + (length - curTime)
  else
    tOff = time - curTime
  end
  local tNorm = (span ~= 0) and util.clamp(tOff / span, 0, 1) or 0

  local boneRefs = curKey.bone_ref or {}
  local nextBoneRefs = nextKey.bone_ref or {}
  local objRefs = curKey.object_ref or {}
  local nextObjRefs = nextKey.object_ref or {}

  -- Build map: bone_ref id -> ref and precompute local transforms using mainline-referenced timeline keys
  local boneRefById = {}
  local localByBoneId = {}
  for i, br in ipairs(boneRefs) do
    boneRefById[br.id] = br
    local tl = anim.timelines[br.timeline]
    if tl then
      local tform = select(1, sampleTimeline(tl, time, length, looping))
      localByBoneId[br.id] = tform
    else
      localByBoneId[br.id] = { x = 0, y = 0, a = 0, sx = 1, sy = 1, alpha = 1 }
    end
  end

  -- Cache computed world transforms by bone_ref id
  local worldByBoneId = {}

  local function worldForBoneId(bid)
    if worldByBoneId[bid] then return worldByBoneId[bid] end
    local br = boneRefById[bid]
    if not br then return nil end
    local localT = localByBoneId[bid] or { x = 0, y = 0, a = 0, sx = 1, sy = 1, alpha = 1 }
    local parentWorld = nil
    if br.parent ~= nil then
      parentWorld = worldForBoneId(br.parent)
    end
    local w = compose(parentWorld, localT, true)
    worldByBoneId[bid] = w
    table.insert(bones, { id = bid, t = w, parent = br.parent })
    return w
  end

  -- Ensure all bones computed
  for _, br in ipairs(boneRefs) do
    worldForBoneId(br.id)
  end

  -- Objects (sprites), ordered by z_index; sample between mainline-referenced timeline keys
  for i, orf in ipairs(objRefs) do
    local tl = anim.timelines[orf.timeline]
    if tl then
      local localT, metaO = sampleTimeline(tl, time, length, looping)
      local parentWorld = nil
      if orf.parent ~= nil then parentWorld = worldForBoneId(orf.parent) end
      local worldT = compose(parentWorld, localT, true)

      local o1 = metaO or {}
      local folder = o1.folder
      local file = o1.file
      local fileMeta = nil
      if folder ~= nil and file ~= nil then
        local fld = model.folders[folder]
        fileMeta = fld and fld.files[file] or nil
      end

      local pivot_x = o1.pivot_x
      local pivot_y = o1.pivot_y
      if (pivot_x == nil or pivot_y == nil) and fileMeta then
        pivot_x = fileMeta.pivot_x
        pivot_y = fileMeta.pivot_y
      end

      table.insert(sprites, {
        x = worldT.x, y = worldT.y, a = worldT.a, sx = worldT.sx, sy = worldT.sy, alpha = worldT.alpha,
        folder = folder, file = file, z_index = orf.z_index or 0,
        width = fileMeta and fileMeta.width or 0,
        height = fileMeta and fileMeta.height or 0,
        pivot_x = pivot_x or 0, pivot_y = pivot_y or 0,
      })
    end
  end

  table.sort(sprites, function(a, b) return a.z_index < b.z_index end)

  return sprites, bones
end

return pose
