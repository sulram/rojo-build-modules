local StateMachine = {}
StateMachine.__index = StateMachine

function StateMachine.new()
	local self = setmetatable({}, StateMachine)
	self.states = {}
	self.currentState = nil
	self.stateTime = 0
	self.stateDuration = 0
	return self
end

function StateMachine:addState(name, duration)
	self.states[name] = duration or 0
end

function StateMachine:setState(name)
	if not self.states[name] then
		warn("State '" .. tostring(name) .. "' does not exist")
		return
	end
	
	self.currentState = name
	self.stateTime = 0
	self.stateDuration = self.states[name]
end

function StateMachine:update(dt)
	if self.currentState then
		self.stateTime += dt
	end
end

function StateMachine:getCurrentState()
	return self.currentState
end

function StateMachine:getStateTime()
	return self.stateTime
end

function StateMachine:isStateComplete()
	return self.stateDuration > 0 and self.stateTime >= self.stateDuration
end

return StateMachine