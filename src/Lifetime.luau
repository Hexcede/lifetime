--!native
--!optimize 2
local Types = require(script.Parent.Types)

type Destructor = Types.Destructor

type Destructible = Types.Destructible
type Eraser = Types.Eraser

type Lifetime = Types.Lifetime
type _Lifetime = Types._Lifetime

local getDestructor = require(script.Parent.getDestructor)

local lifetimesByDestructor = {}
local lifetimeDestructors = {}

local function Lifetime(): (Destructor, Lifetime)
    local destructors: {[Destructible]: Destructor} = {}

    local self: _Lifetime

    local function Destroy()
        -- Get rid of destructor metadata
        lifetimesByDestructor[Destroy] = nil
        lifetimeDestructors[self] = nil

        -- Get rid of the destructors
        local oldCleanups = destructors
        destructors = nil :: never

        -- Destroy everything
        for _destructible, destructor in oldCleanups do
            destructor()
        end
    end

    local ownDestructor = getDestructor(Destroy)

    local function AddItem<T>(destructible: T & Destructible): (Eraser, T)
        local destructor = getDestructor(destructible)

        destructors[destructible] = destructor

        local function erase()
            destructors[destructible] = nil

            return destructor
        end

        return erase, destructible
    end

    local function Outer(destructor: Destructor, parent: Lifetime): Destructor
        assert(destructor == ownDestructor, "The destructor doesn't belong to this lifetime")

        local eraseLifetime = parent.AddItem(ownDestructor)

        local function cleanup()
            -- Remove the lifetime from the target, but don't clean it up
            eraseLifetime()
        end

        return cleanup
    end

    local function Inner(): (Eraser, Lifetime)
        local cleanup, lifetime = Lifetime()

        local eraseLifetime = AddItem(cleanup)

        local function erase()
            return eraseLifetime()
        end

        return erase, lifetime
    end

    self = {
        AddItem = AddItem,

        Outlives = Outlives,

        Inner = Inner,
        Outer = Outer,
    }

    lifetimesByDestructor[ownDestructor] = self

    lifetimeOutlives[self] = outlives
    lifetimeDestructors[self] = ownDestructor

    return ownDestructor, self
end

return Lifetime