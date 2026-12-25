#!/usr/bin/env python3
"""Downloads free music and sound effects (CC0 / CC-BY) from OpenGameArt.org into assets/audio/
and writes manifest.json (logical sound name -> files) plus CREDITS.txt. Never fails the build."""
import io, json, os, re, sys, urllib.request, zipfile

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
UA = {"User-Agent": "Mozilla/5.0 (zhs-game build; github.com/netparadis/zhs-game)"}
OGA = "https://opengameart.org"
AUDIO = (".ogg", ".mp3", ".wav")

SOURCES = [
    # key, page, pick-regex (None = everything), credit
    ("music_menu", "/content/vampires-piano", r"\.mp3$", "Vampire's Piano - TAD"),
    ("music_level", "/content/fantasy-music-the-eternal-sands", r"\.ogg$", "The Eternal Sands - HitCtrl"),
    ("music_duel", "/node/86774", r"\.(ogg|mp3)$", "Dark mysterious loop - isaiah658"),
    ("hits", "/content/37-hitspunches", None, "37 hits/punches - Independent.nu"),
    ("rpg", "/node/21999", None, "RPG Audio - Kenney"),
    ("ui", "/content/51-ui-sound-effects-buttons-switches-and-clicks", None, "UI sound effects - Kenney"),
    ("coin", "/node/31038", None, "Level up, power up, Coin get"),
    ("swish", "/content/swishes-sound-pack", None, "Swishes Sound Pack"),
    ("pain", "/content/11-male-human-paindeath-sounds", None, "11 male human pain/death sounds"),
    ("guns", "/content/chaingun-pistol-rifle-shotgun-shots", None, "Chaingun, pistol, rifle, shotgun shots"),
    ("warp", "/content/warp-sound-1", None, "Warp sound 1"),
    ("door", "/content/door-open-door-close-set", None, "Door Open, Door Close Set"),
]

# logical name -> list of (source key or None, filename regex), first match wins; up to N files
MAP = {
    "step": [("rpg", r"footstep0\d"), (None, r"footstep|step")],
    "coin": [("rpg", r"handleCoins"), ("coin", r"coin"), (None, r"coin")],
    "click": [("ui", r"click\d"), ("ui", r"click"), ("rpg", r"metalClick")],
    "hover": [("ui", r"rollover\d"), ("ui", r"mouserelease")],
    "open": [("rpg", r"bookOpen"), ("ui", r"switch1\b|switch1\.")],
    "close": [("rpg", r"bookClose"), ("ui", r"switch2\b|switch2\.")],
    "hit": [("hits", r".")],
    "swing": [("swish", r"."), ("rpg", r"cloth\d")],
    "hurt": [("pain", r"pain|hurt|grunt|."), ("hits", r".")],
    "gate": [("door", r"open"), ("rpg", r"doorOpen|creak")],
    "lever": [("rpg", r"metalLatch|metalPot|metalClick"), ("ui", r"switch3")],
    "portal": [("warp", r".")],
    "shot": [("guns", r"pistol"), ("guns", r".")],
    "ok": [("coin", r"power|level|rise"), ("ui", r"switch1[0-9]")],
    "fail": [("ui", r"error|switch3[0-9]"), ("coin", r"alarm|hit")],
    "whoosh": [("swish", r".")],
}


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def main():
    os.makedirs(OUT, exist_ok=True)
    files = {}      # key -> [relative paths]
    credits = []
    for key, page, pick, credit in SOURCES:
        try:
            html = get(OGA + page).decode("utf-8", "replace")
        except Exception as e:
            print("! page", page, e)
            continue
        lic = "CC0" if "publicdomain/zero" in html else ("CC-BY 3.0" if "licenses/by/3.0" in html else ("CC-BY 4.0" if "licenses/by/4.0" in html else None))
        if not lic:
            print("! no free licence found on", page, "- skipped")
            continue
        links = sorted(set(re.findall(r'href="(https?://opengameart\.org/sites/default/files/[^"]+)"', html)))
        links = [l for l in links if l.lower().split("?")[0].endswith(AUDIO + (".zip",))]
        if pick:
            links = [l for l in links if re.search(pick, l, re.I)][:1]
        got = []
        d = os.path.join(OUT, key)
        os.makedirs(d, exist_ok=True)
        for l in links[:6]:
            name = re.sub(r"[^A-Za-z0-9_.-]", "_", urllib.request.unquote(l.split("/")[-1]))
            try:
                data = get(l.replace(" ", "%20"))
            except Exception as e:
                print("! file", l, e)
                continue
            if len(data) > 30_000_000:
                continue
            if name.lower().endswith(".zip"):
                try:
                    z = zipfile.ZipFile(io.BytesIO(data))
                    for n in z.namelist():
                        if n.lower().endswith(AUDIO) and "__MACOSX" not in n:
                            fn = re.sub(r"[^A-Za-z0-9_.-]", "_", os.path.basename(n))
                            open(os.path.join(d, fn), "wb").write(z.read(n))
                            got.append(f"{key}/{fn}")
                except Exception as e:
                    print("! zip", name, e)
            else:
                open(os.path.join(d, name), "wb").write(data)
                got.append(f"{key}/{name}")
        files[key] = sorted(got)
        if got:
            credits.append(f"{credit} ({lic}) - {OGA}{page}")
        print(f"{key}: {lic}, {len(got)} files:", " ".join(os.path.basename(g) for g in got)[:1500])
    manifest = {}
    for name, rules in MAP.items():
        for src, rx in rules:
            pool = files.get(src, []) if src else [f for v in files.values() for f in v]
            hit = [f for f in pool if re.search(rx, os.path.basename(f), re.I) and os.path.getsize(os.path.join(OUT, f)) < 1_500_000]
            if hit:
                manifest[name] = hit[:6]
                break
    for k in ("music_menu", "music_level", "music_duel"):
        if files.get(k):
            manifest[k] = files[k][:1]
    # drop unused files so the APK stays small
    used = {f for v in manifest.values() for f in v}
    for v in files.values():
        for f in v:
            if f not in used:
                os.remove(os.path.join(OUT, f))
    json.dump(manifest, open(os.path.join(OUT, "manifest.json"), "w"), indent=1)
    open(os.path.join(OUT, "CREDITS.txt"), "w").write("\n".join(credits) + "\n")
    print("MANIFEST", json.dumps(manifest))
    print("CREDITS\n" + "\n".join(credits))


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print("audio fetch failed:", e)
