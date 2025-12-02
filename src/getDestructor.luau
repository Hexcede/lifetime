--!native
--!optimize 2
local Types = require(script.Parent.Types)

type Destructible = Types.Destructible
type Destructor = Types.Destructor

local WEAK_META = table.freeze({__mode = "kv"})

local destructors = setmetatable({}, WEAK_META)

local function getDestructor(destructible: Destructible): Destructor
    local destructor = destructors[destructible]

    if destructor then
        return destructor
    end

    if type(destructible) == "function" then
        local isCleaned = false

        -- Create a single use wrapper
        local function destructor()
            if isCleaned then
                return
            end

            destructors[destructor] = nil

            local destroy = destructible
            destructible = function()end

            destroy()
        end

        destructors[destructor] = destructor

        return destructor
    end

    if typeof(destructible) == "Instance" then
        local isCleaned = false

        local function destructor()
            if isCleaned then
                return
            end

            destructors[destructor] = nil

            destructible:Destroy()
        end

        destructors[destructor] = destructor

        return destructor
    end

    if typeof(destructible) == "RBXScriptConnection" then
        local isCleaned = false

        local function destructor()
            if isCleaned then
                return
            end

            destructors[destructor] = nil

            destructible:Disconnect()
        end

        destructors[destructor] = destructor

        return destructor
    end

    if type(destructible) == "table" then
        local isCleaned = false

        local function destructor()
            if isCleaned then
                return
            end

            destructors[destructor] = nil

            isCleaned = true
            destructible:Destroy()
        end

        destructors[destructor] = destructor

        return destructor
    end

    return destructible
end

return getDestructor