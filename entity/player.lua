local bullets = require("entity.bullet")
local multishot = 6, 7
local player = {}
local totalSpread = 30 -- degrees
local half = (multishot - 1) / 2
player.gfx = love.graphics.newImage("gfx/player.png")
player.gfxX= player.gfx:getWidth()
player.gfxY= player.gfx:getHeight()
player.x = 400
player.y = 300
player.speed = 15
player.dx = 0
player.dy = 0
player.bullets = {}
player.dead=false
player.fireRate = 0.5 -- seconds per shot
player.fireTimer = 0
player.radius = 16

function player:new(x, y, gfx)
    local obj = setmetatable({}, {__index = self})
    obj.x = x or 400
    obj.y = y or 300
    obj.gfx = gfx
    obj.bullets = {}
    obj.fireTimer = 0
    return obj
end

function player:update(dt, enemies)
    -- follow mouse
    -- local mx, my = love.mouse.getPosition()
    self.x = player.x
    self.y = player.y

    -- auto-fire at nearest enemy
    self.fireTimer = self.fireTimer - dt
    if self.fireTimer <= 0 and #enemies > 0 then
        local closest = nil
        local closestDist = math.huge
        for _, e in ipairs(enemies) do
            local dx = e.x - self.x
            local dy = e.y - self.y
            local dist = dx*dx + dy*dy
            if dist < closestDist then
                closest = e
                closestDist = dist
            end
        end
        if closest then
for i = 1, multishot do
    local offset = (i - 1 - half) * (totalSpread / math.max(multishot - 1, 1))
    table.insert(self.bullets, bullets.new(self.x, self.y, closest.x, closest.y, 300, offset))
end
            self.fireTimer = self.fireRate
        end
    end

    -- update bullets
    bullets.update(self.bullets, dt)

    -- bullet collision with enemies
    for i = #self.bullets, 1, -1 do
        local b = self.bullets[i]
        for j = #enemies, 1, -1 do
            local e = enemies[j]
            if e.gfx then
                local dx = e.x - b.x
                local dy = e.y - b.y
                if math.sqrt(dx*dx + dy*dy) < (b.radius + 16) then -- enemy radius ~16
                    local pointsGiven= math.ceil(e.baseLerp * 1000)
                    score= score + pointsGiven
                    table.remove(enemies, j)
                    table.remove(self.bullets, i)
                    break
                end
            end
        end
    end
end

function player:draw()
    love.graphics.setColor(0, 1, 0)
    love.graphics.draw(self.gfx,self.x,self.y,0,2,2, self.gfxX/2, self.gfxY/2)
    love.graphics.setColor(1, 1, 1)
    if not self.dead then
    bullets.draw(self.bullets)
else
    if self.bullets[1] then
        self.bullets={}
    end
end

end

return player
