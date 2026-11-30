# wakeful

Keeps your Mac's display awake while Grok Bot is using the microphone, and restores normal sleep when it stops.

## Install

```
cd path/to/wakeful   # wherever you cloned or extracted it
./install.sh
```

Runs at login as the LaunchAgent `com.dw.wakeful`. Log: `~/Library/Logs/wakeful.log`.

## Uninstall

```
./uninstall.sh
```

Run this before moving the folder, then reinstall from the new location.

## Settings

| Variable           | Default    | Meaning                                          |
| ------------------ | ---------- | ------------------------------------------------ |
| `WAKEFUL_APP`      | `Grok Bot` | Process name to match (case-sensitive substring) |
| `WAKEFUL_INTERVAL` | `10`       | Seconds between checks                           |

Set them under `EnvironmentVariables` in the LaunchAgent plist.

## How it works

Every 10 seconds it reads `pmset -g assertions` for microphone (`audio-in`) holders. If one matches `WAKEFUL_APP`, it runs `caffeinate -d` until the mic is released.
