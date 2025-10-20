-- Requires
local player = require("entity.player")
local enemy = require("entity.goobers")
local bullets = require("entity.bullet")
require("lib")

-- Seed and graphics
math.randomseed(os.time())
love.graphics.setDefaultFilter("nearest", "nearest")

-- Game variables
local music = nil
local gameState = "menu" -- "menu", "playing", "dead", "exploding"
local screenShake = nil
local t, shakeDuration, magnitude = 0, 0.7, 5
local gameTimer = 0
local windowX, windowY = love.graphics.getPixelDimensions()
local playerGfx = love.graphics.newImage("gfx/player.png")
local enemyGfx = love.graphics.newImage("gfx/enemy.png")
local bg = love.graphics.newImage("gfx/bg.png")
local menuBg = love.graphics.newImage("gfx/gunnermanMM.png")
local deathBg= love.graphics.newImage("gfx/youdied.png")
local deathSound= love.audio.newSource("sfx/youdied.mp3","stream")
local scaleFactor = 2
score = 0
local scoreWobble = 0
local scoreScaleFactor = 2
local spawningenemies = false
-- Explosion & death
local deathDelay = 2
local deathTimer = 0
local deadEnemies = {}

-- Player and enemy tables
local playerObj = nil
local enemies = {}

-- Music and difficulty
local musicOptions = {
    easy = "sfx/easy.mp3",
    medium = "sfx/medium.mp3",
    hard = "sfx/hard.ogg"
}

local diffs = {
    easy = { baseLerp = 0.04, maxEnemies = 3, lifetime = 210 },
    medium = { baseLerp = 0.055, maxEnemies = 4, lifetime = 140 },
    hard = { baseLerp = 0.075, maxEnemies = 5, lifetime = 80 }
}

local diffConfig = { baseLerp = 0, maxEnemies = 0, lifetime = 0 }

-- Buttons
local selectedButton = nil
local buttons = {
    easy = {text="Easy", x=15, y=850, width=325, height=225, c={0.15,0.85,0.15}, onClick=function()
        for k,v in pairs(diffs.easy) do diffConfig[k]=v end
        music = love.audio.newSource(musicOptions.easy, "stream")
    end},
    medium= {text="Medium", x=825, y=850, width=325, height=225, c={0.15,0.15,0.85}, onClick=function()
        for k,v in pairs(diffs.medium) do diffConfig[k]=v end
        music = love.audio.newSource(musicOptions.medium, "stream")
    end},
    hard= {text="Hard", x=1575, y=850, width=325, height=225, c={0.85,0.15,0.15}, onClick=function()
        for k,v in pairs(diffs.hard) do diffConfig[k]=v end
        music = love.audio.newSource(musicOptions.hard, "stream")
    end}
}

-- Love load
function love.load()
    buttonFont = love.graphics.newFont(32)
    camera= require 'libraries/camera'
    cam= camera()
    playerObj = player:new(10, 10, playerGfx)
    enemies = {}
    music = love.audio.newSource(musicOptions.easy, "stream")
    love.audio.setVolume(0.2)
    music:setLooping(true)
end

-- Game state
local function setGameState(state)
    gameState = state
    if state == "playing" then
        if music then music:stop(); music:play() end
    else
        if music then music:stop() end
    end
end

local function resetGame()
    player.dead=false
    gameTimer = 0
    spawningenemies = false
    score = 0
    enemies = {}
    playerObj = player:new(10, 10, playerGfx)
    player.x = 400
    player.y = 200
end

-- Love update
function love.update(dt)
local collided
----Camera---- 

    camera.x = player.x - love.graphics.getWidth() / 2
    camera.y = player.y - love.graphics.getHeight() / 2


----Keyboard Movement----
if not player.dead then
        if love.keyboard.isDown("w") then
            player.dy = player.dy - 1
        end

        if love.keyboard.isDown("s") then
            player.dy = player.dy + 1
        end

        if love.keyboard.isDown("a") then
            player.dx = player.dx - 1
        end

        if love.keyboard.isDown("d") then
            player.dx = player.dx + 1
        end
        if player.dx ~= 0 and player.dy ~= 0 then
            player.dx = player.dx * 0.7071
            player.dy = player.dy * 0.7071
        end
        do 
            player.x = player.x + player.dx * player.speed
            player.y = player.y + player.dy * player.speed
            player.dx, player.dy = 0, 0
        end
    end

    -- Screenshake trigger
    if score % 500 == 0 and score > 0 then
        screenShake = true
    end

    if gameState == "playing" then
        gameTimer = gameTimer + 1
        score = gameTimer

        -- Mouse follow
        -- local mx, my = love.mouse.getPosition()
        -- playerObj.x = {}
        -- playerObj.y = {}

        -- Spawn enemies
        if gameTimer == 60 then spawningenemies = true end
        if spawningenemies and #enemies < diffConfig.maxEnemies then
            table.insert(enemies, enemy:new(
                math.random(1, windowX),
                math.random(1, windowY),
                playerObj.x,
                playerObj.y,
                nil, nil,
                enemyGfx,
                diffConfig.baseLerp,
                diffConfig.lifetime
            ))
        end

        -- Update enemies
        local explosionTriggered = false
        for i = #enemies, 1, -1 do
            local e = enemies[i]
            if not e then break end

            if e:move(dt, playerObj.x, playerObj.y) then
                table.remove(enemies, i)
            end

         collided = e:handleEnemyDeath(
                playerObj.x, playerObj.y,
                playerGfx:getWidth() * scaleFactor,
                enemyGfx:getWidth() * scaleFactor
            )
                    ----Post Player Death----
            if collided and not explosionTriggered then
                    deathSound:stop()
                    deathSound:play()
                -- Explode all enemies
                deadEnemies = {}
                for j=1,#enemies do
                    local de = enemies[j]
                    if de then
                        table.insert(deadEnemies, {
                            x=de.x, y=de.y, gfx=de.gfx,
                            rot=0, scaling=de.scaling or 3,
                            gfxX=de.gfxX, gfxY=de.gfxY
                        })

                    end
                end
                player.dead=true
                enemies = {}
                deathTimer = 0
                explosionTriggered = true
                setGameState("exploding")
                break
            end
        end

        -- Player auto-fire at enemies
        playerObj:update(dt, enemies)
    end

    -- Screenshake logic
    if screenShake then
        t = t + dt
        scoreWobble = scoreWobble + 0.1 * dt
        scoreScaleFactor = scoreScaleFactor + 0.02
        if t >= shakeDuration then
            screenShake = nil
            scoreWobble = 0
            scoreScaleFactor = 2
            t = 0
        end
    end

    -- Exploding enemies logic
    if gameState == "exploding" then
        deathTimer = deathTimer + dt
        for _, e in ipairs(deadEnemies) do
            e.x = e.x + math.random(-200, 200) * dt
            e.y = e.y + math.random(-200, 200) * dt
            e.rot = e.rot + dt * math.random(5,10)
        end
        if deathTimer >= deathDelay then
            setGameState("dead")
            deadEnemies = {}
        end
    end
    if not collided then
    cam:lookAt(lerp(cam.x,player.x, 0.25), lerp(cam.y,player.y, 0.25))

else
    cam:lookAt(player.x, player.y)
end

end
function lerp(A, B, t)
    return A + (B - A) * t
end

-- Love draw
function love.draw()

    if gameState == "menu" then
        love.graphics.draw(menuBg,0, 0)
        drawButtons()
        -- for _, btn in pairs(buttons) do
        --     love.graphics.setColor(btn.c[1], btn.c[2], btn.c[3])
        --     love.graphics.rectangle("fill", btn.x, btn.y, btn.width, btn.height, 10,10)
        --     love.graphics.setColor(1,1,1)
        --     local font = love.graphics.getFont()
        --     local tw = font:getWidth(btn.text)
        --     local th = font:getHeight(btn.text)
        --     love.graphics.print(btn.text, btn.x + (btn.width-tw)/2, btn.y + (btn.height-th)/2)
        -- end
        love.graphics.printf("Goober Game\nPress SPACE to Start", 0, windowY/2 - 40, windowX, "center")

    elseif gameState == "playing" then
        local scoreFont= love.graphics.newFont(15)
        love.graphics.setFont(scoreFont)
         if screenShake then
                love.graphics.translate(math.random(-magnitude,magnitude), math.random(-magnitude,magnitude))
            end
                        love.graphics.draw(bg,0,0,0,3,2)
                        love.graphics.print(score, 20,20,scoreWobble,scoreScaleFactor,scoreScaleFactor)
        cam:attach()
            playerObj:draw()
            for _, e in ipairs(enemies) do e:draw() end
        cam:detach()

    elseif gameState == "exploding" then
        cam:attach()
        love.graphics.draw(bg,player.x-windowX/2,player.y-windowY/2,0,3,2)
        playerObj:draw()
        for _, e in ipairs(deadEnemies) do
            love.graphics.draw(e.gfx, e.x, e.y, e.rot, e.scaling, e.scaling, e.gfxX, e.gfxY)
        end
        cam:detach()

    elseif gameState == "dead" then
        love.graphics.draw(deathBg,0,0)
        love.graphics.printf("Press R to Restart\nPress M for Menu", 0, windowY/2-140, windowX, "center")
    end
end


-- Key pressed
function love.keypressed(key)
    if key == "escape" then love.event.quit() end
    if gameState=="menu" and key=="space" then
        resetGame()
        setGameState("playing")
    elseif gameState=="dead" then
        if key=="r" then resetGame(); setGameState("playing")
        elseif key=="m" then setGameState("menu") end
    end
end

-- Mouse pressed
function love.mousepressed(x,y,button)
    if button==1 then
        for k,btn in pairs(buttons) do
            if x>=btn.x and x<=btn.x+btn.width and y>=btn.y and y<=btn.y+btn.height then
                selectedButton= k
                btn.onClick()
            end
        end
    end
end
function drawButtons()
    local buttonFont = love.graphics.newFont(25) -- 32px font size
love.graphics.setFont(buttonFont)
    for k, btn in pairs(buttons) do
        local r, g, b = btn.c[1], btn.c[2], btn.c[3]

        -- brighten the selected one a bit
        if k == selectedButton then
            r = math.min(r * 0.45, 1)
            g = math.min(g * 0.45, 1)
            b = math.min(b * 0.45, 1)
        end

        love.graphics.setColor(r, g, b)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.width, btn.height, 10)
        love.graphics.setColor(1, 1, 1)
        love.graphics.setFont(buttonFont)
        love.graphics.printf(btn.text, btn.x, btn.y + btn.height / 2 - 10, btn.width, "center")
    end
end
