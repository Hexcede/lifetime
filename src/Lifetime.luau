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

local lifetimeOutlives = {}

local function Lifetime(): (Destructor, Lifetime)
    local destructors: {[Destructible]: Destructor} = {}

    local outlives: {[Lifetime]: true} = {}

    local self: _Lifetime

    local function Destroy()
        -- Get rid of destructor metadata
        lifetimesByDestructor[Destroy] = nil
        lifetimeDestructors[self] = nil

        -- Get rid of hierarchy metadata
        outlives = nil :: never
        lifetimeOutlives[self] = nil

        -- Get rid of the destructors
        local oldCleanups = destructors
        destructors = nil :: never

        -- Destroy everything
        for _destructible, destructor in oldCleanups do
            destructor()
        end
    end

    local ownDestructor = getDestructor(Destroy)

    local function Outlives(lifetime: Lifetime): boolean
        -- TODO: Implement a faster lookup

        if outlives[lifetime] then
            return true
        end

        for parent, _ in outlives do
            -- Don't call ourself
            if parent == self then
                continue
            end

            if parent.Outlives(lifetime) then
                return true
            end
        end

        return false
    end

    local function _MarkOutlives(lifetime: Lifetime): Eraser
        outlives[lifetime] = true

        return (lifetime.AddItem(function()
            if not outlives then
                return
            end

            outlives[lifetime] = nil
        end))
    end

    local function AddItem<T>(destructible: T & Destructible): (Eraser, T)
        local destructor = getDestructor(destructible)

        -- If there's a lifetime associated with this destructor, make sure that it doesn't already outlive this lifetime
        local lifetime = lifetimesByDestructor[destructor]

        if lifetime and lifetime.Outlives(self) then
            error("A Lifetime cannot outlive its parent")
        end

        local eraseOutlives = lifetime and _MarkOutlives(lifetime)

        destructors[destructible] = destructor

        local function erase()
            if eraseOutlives then
                eraseOutlives()()
            end

            destructors[destructible] = nil

            return destructor
        end

        return erase, destructible
    end

    local function Outer(destructor: Destructor, parent: Lifetime): Destructor
        assert(destructor == ownDestructor, "The destructor doesn't belong to this lifetime")

        if Outlives(parent) then
            error("A Lifetime cannot outlive its parent")
        end

        local eraseLifetime = parent.AddItem(ownDestructor)
        local eraseOutlives = (parent :: _Lifetime)._MarkOutlives(parent)

        local function cleanup()
            -- Remove outlives tag completely
            eraseOutlives()()

            -- Remove the lifetime from the target, but don't clean it up
            eraseLifetime()
        end

        return cleanup
    end

    local function Inner(): (Eraser, Lifetime)
        local cleanup, lifetime = Lifetime()

        local eraseLifetime = AddItem(cleanup)
        local eraseOutlives = _MarkOutlives(lifetime)

        local function erase()
            -- Remove outlives tag completely
            eraseOutlives()()

            return eraseLifetime()
        end

        return erase, lifetime
    end

    local function New<T, A...>(constructor: (A...) -> T & Destructible, ...: A...): (Eraser, T)
        return AddItem(constructor(...))
    end

    local function For<T, A...>(constructor: (lifetime: Lifetime, A...) -> T, ...: A...): (Eraser, T)
        local eraser, lifetime = Inner()

        return eraser, constructor(lifetime, ...)
    end

    self = {
        _MarkOutlives = _MarkOutlives,

        AddItem = AddItem,

        New = New,
        For = For,

        Outlives = Outlives,

        Inner = Inner,
        Outer = Outer,
    }

    -- A lifetime outlives itself during cleanup, because it isn't destroyed yet
    outlives[self] = true

    lifetimesByDestructor[ownDestructor] = self

    lifetimeOutlives[self] = outlives
    lifetimeDestructors[self] = ownDestructor

    return ownDestructor, self
end

return Lifetime