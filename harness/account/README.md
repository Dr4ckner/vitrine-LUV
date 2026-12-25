# What the mod keeps of one account

Another account can sign in on the same phone. `check.py` compiles, from the sources, the functions that keep three such
things over small stand-ins for Spotify and the settings store, and runs each case as a launch of its own:

- **The DJ's queue** (`DJQueueState.inc`): songs moved among the DJ's rows are queued by hand again after a launch, but not
  in another account's queue, also when Spotify says who is signed in only after its first state. With no account known, then
  or now, they are queued as before.
- **Home's shelves** (`HomeShelves.m`): Mod Settings lists the shelves of the account that is signed in. A list stored
  before it had an account goes to the first one seen.
- **Plays from other devices** (`OtherDevices.m`): Spotify is asked at most once an hour for one account, and at once for
  another.

    python3 harness/account/check.py
