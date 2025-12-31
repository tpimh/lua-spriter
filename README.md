# lua-spriter

A simple BrashMonkey Spriter animation library

## Quick example with LÖVE

Clone this repo to `lib/lua-spriter` directory and create `main.lua`:

```lua
local Spriter = require("lib.lua-spriter")

-- Load animation data: assets/GreyGuy/GreyGuy.lua
local model = Spriter.load("assets.GreyGuy.GreyGuy")

-- Create player with renderer
local player = Spriter.newPlayer(model, "Player", "love2d")

function love.load()
  -- Set animation
  player:setAnimation("idle")
  -- Set position (renderer function)
  player:setPosition(200, 300)
end

function love.update(dt)
  player:update(dt)
end

function love.draw()
  player:draw()
end
```

## Implementation notes

Spriter animation needs to be converted to Lua from SCML or SCON format.

Model contains all animation data except for textures.

Player plays the animation and does all the transformations and bone calculations.

Renderer loads the images and draws them on screen with the applied transformations.

Create one player per entity. Player can have optional renderer (example LÖVE renderer provided).

You can provide your own renderer that implements `newRenderer(player)` function.

All renderer functions are mapped to player.

Some Pro features like curves and TexturePacker spritesheets are not implemented.
