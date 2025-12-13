--!native
--!optimize 2
local Types = require(script.Parent.Types)

type Destructible = Types.Destructible
type Destructor = Types.Destructor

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
        -- If the lifetime is already destroyed, silently return
        if not self then
            return
        end

        -- Get rid of destructor metadata
        lifetimesByDestructor[Destroy] = nil
        lifetimeDestructors[self] = nil

        -- Get rid of hierarchy metadata
        outlives = nil :: never
        lifetimeOutlives[self] = nil

        -- Get rid of the destructors
        local oldCleanups = destructors
        destructors = nil :: never

        -- Remove self reference
        self = nil :: never

        -- Destroy everything
        for _destructible, destructor in oldCleanups do
            destructor()
        end
    end

    local ownDestructor = getDestructor(Destroy)

    local function Outlives(lifetime: Lifetime): boolean
        assert(self, "The lifetime is destroyed")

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

    local function _MarkOutlives(lifetime: Lifetime): Destructor
        outlives[lifetime] = true

        return (lifetime.AddItem(function()
            if not outlives then
                return
            end

            outlives[lifetime] = nil
        end))
    end

    local function AddItem<T>(destructible: T & Destructible): (Destructor, T)
        assert(self, "The lifetime is destroyed")

        local destructor = getDestructor(destructible)

        -- If there's a lifetime associated with this destructor, make sure that it doesn't already outlive this lifetime
        local lifetime = lifetimesByDestructor[destructor]

        if lifetime and lifetime.Outlives(self) then
            error("A Lifetime cannot outlive its parent")
        end

        local destroyOutlives = lifetime and _MarkOutlives(lifetime)

        destructors[destructible] = destructor

        local function destroy()
            if destroyOutlives then
                destroyOutlives()
            end

            if destructors then
                destructors[destructible] = nil
            end

            destructor()
        end

        return destroy, destructible
    end

    local function Outer(destructor: Destructor, parent: Lifetime): Destructor
        assert(self, "The lifetime is destroyed")
        assert(destructor == ownDestructor, "The destructor doesn't belong to this lifetime")

        if Outlives(parent) then
            error("A Lifetime cannot outlive its parent")
        end

        local destroyLifetime = parent.AddItem(ownDestructor)
        local destroyOutlives = (parent :: _Lifetime)._MarkOutlives(parent)

        local function destroy()
            destroyOutlives()
            destroyLifetime()
        end

        return destroy
    end

    local function Inner(): (Destructor, Lifetime)
        assert(self, "The lifetime is destroyed")

        local destroyInner, lifetime = Lifetime()

        local destroyLifetime = AddItem(destroyInner)
        local destroyOutlives = _MarkOutlives(lifetime)

        local function destroy()
            destroyOutlives()
            destroyLifetime()
        end

        return destroy, lifetime
    end

    local function New<T, A...>(constructor: (A...) -> T & Destructible, ...: A...): (Destructor, T)
        return AddItem(constructor(...))
    end

    local function For<T, A...>(constructor: (lifetime: Lifetime, A...) -> T, ...: A...): (Destructor, T)
        local destructor, lifetime = Inner()

        return destructor, constructor(lifetime, ...)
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