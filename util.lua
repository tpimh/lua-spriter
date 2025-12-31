-- Spriter utilities

---@class SpriterUtil
local util = {}

---@param a number
---@param b number
---@param t number
---@return number
function util.lerp(a, b, t)
  if t <= 0 then return a end
  if t >= 1 then return b end
  return a + (b - a) * t
end

---@param t number
---@param min number
---@param max number
---@return number
function util.clamp(t, min, max)
  if t < min then return min end
  if t > max then return max end
  return t
end

---@param a number
---@return number
function util.normalizeAngleRad(a)
  local two_pi = math.pi * 2
  a = a % two_pi
  if a > math.pi then a = a - two_pi end
  if a < -math.pi then a = a + two_pi end
  return a
end

---@param aDeg number
---@param bDeg number
---@param spin integer|nil @+1 clockwise, -1 counterclockwise; defaults to shortest path
---@param t number
---@return number @angle in degrees
function util.lerpAngleDeg(aDeg, bDeg, spin, t)
  local a = math.rad(aDeg or 0)
  local b = math.rad(bDeg or 0)
  a = util.normalizeAngleRad(a)
  b = util.normalizeAngleRad(b)
  local delta = util.normalizeAngleRad(b - a)
  local res = a + delta * (t or 0)
  res = util.normalizeAngleRad(res)
  return math.deg(res)
end

---@class SpriterKey
---@field time number

---@param keys SpriterKey[]
---@param time number
---@param length number
---@param looping boolean
---@return integer curIndex, integer nextIndex, number tNorm
function util.findKeyPair(keys, time, length, looping)
  local n = #keys
  if n == 0 then return 0, 0, 0 end

  local t = time or 0
  if looping and length and length > 0 then
    t = t % length
    if t < 0 then t = t + length end
  else
    if length and length > 0 then t = util.clamp(t, 0, length) end
  end

  local lo, hi = 1, n
  while lo <= hi do
    local mid = math.floor((lo + hi) * 0.5)
    local mt = keys[mid].time or 0
    if mt <= t then
      lo = mid + 1
    else
      hi = mid - 1
    end
  end
  local i = math.max(1, math.min(hi, n))
  local j = (i < n) and (i + 1) or ((looping and 1) or n)

  local t1 = keys[i].time or 0
  if t == t1 then
    return i, i, 0
  end

  local t2 = (j == 1) and 0 or (keys[j].time or 0)
  local span
  if looping and j == 1 and length and length > 0 then
    span = (length - t1) + t2
  else
    span = t2 - t1
  end
  if span <= 0 then return i, i, 0 end

  local localT = t - t1
  if looping and j == 1 and t < t1 and length and length > 0 then
    localT = t + (length - t1)
  end

  local alpha = localT / span
  if alpha <= 0 then return i, i, 0 end
  if alpha >= 1 then return i, j, 1.0 end
  return i, j, alpha
end

---Find item in collection by name property
---@param collection table @Collection to search
---@param name string @Name to search for
---@return table|nil item
function util.findByName(collection, name)
  for i, item in ipairs(collection) do
    if item.name == name then
      return item
    end
  end
  return nil
end

return util
