# Calendar in the island

The dashboard (`Super + A`) shows your next two events next to the weather. They come from
[khal](https://khal.readthedocs.io), which reads calendars stored on your disk, so they also show during
power or internet cuts. [vdirsyncer](https://vdirsyncer.pimutils.org) keeps that copy in sync with Google
Calendar, iCloud, Nextcloud, Fastmail and other CalDAV servers. Both are installed by `install.sh`.

## 1. Sync (pick one)

**Google Calendar, iCloud, Nextcloud …** create `~/.config/vdirsyncer/config`:

```ini
[general]
status_path = "~/.local/share/vdirsyncer/status/"

[pair my_calendar]
a = "my_calendar_remote"
b = "my_calendar_local"
collections = ["from a"]

[storage my_calendar_local]
type = "filesystem"
path = "~/.local/share/calendars/"
fileext = ".ics"

[storage my_calendar_remote]
# Nextcloud / iCloud / Fastmail: type = "caldav" with url, username and an app password
# Google: type = "google_calendar" (see the vdirsyncer docs for the OAuth client id)
type = "caldav"
url = "https://example.com/remote.php/dav/"
username = "you"
password.fetch = ["command", "cat", "~/.config/vdirsyncer/password"]
```

Then run once: `vdirsyncer discover && vdirsyncer sync`. The island runs `vdirsyncer sync` every 15 minutes.

**No account?** Put any `.ics` file (exported from a phone or a website) into `~/.local/share/calendars/local/`.

## 2. khal

`~/.config/khal/config`:

```ini
[calendars]
[[my_calendars]]
path = ~/.local/share/calendars/*
type = discover

[locale]
timeformat = %H:%M
dateformat = %d %b
longdateformat = %d %b %Y
datetimeformat = %d %b %H:%M
longdatetimeformat = %d %b %Y %H:%M
```

Check it with `khal list today 7d`, then `~/.config/hypr/scripts/agenda.sh` should print your events as JSON.
