local Easing = {}

Easing.InOutQuart = function (t)
	if t < 0.5 then
		return 8 * t^4
	else
		return 1 - (-2 * t + 2)^4 / 2
	end
end

return Easing
