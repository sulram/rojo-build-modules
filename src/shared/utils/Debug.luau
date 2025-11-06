local Debug = {}

-- Global debug flag that can be toggled
Debug.IsEnabled = true

-- Function to print debug messages only when debugging is enabled
function Debug.print(...)
    if Debug.IsEnabled then
        print(...)
    end
end

-- Function to print debug messages only when both global and file debugging are enabled
function Debug.fileprint(fileFlag, ...)
    if Debug.IsEnabled and fileFlag then
        print(...)
    end
end

-- Enable debug printing
function Debug.enable()
    Debug.IsEnabled = true
end

-- Disable debug printing
function Debug.disable()
    Debug.IsEnabled = false
end

return Debug 