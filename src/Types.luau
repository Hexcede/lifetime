--!native
--!optimize 2
export type Destructor = () -> ()
export type Destructible =
    | Destructor
    | Instance
    | RBXScriptConnection
    | { Destroy: (self: any) -> () }

--- A function which erases an associated item from a lifetime, and returns a destructor function.
--- @return A destructor function for the item which cleans it up
export type Eraser = () -> Destructor

export type Lifetime = {
    --- Adds the item to the lifetime.
    --- @return An eraser function for the item. Removes it from the lifetime, and then returns the item's destructor function
    AddItem: <T>(destructible: T & Destructible) -> (Eraser, T),

    --- Accepts a generic constructor that takes arguments and constructs the object.
    --- @return An eraser function for the result
    --- @return The constructed object
    New: <T, A...>(constructor: (A...) -> T & Destructible) -> (Eraser, T),
    --- Accepts a lifetime constructor that takes a lifetime and arguments and constructs the object.
    --- @return An eraser function for the result
    --- @return The constructed value
    For: <T, A...>(constructor: (lifetime: Lifetime, A...) -> T, A...) -> (Eraser, T),

    --- @return Whether or not this lifetime may outlive the other
    Outlives: (lifetime: Lifetime) -> boolean,
    --- Creates a new nested lifetime.
    --- @return An eraser function for the created lifetime. Removes it from the outer lifetime, and then returns the inner lifetime's destructor
    --- @return The created lifetime
    Inner: () -> (Eraser, Lifetime),
    --- Puts this lifetime into the parent lifetime using its destructor.
    --- @error If the destructor does not belong to this lifetime
    --- @return A function which removes the lifetime from the parent without cleaning it up
    Outer: (ownDestructor: Destructor, parent: Lifetime) -> Destructor,
}

export type _Lifetime = Lifetime & {
    --- @private
    --- Marks that this lifetime outlives the given lifetime.
    --- @return An eraser for the tag
    _MarkOutlives: (lifetime: Lifetime) -> Eraser,
}

return nil