#!/usr/bin/env python3
"""Downloads free music and sound effects (CC0 / CC-BY) from OpenGameArt.org into assets/audio/
and writes manifest.json (logical sound name -> files) plus CREDITS.txt. Never fails the build."""
import io, json, os, re, shutil, subprocess, sys, urllib.request, zipfile

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
UA = {"User-Agent": "Mozilla/5.0 (zhs-game build; github.com/netparadis/zhs-game)"}
OGA = "https://opengameart.org"
AUDIO = (".ogg", ".mp3", ".wav")
CONVERT = (".flac", ".aif", ".aiff", ".m4a")


def store(d, key, fn, data, got):
    """Saves an audio file; converts formats Godot cannot import to .ogg with ffmpeg."""
    path = os.path.join(d, fn)
    open(path, "wb").write(data)
    if fn.lower().endswith(CONVERT):
        out = os.path.splitext(path)[0] + ".ogg"
        ok = shutil.which("ffmpeg") and subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", out]).returncode == 0
        os.remove(path)
        if not ok:
            return
        fn = os.path.basename(out)
    got.append(f"{key}/{fn}")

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
    "hit": [("hits", r"."), ("rpg", r"dropLeather|chop|handleSmallLeather")],
    "swing": [("swish", r"."), ("rpg", r"cloth\d")],
    "hurt": [("pain", r"."), ("rpg", r"clothBelt")],
    "gate": [("door", r"open"), ("rpg", r"doorOpen|creak")],
    "lever": [("rpg", r"metalLatch|metalPot|metalClick"), ("ui", r"switch3")],
    "portal": [("warp", r".")],
    "shot": [("guns", r"pistol|rifle"), ("guns", r".")],
    "ok": [("coin", r"power|level|rise"), ("ui", r"switch(2|3|4)\.")],
    "fail": [("ui", r"switch3[3-5]"), ("coin", r"alarm|hit")],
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
        alln = len(links)
        links = [l for l in links if l.lower().split("?")[0].endswith(AUDIO + CONVERT + (".zip", ".7z", ".rar"))]
        if not links:
            print("  (no audio links;", alln, "file links on page)")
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
                        if n.lower().endswith(AUDIO + CONVERT) and "__MACOSX" not in n:
                            store(d, key, re.sub(r"[^A-Za-z0-9_.-]", "_", os.path.basename(n)), z.read(n), got)
                except Exception as e:
                    print("! zip", name, e)
            elif name.lower().endswith(AUDIO + CONVERT):
                store(d, key, name, data, got)
            elif shutil.which("7z"):
                tmp = os.path.join(d, "_x")
                os.makedirs(tmp, exist_ok=True)
                arc = os.path.join(tmp, name)
                open(arc, "wb").write(data)
                subprocess.run(["7z", "x", "-y", "-o" + tmp, arc], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                for root, _dirs, fns in os.walk(tmp):
                    for fn in sorted(fns):
                        if fn.lower().endswith(AUDIO + CONVERT):
                            store(d, key, re.sub(r"[^A-Za-z0-9_.-]", "_", fn), open(os.path.join(root, fn), "rb").read(), got)
                shutil.rmtree(tmp, ignore_errors=True)
            else:
                print("  (skipped archive type)", name)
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
