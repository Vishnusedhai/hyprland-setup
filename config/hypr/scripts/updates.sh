#!/usr/bin/env bash
# Update checker: never runs pacman -Sy, only reads. Writes ~/.cache/hyprisland/updates.json for the bar.
# A systemd user timer runs `updates.sh check` at boot and every 3 hours (hyprisland-updates.timer).
#   updates.sh check [--nosync]   look for repo + AUR updates and Arch news, write the JSON
#   updates.sh run                open a terminal and update (then re-check)
#   updates.sh news               open the newest important Arch news item
#   updates.sh dismiss            mark the current news as read
source "$(dirname "$0")/common.sh"
OUT="$CACHE/updates.json"
NEWS="$CACHE/arch-news.xml"
SEEN="$CACHE/news-dismissed"
export CHECKUPDATES_DB="${CHECKUPDATES_DB:-$CACHE/checkup-db}"   # /tmp is wiped by every power cut
PACLOG="${PACLOG:-/var/log/pacman.log}"
NEWS_URL="${NEWS_URL:-https://archlinux.org/feeds/news/}"
mkdir -p "$CACHE" "$CHECKUPDATES_DB"

check() {
    local nosync=${1:-} repo rc aur="" online=1 prev_count=0 prev_imp=0
    [[ -f $OUT ]] && read -r prev_count prev_imp < <(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("count",0), d.get("importantNews",0))' "$OUT" 2>/dev/null || echo "0 0")

    repo=$(checkupdates ${nosync:+--nosync} 2>/dev/null); rc=$?
    # 0 = updates, 2 = none, anything else = could not sync (offline, mirror down)
    if (( rc != 0 && rc != 2 )); then
        online=0
        repo=$(checkupdates --nosync 2>/dev/null) || repo=""
    fi
    if (( online )); then
        if command -v yay >/dev/null; then aur=$(timeout 60 yay -Qua 2>/dev/null)
        elif command -v paru >/dev/null; then aur=$(timeout 60 paru -Qua 2>/dev/null); fi
        # news feed: conditional GET, keep the old copy when offline
        curl -fsS --max-time 15 ${NEWS:+-z "$NEWS"} -o "$NEWS.tmp" "$NEWS_URL" 2>/dev/null && [[ -s $NEWS.tmp ]] \
            && mv -f "$NEWS.tmp" "$NEWS"
        rm -f "$NEWS.tmp"
    fi

    python3 - "$OUT" "$NEWS" "$PACLOG" "$SEEN" "$online" "$prev_count" "$prev_imp" "$repo" "$aur" <<'PY'
import json, os, re, sys, time, email.utils, xml.etree.ElementTree as ET
out, news, paclog, seen_f, online, prev_count, prev_imp = sys.argv[1:8]
repo_txt, aur_txt = sys.argv[8], sys.argv[9]
def parse(txt):
    rows = []
    for l in txt.splitlines():
        m = re.match(r"(\S+)\s+(\S+)\s+->\s+(\S+)", l.strip())
        if m: rows.append({"name": m.group(1), "old": m.group(2), "new": m.group(3)})
    return rows
repo, aur = parse(repo_txt), parse(aur_txt)
# last full upgrade, from pacman's log: [2026-12-04T21:30:01+0545] [PACMAN] starting full system upgrade
last = 0
try:
    for l in open(paclog, errors="ignore"):
        if "starting full system upgrade" in l:
            m = re.match(r"\[([^\]]+)\]", l)
            if m:
                ts = m.group(1)
                try:
                    from datetime import datetime
                    last = datetime.strptime(ts, "%Y-%m-%dT%H:%M:%S%z").timestamp()
                except Exception: pass
except Exception: pass
seen = set()
try: seen = set(l.strip() for l in open(seen_f) if l.strip())
except Exception: pass
IMPORTANT = re.compile(r"manual intervention|requires|breaking|action required|malicious|must be|replaced by|before upgrading", re.I)
items = []
try:
    root = ET.parse(news).getroot()
    for it in root.iter("item"):
        title = (it.findtext("title") or "").strip()
        link = (it.findtext("link") or "").strip()
        pub = it.findtext("pubDate") or ""
        try: ts = email.utils.parsedate_to_datetime(pub).timestamp()
        except Exception: ts = 0
        items.append({"title": title, "link": link, "date": int(ts),
                      "important": bool(IMPORTANT.search(title)), "unread": ts > last and link not in seen})
except Exception: pass
items.sort(key=lambda x: -x["date"])
items = items[:10]
imp = sum(1 for i in items if i["important"] and i["unread"])
prev = {}
try: prev = json.load(open(out))
except Exception: pass
stale = online != "1"
data = {
    "checkedAt": int(time.time()) if not stale else prev.get("checkedAt", 0),
    "stale": stale,
    "repo": repo, "aur": aur if not stale else prev.get("aur", []),
    "news": items, "importantNews": imp,
}
data["count"] = len(data["repo"]) + len(data["aur"])
tmp = out + ".tmp"
json.dump(data, open(tmp, "w"), indent=1)
os.replace(tmp, out)
print(data["count"], imp, int(prev_count), int(prev_imp))
PY
}

case ${1:-check} in
    check)
        read -r count imp prev_count prev_imp < <(check "${2:-}") || exit 0
        # tell the user only when something new shows up
        if (( imp > prev_imp )); then
            notify "Arch news needs a look" "Read it before updating (click the update button)" dialog-warning
        elif (( count > 0 && prev_count == 0 )); then
            notify "Updates available" "$count package$( ((count > 1)) && echo s)" download
        fi ;;
    run)
        term=$(command -v kitty || command -v ghostty || echo xterm)
        "$term" -e bash -c "'$SCRIPTS/update.sh'; '$0' check --nosync" & disown ;;
    news)
        link=$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); n=[i for i in d["news"] if i["important"] and i["unread"]] or d["news"]; print(n[0]["link"] if n else "https://archlinux.org/news/")' "$OUT" 2>/dev/null)
        xdg-open "${link:-https://archlinux.org/news/}" >/dev/null 2>&1 & disown ;;
    dismiss)
        python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); [print(i["link"]) for i in d["news"]]' "$OUT" >> "$SEEN" 2>/dev/null
        sort -u "$SEEN" -o "$SEEN"; check --nosync >/dev/null ;;
    *) sed -n '2,8p' "$0"; exit 1 ;;
esac
