-- Connected Discord-GitHub
-- Discord username: scamander113
-- Roblox username: IniIndoKok113

-- Coin (Obtainable)
-- This is a feature that i make for a racing game
-- all the coin's tweens are controlled by client


--


--- Coin Module 

local replicatedStorage = game:GetService("ReplicatedStorage")
local collectionService = game:GetService("CollectionService")

local model = replicatedStorage.Coin.Model

local SIDE_GAP = 4 -- gap (in stud) for coin spawn position (x, z) offset
local FLOAT_GAP = 3 -- gap (in stud) for coin spawn position (y) offset

local roads = collectionService:GetTagged("Road") -- a table contains of road models
local coins_folder -- folder to contain all the coins in the workspace

-- Events
local spawned = Instance.new("BindableEvent")
local despawned = Instance.new("BindableEvent")
local taken = Instance.new("BindableEvent")

-- Functions
local createFolder = function()

    local folder = Instance.new("Folder")
    folder.Name = "Coin"
    folder.Parent = workspace

    coins_folder = folder

end

local getWorldSize = function(part: Part)

	local size = part.Size -- get size (relative to itself)
	local cframe = part.CFrame -- get part cframe

	local x = (
		math.abs(cframe.RightVector.X) * size.X +
		math.abs(cframe.UpVector.X) * size.Y +
		math.abs(cframe.LookVector.X) * size.Z
	) -- get part x size (relative to world axis)

	local y = (
		math.abs(cframe.RightVector.Y) * size.X +
		math.abs(cframe.UpVector.Y) * size.Y +
		math.abs(cframe.LookVector.Y) * size.Z
	) -- get part y size (relative to world axis)

	local z = (
		math.abs(cframe.RightVector.Z) * size.X + 
		math.abs(cframe.UpVector.Z) * size.Y + 
		math.abs(cframe.LookVector.Z) * size.Z
	) -- get part z size (relative to world axis)

	return x, y, z -- return part's size (relative to world axis)

end

-- Constructor
local Coin = {}
Coin.__index = Coin

Coin.Spawn = function()

    if not coins_folder then createFolder() end
    local self = setmetatable({}, Coin)
    self:SetModel()
    self:SetPosition()

    self.Model.Parent = coins_folder
    self:Initialize()
    spawned:Fire(self.Model)

end

function Coin:SetModel()
	
	local clone = model:Clone() -- clone a new coin model
	clone.Mesh.Transparency = 1 -- set the mesh transparency to 1
	self.Model = clone -- assign this object's "Model" to be the clone
	
end

function Coin:SetPosition()
	
	local mesh = self.Model.Mesh -- get the coin's mesh
	
	local road = roads[math.random(1, #roads)] :: Part -- get random road part
	local sizeX, sizeY, sizeZ = getWorldSize(road) -- get road size, 3 axis (relative to world)
	local roadPos = road.Position -- get road position
	
	local posX = math.random(
		roadPos.X - sizeX / 2 + SIDE_GAP, 
		roadPos.X + sizeX / 2 - SIDE_GAP
	) -- get random x position adjusted by "SIDE_GAP" value for the coin spawn position

	local posY = roadPos.Y + sizeY / 2 + mesh.Size.Y / 2 -- get random y position for the coin spawn position

	local posZ = math.random(
		roadPos.Z - sizeZ / 2 + SIDE_GAP, 
		roadPos.Z + sizeZ / 2 - SIDE_GAP
	) -- get random z position adjusted by "SIDE_GAP" value for the coin spawn position
	
	mesh.CFrame = CFrame.Angles(-math.rad(90), 0, 0) + Vector3.new(posX, posY + FLOAT_GAP, posZ) 
    -- apply randomized x, y, z position to the coin cframe also adjusted by "FLOAT_GAP" value, so it's a little bit higher
	
end

function Coin:Initialize()
	
	local mesh = self.Model.Mesh -- get coin mesh
	local hitbox = self.Model.Hitbox -- get coin hitbox

    self.Thread = coroutine.create(function()
	
		task.wait(LIFETIME + 0.5) -- wait for "LIFETIME" value + 0.5 second
        despawned:Fire(self.Model) -- fire "Despawn" signal
        task.wait(5) -- give time for the client to finish the tween
		self:Destroy() -- destroy object
		
	end)
	coroutine.resume(self.Thread) -- start this object thread process
	
	self.Detector = hitbox.Touched:Connect(function(other)
		
		if not hitbox.CanTouch then return end
		if other.Name ~= "Hurtbox" then return end -- if the part name is not "Hurtbox" (in this context, car hurtbox)
		local driverSeat = other.Parent.Parent:FindFirstChild("DriverSeat") -- check if there's a driveseat in hurtbox's parent (model)
		if not driverSeat then return end -- abort if there's no driver seat
		local humanoid = driverSeat.Occupant -- check if there's a humanoid (player) sits on the driver seat
		if not humanoid then return end -- abort if there's no player sits on the driver seat
		
		local player = Players:GetPlayerFromCharacter(humanoid.Parent) -- verify is the humanoid belongs to a player
		if not player then return end -- abort if it's not belong to player then
		
		hitbox.CanTouch = false -- disable coin hitbox "CanTouch" property
		coroutine.close(self.Thread) -- stop this object thread process
        taken:Fire(self.Model, player) -- fire "Taken" signal
        task.wait(3) -- give time for the client to finish the tween
        self:Destroy() -- destroy object
		
	end)
	
end

function Coin:Destroy()

    self.Model:Destroy() -- destroy coin model
    
    if self.Detector then
        self.Detector:Disconnect() -- disconnect "Touched" event listener
    end

    self = nil -- erase object

end

return Coin


--


--- ServerScript (To spawn and send the signal to all client)

local replicatedStorage = game:GetService("ReplicatedStorage")

local coin_spawned = replicatedStorage.Coin.Spawned
local coin_despawned = replicatedStorage.Coin.Despawned
local coin_taken = replicatedStorage.Coin.Taken

local Coin = require(modules.Coin)

Coin.Spawned:Connect(function(coin) -- when a coin spawned
    coin_spawned:FireAllClients(coin) -- send coin model's address so the client able to process
end)

Coin.Despawned:Connect(function(coin) -- when a coin despawned (not obtained)
    coin_despawned:FireAllClients(coin) -- send coin model's address so the client able to process
end)

Coin.Taken:Connect(function(coin, player) -- when a coin obtained

    coin_taken:FireAllClients(coin) -- send coin model's address so the client able to process

    -- (not implemented yet) increment player coin data by 1

end)

while true do

    Coin.Spawn() -- spawn new coin
    task.wait(3) -- wait 3 seconds before spawning a new one

end


--


--- LocalScript (tweening all the coins)

local replicatedStorage = game:GetService("ReplicatedStorage")
local tweenService = game:GetService("TweenService")

local coin_spawned = replicatedStorage.Coin.Spawned
local coin_despawned = replicatedStorage.Coin.Despawned
local coin_taken = replicatedStorage.Coin.Taken

local coins_folder = workspace:WaitForChild("Coins", 30) -- wait until coins folder is created
if not coins_folder then return end -- stop this entire script if coisn folder doesn't exist

local ROTATION_SPEED = 180 -- rotation speed in degrees

local anims = {} -- storing all the anims so it can be canceled and cleared manually

local onCoinSpawned = function(model)

    local coin = model:WaitForChild("Mesh") -- wait a bit and get the coin's mesh
    if not coin then return end -- cancel the process if the mesh doesn't exist

    local rotate_anim = tweenService:Create(
        coin, 
        TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), -- tween runs with 1 second duration, linear easing style, "in" easing direction, and repeats infinitely
        {Rotation = coin.Rotation + Vector3.new(0, 0, ROTATION_SPEED)} -- set target rotation by the rotation speed variable value
    )
	rotate_anim:Play() -- rotate coin with a linear motion and repeats infinitely 

	tweenService:Create(coin, TweenInfo.new(0.5), 
        {Transparency = 0}
    ):Play() -- show the coin
	
	anims[coin] = rotate_anim -- store the rotation tween

end

local onCoinDespawned = function(model)

    local coin = model:FindFirstChild("Mesh") -- find the coin's mesh
	if not coin then return end -- cancel the process if the mesh doesn't exist

	local despawn_anim = tweenService:Create(
        coin, 
        TweenInfo.new(3), -- tween runs with 3 second duration, default easing style, default easing direction, and doesnt't repeat
        {Transparency = 1} -- set mesh's transparency to value to 1
    )
	despawn_anim:Play() -- slowly fade out coin to be invisible
	despawn_anim.Completed:Wait() -- wait until the tween is completed
	
	local rotate_anim = anims[coin] -- get the stored rotation tween
	if not rotate_anim then return end -- if it doesn't exist, abort the cancellation

	rotate_anim:Cancel() -- cancel the rotation tween
	anims[coin] = nil -- unstore the rotation tween

end

local onCoinTaken = function(model)

	local coin = model:FindFirstChild("Mesh") -- find the coin's mesh
	if not coin then return end -- cancel the process if the mesh doesn't exist

	local taken_anim = tweenService:Create(
        coin, 
        TweenInfo.new(1), -- tween runs with 1 second duration, default easing style, default easing direction, and doesnt't repeat
        {Position = coin.Position + Vector3.new(0, 10, 0)} -- coin move upward by 10 studs
    )

	taken_anim:Play() -- coin move upward and fade out
	taken_anim.Completed:Wait() -- wait until the tween completed
	
	local idle_anim = anims[coin] -- get the stored rotation tween
	if not idle_anim then return end -- wait until the tween is completed
	
	idle_anim:Cancel() -- cancel the rotation tween
	anims[coin] = nil -- unstore the rotation tween

end

coin_spawned.OnClientEvent:Connect(onCoinSpawned)
coin_despawned.OnClientEvent:Connect(onCoinDespawned)
coin_taken.OnClientEvent:Connect(onCoinTaken)


-- 
