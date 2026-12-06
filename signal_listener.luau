--!strict
--!optimize 2
--@creator : Gipqip
--@description : A signal that can be listened to by any script.
--[[
----------*** PLEASE READ ME ***----------
This module is a signal that can be listened to by any script.
It is used to listen to events without using BindableEvents.

This module is used in the following way:
1. Create topic with :createTopic() function
2. Listen to the topic with :listen() function
3. Fire the topic with :fire() function
4. Stop listening to the topic with :unlisten() function
6. Destroy the signal with :destroy() function
7. Check if the signal is listening to a topic with :isListening() function
8. Remove a topic with :removeTopic() function
9. Yield the listener with :yield() function

EXAMPLE :

=============================================================
local signal = ListenerSignal.new()
signal:createTopic("example")
local listener = signal:listen("example", function(eventData)
	print(eventData)
end)
signal:fire("example", {data = "Hello World!"}) -- **You must send the table as a second argument**
signal:unlisten("example", listener)
signal:removeTopic("example")
signal:destroy()
=============================================================

You also can call this module like this :

local signal = ListenerSignal.new()
or
local signal = ListenerSignal()

If you found any issues you can report to me in
Discord : @gipqipbuilder1

Have fun with developing your game!
]]

local httpService = game:GetService("HttpService") :: HttpService
local listenerSignal = {} :: ListenerSignal
listenerSignal.__index = listenerSignal

--@constructor : ListenerSignal
function listenerSignal.new()
	local self = setmetatable({}, listenerSignal)
	self.topics = {} :: {[string] : {[string] : (eventData : {[string] : any}) -> ()}}
	self.currentCoroutines = {} :: {[string] : {thread : thread, topic : string, isActivating : boolean}}
	return self :: ListenerSignal
end

--@function : createTopic
--@description : Creates a topic that can be listened to
function listenerSignal:createTopic(topic : string)
	if not self then return end
	if not topic then return end

	if self.topics and typeof(self.topics) == "table" then
		if typeof(topic) == "string" and not self.topics[topic] then
			self.topics[topic] = {}
		end
	end
end

--@function : removeTopic
--@description : Removes a topic
function listenerSignal:removeTopic(topic : string)
	if not self then return end
	if not topic then return end

	if self.topics and typeof(self.topics) == "table" then
		if typeof(topic) == "string" and self.topics[topic] then
			self.topics[topic] = nil
		end
	end

	if self.currentCoroutines and typeof(self.currentCoroutines) == "table" then
		for listenerId, thread in pairs(self.currentCoroutines) do
			if thread.topic == topic then
				if thread.isActivating then
					thread.isActivating = false
					if thread.thread and
						coroutine.status(thread.thread) ~= "dead" then
						task.cancel(thread.thread)
					end
				end
				self.currentCoroutines[listenerId] = nil
			end
		end
	end
end

--@function : listen
--@description : Listens to a topic
function listenerSignal:listen(topic : string, callback : (eventData : {[string] : any}) -> ()) : string?
	if not self then return nil end
	if getmetatable(self) ~= listenerSignal then return nil end
	if not topic then return nil end
	if not callback then return nil end

	local formatMessage = "[LISTENER] : %s" :: string
	local warnMessage = "Standard Warn" :: string

	if self.topics and
		typeof(self.topics) == "table" 
	then
		for topicFromTopics, listenerIds in pairs(self.topics) do
			if not (typeof(listenerIds) == "table") then continue end
			if topicFromTopics == topic then
				local listenerId = httpService:GenerateGUID(false) :: string
				while listenerIds[listenerId] do
					listenerId = httpService:GenerateGUID(false) :: string
				end
				if not listenerIds[listenerId] then
					listenerIds[listenerId] = callback
					return listenerId :: string
				end
			end
		end
	end
	return nil :: string?
end

--@function : yield
--@description : Yields until the topic is fired
function listenerSignal:yield(topic : string) : {[string] : any}
	if not self then return {} end
	if getmetatable(self) ~= listenerSignal then return {} end
	if typeof(self) ~= "table" then return {} end
	if not topic then return {} end
	if typeof(topic) ~= "string" then return {} end

	local listeners = self.topics[topic]
	if listeners and typeof(listeners) == "table" then
		local currentThread = coroutine.running()
		if not currentThread then return {} end

		local listenerId = httpService:GenerateGUID(false)
		while listeners[listenerId] do
			listenerId = httpService:GenerateGUID(false)
		end

		self.currentCoroutines[listenerId] = {
			thread = currentThread,
			topic = topic,
			isActivating = true
		}

		listeners[listenerId] = function(data)
			if not data then return end
			if typeof(data) ~= "table" then return end

			local currentCoroutine = self.currentCoroutines[listenerId]
			if currentCoroutine and currentCoroutine.isActivating == true
				and coroutine.status(currentCoroutine.thread) == "suspended"
			then
				local success, errorMessage = coroutine.resume(currentCoroutine.thread, data)
				if not success then
					warn(tostring(errorMessage))
				end
			end
		end

		local result = coroutine.yield()

		if listeners[listenerId] then
			listeners[listenerId] = nil
		end
		if self.currentCoroutines[listenerId] then
			self.currentCoroutines[listenerId] = nil
		end

		if result and typeof(result) == "table" then
			return result :: {[string] : any}
		end
	end
	return {} :: {[string] : any}
end

--@function : listenOnce
--@description : Listens to a topic once, then removes the listener
function listenerSignal:listenOnce(topic : string, callback : ({[string] : any}) -> ()) : string?
	if not self then return nil end
	if getmetatable(self) ~= listenerSignal then return nil end
	if not topic then return nil end
	if not callback then return nil end

	if typeof(callback) ~= "function" then return nil end
	if typeof(topic) ~= "string" then return nil end

	local listenerId : string?

	listenerId = self:listen(topic, function(data : {[string] : any})
		if listenerId then
			self:unlisten(listenerId)
			listenerId = nil :: string?
		end
		callback(data)
	end)

	return listenerId :: string?
end

--@function : unlisten
--@description : Stop listening listener from topic
function listenerSignal:unlisten(listenerId : string)
	if not self then return end
	if getmetatable(self) ~= listenerSignal then return end
	if not listenerId then return end

	if self.topics and 
		typeof(self.topics) == "table" 
	then
		for topic, listenerIds in pairs(self.topics) do
			if not (typeof(listenerIds) == "table") then continue end
			for id, callback in pairs(listenerIds) do
				if self.currentCoroutines[listenerId] then
					self.currentCoroutines[listenerId].isActivating = false
					self.currentCoroutines[listenerId] = nil
				end
				if id == listenerId then
					self.topics[topic][id] = nil
					break
				end
			end
		end
	else
		warn("Topics not found")
	end
end

--@function : fire
--@description : Fire a topic to all listeners
function listenerSignal:fire(topic : string, data : {[string] : any})
	if not self then return end
	if getmetatable(self) ~= listenerSignal then return end
	if not topic then return end
	if not data then return end

	local formatMessage = "[LISTENER] : %s" :: string
	local warnMessage = "Standard Warn" :: string

	if self.topics and 
		typeof(self.topics) == "table" 
	then
		local listenerIds = self.topics[topic]
		if listenerIds and typeof(listenerIds) == "table" then
			for _, listener in pairs(listenerIds) do
				if typeof(listener) == "function" then
					task.spawn(listener, data)
				else
					warnMessage = string.format(formatMessage, "Invalid listener type")
					warn(warnMessage)
				end
			end
		else
			warnMessage = string.format(formatMessage, "Topic not found")
			warn(warnMessage)
		end
	end
end

--@function : listen
--@description : Check if listener is listening to a topic
function listenerSignal:isListening(listenerId : string)
	if not self then return false end
	if getmetatable(self) ~= listenerSignal then return false end
	if not listenerId then return false end

	if self.topics and 
		typeof(self.topics) == "table" 
	then
		for topic, listenerIds in pairs(self.topics) do
			if typeof(listenerIds) == "table" then
				for id, callback in pairs(listenerIds) do
					if id == listenerId then
						return true :: boolean
					end
				end
			end
		end
	end
	return false :: boolean
end

--@function : destroy
--@description : Destroy the listener signal
function listenerSignal:destroy()
	if not self then return end
	if typeof(self) ~= "table" then return end

	if self.topics and
		typeof(self.topics) == "table" then
		table.clear(self.topics)
	end

	if self.currentCoroutines and
		typeof(self.currentCoroutines) == "table" then
		table.clear(self.currentCoroutines)
	end

	if getmetatable(self) then
		setmetatable(self, nil)
	end
end

--@function : metatables
--@description : Metatables for the listener signal
setmetatable(listenerSignal, {
	__index = function(self, key)
		if not self then return nil end
		if not key then return nil end
		if typeof(key) ~= "string" then return nil end

		if typeof(self) ~= "table" then return nil end
		if key:lower() == "subscribe" then
			return self.listen :: any
		elseif key:lower() == "unsubscribe" then
			return self.unlisten :: any
		elseif key:lower() == "issubscribing" then
			return self.isListening :: any
		end

		for keyFound, method in pairs(self) do
			if typeof(keyFound) == "string" then
				if typeof(method) ~= "function" then continue end
				if keyFound:lower() == key:lower() then
					return method :: any
				end
			end
		end

		return nil :: any
	end,
	__newindex = function(self, key, value)
		error("Attempt to modify a read-only table: " .. tostring(key))
	end,
	__call = function(self, ...)
		if self and typeof(self) == "table" then
			if self.new and typeof(self.new) == "function" then
				return self.new(...) :: ListenerSignal
			end
		end
		return nil :: any
	end
})

--@type : ListenerSignal
--@Export
export type ListenerSignal = {
	new : () -> ListenerSignal,
	destroy : (self : ListenerSignal) -> (),
	listen : (self : ListenerSignal, topic : string, callback : (eventData : {[string] : any}) -> ()) -> string?,
	yield : (self : ListenerSignal, topic : string) -> {[string] : any}?,
	unlisten : (self : ListenerSignal, listenerId : string) -> (),
	listenOnce : (self : ListenerSignal, topic : string, callback : (eventData : {[string] : any}) -> ()) -> string?,
	fire : (self : ListenerSignal, topic : string, data : {[string] : any}) -> (),
	createTopic : (self : ListenerSignal, topic : string) -> (),
	removeTopic : (self : ListenerSignal, topic : string) -> (),
	isListening : (self : ListenerSignal, listenerId : string) -> boolean,
	topics : {[string] : {[string] : (eventData : {[string] : any}) -> ()}},
	currentCoroutines : {[string] : {thread : thread, topic : string, isActivating : boolean}},
	__index : ListenerSignal,
}

--@return : ListenerSignal
return table.freeze(listenerSignal) :: ListenerSignal
