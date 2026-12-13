# Security

## Reporting a problem

Please report a security problem privately, not in a public issue: open the repository's
**Security** tab and choose **Report a vulnerability** (GitHub private vulnerability reporting).
Include the mod version, your UE4SS version, what you saw in `UE4SS.log` and how to reproduce it.

## What the mod can touch

The mod runs inside the game through UE4SS as Lua scripts. It changes weapon data in memory only.
It does not use the network or load code from outside its own folder. Anything it writes to disk
(such as a settings file) will be listed here when it is added.

## Supported versions

Only the latest release gets fixes.
