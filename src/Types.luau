--!native
--!optimize 2
export type Destructor = () -> ()
export type Destructible =
    | Destructor
    | Instance
    | RBXScriptConnection
    | { Destroy: (self: any) -> () }

export type Lifetime = {
    --- Adds the item to the lifetime.
    --- @return A function which destroys the item and removes it from the lifetime
    AddItem: <T>(destructible: T & Destructible) -> (Destructor, T),

    --- Accepts a generic constructor that takes arguments and constructs the object.
    --- @return A function which destroys the item and removes it from the lifetime
    --- @return The constructed object
    New: <T, A...>(constructor: (A...) -> T & Destructible) -> (Destructor, T),
    --- Accepts a lifetime constructor that takes a lifetime and arguments and constructs the object.
    --- @return A function which destroys the item and removes it from the lifetime
    --- @return The constructed value
    For: <T, A...>(constructor: (lifetime: Lifetime, A...) -> T, A...) -> (Destructor, T),

    --- @return Whether or not this lifetime may outlive the other
    Outlives: (lifetime: Lifetime) -> boolean,
    --- Creates a new nested lifetime.
    --- @return A function which destroys the lifetime and removes it from the outer one
    --- @return The created lifetime
    Inner: () -> (Destructor, Lifetime),
    --- Puts this lifetime into the parent lifetime using its destructor.
    --- @error If the destructor does not belong to this lifetime
    Outer: (ownDestructor: Destructor, parent: Lifetime) -> (),
}

export type _Lifetime = Lifetime & {
    --- @private
    --- Marks that this lifetime outlives the given lifetime.
    _MarkOutlives: (lifetime: Lifetime) -> Destructor,
}

return nil