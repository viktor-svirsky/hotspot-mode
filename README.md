# hotspot-mode

One-click pause for the upload-heavy macOS sync daemons that murder ping on a
tethered hotspot. SwiftBar plugin + CLI toggle. No sudo, no kernel features.

```
hotspot-mode on        # SIGSTOP iCloud / CloudKit / file provider / iTunes-cloud
hotspot-mode off       # SIGCONT them
hotspot-mode status    # off | on <daemons>
```

## Why this exists (and why it's not a rate limiter)

The obvious approach to hotspot bufferbloat is "cap the upload bandwidth at the
OS level." On macOS that historically meant `pf` + `dummynet`:

```
dnctl pipe 1 config bw 400Kbit/s
pfctl -a hotspot -f - <<< "dummynet out on en0 all pipe 1"
```

This **no longer works on macOS 26 (Tahoe).** `pfctl` still parses the rule
and increments evaluation counters, `dnctl` still configures pipes - but the
kernel never routes packets through them. `net.inet.ip.dummynet.searches`
stays at zero forever, and upload speed is unchanged.

ALTQ is gone too ("No ALTQ support in kernel"). Network Link Conditioner is
the only first-party shaper that still works, and it's GUI-only.

So this tool takes a different angle: instead of throttling traffic, **pause
the processes that generate it.** When you tether to a phone, the things that
saturate your upload are almost always background sync daemons:

- `bird` - iCloud Drive
- `cloudd` - CloudKit (Photos, Notes, etc.)
- `fileproviderd` - iCloud Drive file provider
- `itunescloudd` - Apple Music / iTunes Match sync

`SIGSTOP` freezes them; `SIGCONT` thaws them. Foreground work (browser,
Zoom, SSH) keeps running normally and now has the uplink to itself.

This is a heuristic, not a guarantee. If something else is uploading (a
`git push`, a `docker push`, a Slack file), it won't help. But for the most
common case - background sync silently filling the pipe - it works fine and
it works *today* on macOS 26.

## Install

```
git clone https://github.com/viktor-svirsky/hotspot-mode.git
cd hotspot-mode
./install.sh
```

Drops `hotspot-mode` into `~/.local/bin/` and the SwiftBar plugin into
`~/SwiftBarPlugins/` if that directory exists. No sudo, no system files.

Uninstall: `./uninstall.sh` (also resumes any daemons left paused).

## SwiftBar

After install, hit "Refresh All Plugins" in SwiftBar:

- `◌`  - inactive, daemons running normally
- `⏸` (orange) - hotspot mode active, daemons paused

Click to toggle. No password prompt because no privileges are needed.

## Configuration

| Variable | Default | Effect |
| --- | --- | --- |
| `HOTSPOT_MODE_DAEMONS` | `bird cloudd fileproviderd itunescloudd` | Space-separated list of process names to pause |
| `HOTSPOT_MODE_STATE_FILE` | `/tmp/hotspot-mode.state` | Where the paused-set is recorded |

To extend the pause-set to other tools, e.g. Dropbox or Google Drive,
override `HOTSPOT_MODE_DAEMONS` (or just kill those apps directly - they
don't `SIGCONT` cleanly because they're full apps, not background daemons).

## Caveats

- Heuristic. If your `git push` is what's flooding the link, this won't help.
- The pause list is iCloud-centric. If you don't use iCloud, the toggle has
  little effect.
- Resuming via `off` is best-effort: it tries the daemons in your state
  file AND every name in `HOTSPOT_MODE_DAEMONS` (belt + suspenders). If
  iCloud sync isn't behaving after `off`, run `killall -CONT bird cloudd
  fileproviderd itunescloudd` and/or restart the affected app.
- macOS may auto-restart paused daemons after long suspensions; that's
  fine, the next `off` is a no-op for that name.

## Companion: macOS Low Data Mode

Pair this with macOS's per-network Low Data Mode for best results:
**System Settings → Wi-Fi → (your hotspot) → Details → Low Data Mode**.
That tells the OS to defer background traffic system-wide; `hotspot-mode`
adds a hard "stop now" override for the noisy daemons.

## Tests

```
bats test/
```

25 tests. `killall` is mocked, so the suite runs without touching any real
processes and needs no privileges.

## License

MIT.
