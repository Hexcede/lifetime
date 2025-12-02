--!native
--!optimize 2
local Types = require(script.Types)

export type Destructor = Types.Destructor

export type Destructible = Types.Destructible
export type Eraser = Types.Eraser

export type Lifetime = Types.Lifetime

local getDestructor = require(script.getDestructor)
local Lifetime = require(script.Lifetime)

local Lifetimes = {
    getDestructor = getDestructor,

    Lifetime = Lifetime,
}

return Lifetimes