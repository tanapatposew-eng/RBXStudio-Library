--!strict
--!optimize 2
--@creator : Gipqip
--@description : Player class for handling player data and events.
--[[
	@usage
		local player = playerClass.new(player)
		player:syncCharacterDynamically(true)
		player:syncCharacterDynamically(false)
		
		player:signal:listen("attributeAdded", function(attributeName, attributeValue)
			print(attributeName, attributeValue)
		end)
		player:signal:listen("attributeRemoved", function(attributeName, attributeValue)
			print(attributeName, attributeValue)
		end)
		player:signal:listen("attributeOverwritten", function(attributeName, attributeValue, attributePreviousValue)
			print(attributeName, attributeValue, attributePreviousValue)
		end)
		
		player:setAttribute("Test", true)
		player:setAttribute("Test", false)
		player:removeAttribute("Test")
		player:transformCharacterTo(newModel)
		
		player:destroy()
	==================================================
	
	@notes
		- This class is used to handle player data and events.
		- You can call this module like this : playerClass.new(player)
	
	If you found any issues you can report to me in
	Discord : @gipqipbuilder1

	Have fun with developing your game!
]]

local listenerSignal = require(script.Parent.ListenerSignal)
local players = game:GetService("Players") :: Players

local playerClass = {} :: PlayerObject
playerClass.__index = playerClass

--@constructor : PlayerObject
function playerClass.new(player : Player)
	local self = setmetatable({}, playerClass) :: PlayerObject
	
	self.primaryPlayer = player :: Player
	self.attributes = {} :: {[string] : any}
	self.playerConnections = {} :: {[RBXScriptConnection] : any}
	
	self.signal = listenerSignal.new() :: listenerSignal.ListenerSignal
	self.signal:createTopic("attributeOverwritten")
	self.signal:createTopic("attributeAdded")
	self.signal:createTopic("attributeRemoved")
	self.signal:createTopic("updateCharacter")
	
	if not player or
		typeof(player) ~= "Instance" or
		not player:IsA("Player")
	then
		if not players.LocalPlayer then
			local allPlayers = players:GetPlayers()
			local pickedPlayer = allPlayers[math.random(1, #allPlayers)]
				or players.PlayerAdded:Wait() :: Player
			self.primaryPlayer = pickedPlayer :: Player
		else
			if typeof(players.LocalPlayer) == "Instance" and
				players.LocalPlayer:IsA("Player")
			then
				self.primaryPlayer = players.LocalPlayer :: Player
			end
		end
	end
	
	self._characterConnection = nil :: RBXScriptConnection?
	self._firstCharacter = self.primaryPlayer.Character or
		self.primaryPlayer.CharacterAdded:Wait() :: Model
	self.currentCharacter = self._firstCharacter :: Model
	
	if self.syncCharacterDynamically and
		typeof(self.syncCharacterDynamically) == "function" then
		self:syncCharacterDynamically(true)
	end
	
	return self :: PlayerObject
end

--@function : setAttribute
--@description : Sets a player attribute
function playerClass:addConnection(connection : RBXScriptConnection, connectionData : any?)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if not connection then return end
	if typeof(connection) ~= "RBXScriptConnection" then return end
	
	if self.playerConnections and typeof(self.playerConnections) == "table" then
		if not self.playerConnections[connection] then
			self.playerConnections[connection] = connectionData
		end
	end
end

--@function : removeConnection
--@description : Removes a player connection
function playerClass:removeConnection(connection : RBXScriptConnection)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if not connection then return end
	if typeof(connection) ~= "RBXScriptConnection" then return end
	
	if self.playerConnections and typeof(self.playerConnections) == "table" then
		if self.playerConnections[connection] then
			if connection.Connected and
				typeof(connection.Connected) == "boolean"
			then
				if self.playerConnections[connection].Disconnect and 
					typeof(self.playerConnections[connection].Disconnect) == "function"
				then
					self.playerConnections[connection]:Disconnect()
				end
			end
			if self.playerConnections[connection] ~= nil then
				self.playerConnections[connection] = nil
			end
		end
	end
end

--@function : syncCharacterDynamically
--@description : Syncs the character of the player dynamically
function playerClass:syncCharacterDynamically(enable : boolean)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if typeof(enable) == "boolean" then
		if enable == true then
			if not self._characterConnection then
				self._characterConnection = 
					self.primaryPlayer.CharacterAdded:Connect(function(character : Model)
						self.signal:fire("updateCharacter", 
						{oldCharacter = self.currentCharacter,
						newCharacter = character})
					self.currentCharacter = character
				end)
			end
		elseif enable == false then
			if self._characterConnection and
				typeof(self._characterConnection) == "RBXScriptConnection" then
				if self._characterConnection.Connected and
					typeof(self._characterConnection.Connected) == "boolean" then
					self._characterConnection:Disconnect()
				end
				self._characterConnection = nil
			end
		end
	end
end

--@function : getFirstCharacter
--@description : Gets the first character of the player
function playerClass:getFirstCharacter()
	if not self then return nil end
	if typeof(self) ~= "table" then return nil end
	if getmetatable(self) ~= playerClass then return nil end
	
	if self._firstCharacter and
		typeof(self._firstCharacter) == "Instance" then
		if self._firstCharacter:IsA("Model") then
			return self._firstCharacter :: Model
		end
	end
	
	return nil :: Model?
end

--@function : getAttribute
--@description : Gets a player attribute
function playerClass:getAttribute(attributeName : string)
	if not self then return nil end
	if typeof(self) ~= "table" then return nil end
	if getmetatable(self) ~= playerClass then return nil end
	
	if self.attributes and typeof(self.attributes) == "table" then
		if typeof(attributeName) == "string" then
			if self.attributes[attributeName] then
				return self.attributes[attributeName]
			end
		end
	end
	
	return nil :: any?
end

--@function : setAttribute
--@description : Sets a player attribute
function playerClass:setAttribute(attributeName : string, value : any)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if not self.signal then return end
	if typeof(self.signal) ~= "table" then return end
	
	if typeof(attributeName) == "string" then
		if self.attributes and typeof(self.attributes) == "table" then
			if self.attributes[attributeName] then
				self.signal:fire("attributeOverwritten", {
					attributeName = attributeName,
					attributeValue = value,
					attributePreviousValue = self.attributes[attributeName],
				})
			else
				self.signal:fire("attributeAdded", {
					attributeName = attributeName,
					attributeValue = value,
				})
			end
			self.attributes[attributeName] = value
		end
	end
end

--@function : removeAttribute
--@description : Removes a player attribute
function playerClass:removeAttribute(attributeName : string)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if not self.signal then return end
	if typeof(self.signal) ~= "table" then return end
	
	if typeof(attributeName) == "string" then
		if self.attributes and typeof(self.attributes) == "table" then
			if self.attributes[attributeName] ~= nil then
				self.signal:fire("attributeRemoved", {
					attributeName = attributeName,
					attributeValue = self.attributes[attributeName],
				})
				self.attributes[attributeName] = nil
			end
		end
	end
end

--@function : transformCharacterTo
--@description : Transforms the player's character to a new character
function playerClass:transformCharacterTo(character : Model)
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	if not character then return end
	if typeof(character) ~= "Instance" then return end
	if not character:IsA("Model") then return end
	
	if self.currentCharacter and typeof(self.currentCharacter) == "Instance" then
		if self.currentCharacter:IsA("Model") then
			if self.currentCharacter == character then return end
			if self.signal and typeof(self.signal) == "table" then
				self.signal:fire("updateCharacter", {
					oldCharacter = self.currentCharacter,
					newCharacter = character,
				})
			end
			self.currentCharacter = character :: Model
			if self.primaryPlayer and typeof(self.primaryPlayer) == "Instance" then
				if self.primaryPlayer:IsA("Player") then
					if self.primaryPlayer.Character == self.currentCharacter then return end
					self.primaryPlayer.Character = character
				end
			end
		end
	end
end

--@function : destroy
--@description : Destroys the player object
function playerClass:destroy()
	if not self then return end
	if typeof(self) ~= "table" then return end
	if getmetatable(self) ~= playerClass then return end
	
	for attributeName, attributeValue in self.attributes do
		self.attributes[attributeName] = nil
	end
	
	for connection, connectionData in self.playerConnections do
		self:removeConnection(connection)
	end
	
	if self._characterConnection and
		typeof(self._characterConnection) == "RBXScriptConnection" then
		if self._characterConnection.Connected and
			typeof(self._characterConnection.Connected) == "boolean" then
			self._characterConnection:Disconnect()
		end
		self._characterConnection = nil
	end
	
	if self.currentCharacter and typeof(self.currentCharacter) == "Instance" then
		if self.currentCharacter:IsA("Model") then
			self.currentCharacter:Destroy()
		end
		self.currentCharacter = nil :: any
	end
	
	if self._firstCharacter and typeof(self._firstCharacter) == "Instance" then
		if self._firstCharacter:IsA("Model") then
			self._firstCharacter:Destroy()
		end
		self._firstCharacter = nil :: any
	end
	
	if self.primaryPlayer and typeof(self.primaryPlayer) == "Instance" then
		if self.primaryPlayer:IsA("Player") then
			self.primaryPlayer = nil :: any
		end
	end
	
	if getmetatable(self) ~= nil then
		setmetatable(self, nil)
	end
end

--@metatables
setmetatable(playerClass, {
	__index = function(_, key)
		if not key then return nil end
		if typeof(key) ~= "string" then return nil end
		for keyValue : string, value in playerClass :: any do
			if typeof(keyValue) ~= "string" then continue end
			if keyValue:lower() == key:lower() and value ~= nil then
				return value :: any
			end
		end
		return nil :: any?
	end,
})

--@export : PlayerObject
export type PlayerObject = {
	primaryPlayer : Player,
	currentCharacter : Model,
	signal : listenerSignal.ListenerSignal,
	attributes : {[string] : any},
	playerConnections : {[RBXScriptConnection] : any},
	_firstCharacter : Model,
	_characterConnection : RBXScriptConnection?,
	destroy : (self : PlayerObject) -> (),
	getFirstCharacter : (self : PlayerObject) -> Model?,
	syncCharacterDynamically : (self : PlayerObject, enable : boolean) -> (),
	getAttribute : (self : PlayerObject, attributeName : string) -> any?,
	setAttribute : (self : PlayerObject, attributeName : string, value : any) -> (),
	removeAttribute : (self : PlayerObject, attributeName : string) -> (),
	addConnection : (self : PlayerObject, connection : RBXScriptConnection,
		connectionData : any) -> (),
	removeConnection : (self : PlayerObject, connection : RBXScriptConnection) -> (),
	transformCharacterTo : (self : PlayerObject, character : Model) -> (),
	
	__index : PlayerObject,
	new : (primaryPlayer : Player) -> PlayerObject,
}

--@returns : playerClass
return table.freeze(playerClass) :: PlayerObject
