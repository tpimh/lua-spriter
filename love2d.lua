-- LÖVE renderer for Spriter

local love2d = {}

--- Loads images for a Spriter model
---@param folders table @Folder data with files
---@param basePath string @base path for image files
---@return table @image cache [folderId][fileId] -> Image
local function loadImages(folders, basePath)
  local cache = {}
  for fid, folder in pairs(folders or {}) do
    cache[fid] = {}
    for fileId, file in pairs(folder.files or {}) do
      local path = basePath .. (file.name or "")
      local ok, img = pcall(love.graphics.newImage, path)
      cache[fid][fileId] = ok and img or nil
    end
  end
  return cache
end

--- Creates a LÖVE renderer for Spriter animations
---@param player table @Spriter player object
---@return table renderer
function love2d.newRenderer(player)
  local folders = player.model.folders
  local basePath = player.model.basePath or ""

  local renderer = {
    folders = folders,
    basePath = basePath,
    images = loadImages(folders, basePath),
    originX = 0,
    originY = 0,
    player = player,
  }

  --- Draws the current frame
  function renderer:draw()
    local sprites, bones = self.player:getObjects()
    if not sprites then return end

    for i = 1, #sprites do
      local s = sprites[i]
      local img = (self.images[s.folder] or {})[s.file]

      if img then
        local w = s.width > 0 and s.width or img:getWidth()
        local h = s.height > 0 and s.height or img:getHeight()

        local ox = (s.pivot_x or 0) * w
        local oy = (1 - (s.pivot_y or 0)) * h

        local transform = love.math.newTransform(
          self.originX + (s.x or 0),
          self.originY - (s.y or 0),
          -math.rad(s.a or 0),
          s.sx or 1,
          s.sy or 1,
          ox,
          oy
        )

        -- Apply alpha
        local alpha = s.alpha or 1
        love.graphics.setColor(1, 1, 1, alpha)

        -- Draw with transform
        love.graphics.draw(img, transform)
      end
    end

    -- Reset color
    love.graphics.setColor(1, 1, 1, 1)
  end

  --- Where the animation is drawn
  ---@param x number
  ---@param y number
  function renderer:setPosition(x, y)
    self.originX = x or 0
    self.originY = y or 0
  end

  return renderer
end

return love2d
