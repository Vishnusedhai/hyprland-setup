# Phone link (Android, KDE Connect)

1. Install **KDE Connect** on your phone (Play Store or F-Droid). PC and phone must be on the same Wi-Fi.
2. On the PC press `Super + Space`, type `>pair` and pick **Pair a phone**, then accept on the phone.
3. On the phone, allow the **Notification sync** plugin (and **Telephony** for calls).

What you get:

- phone notifications in the island, with the real app name (WhatsApp, Messenger …) and a phone mark;
- an **incoming call** pill in the island with mute and dismiss;
- the phone's battery in the bar (click: phone actions, right-click: ring it);
- `>send` in search: send files, `>clipboard` send the clipboard, `>ring` find your phone;
- the phone's media controls (Spotify, YouTube Music …) appear in the island's player.

If the phone doesn't show up: the firewall must allow ports 1714–1764 (TCP and UDP). `install.sh` opens them when
`ufw` or `firewalld` is running. `doctor.sh` shows whether the KDE Connect daemon is running.
