#!/usr/bin/env python3
"""Checks a level sent to the community hub and, if it's fine, adds it to hub/index.json.

Run by .github/workflows/hub.yml when the owner labels an issue "approved":
    HUB_BODY="<issue body>" python3 tools/hub/approve.py --issue 12 --index hub/index.json
Prints a message for the issue. Exit 0: added. Exit 1: refused (the message says why).
The limits match MakerLevel.from(code:) in Sources/Core/Maker.swift; test_approve.py checks they stay the same.
"""
import argparse, base64, json, math, os, re, sys, zlib

PREFIX = "PJP1:"
MAX_CODE, MAX_JSON = 60_000, 2_000_000
MIN_W, MAX_W, MIN_H, MAX_H = 20, 400, 12, 30
MAX_THINGS, MAX_ROPES, MAX_ORNAMENTS, MAX_NAME = 600, 100, 3, 30
MAX_LEVELS, MAX_NICK = 500, 24
TILES = set(".#I=^F")
KINDS = {"peppermint", "goldenOrnament", "powerupGift", "checkpoint", "marshmallow", "cocoa",
         "grumpyGift", "hollyHedgehog", "jingleBat", "fruitcakeBlob", "nutcracker", "penguin", "squirrel", "gloomling", "tangle",
         "seal", "snowHare", "toySoldier", "tapeBug"}
LOOKS = {"village", "caverns", "woods", "ridge", "boughs", "frost", "lights", "frozenSea", "tundra", "aurora", "gates", "wrapping", "hangar"}
TUNES = {"village", "caverns", "woods", "ridge", "toyworks", "summit", "boughs", "candles", "hollow", "lights", "frost",
         "crown", "frozenSea", "tundra", "aurora", "flight", "gates", "wrapping", "hangar"}
PROP_KEYS = {"power", "index", "facing", "range"}
NAME_EXTRA = set(" '!?.,-&")
# A small list: names are read by children. The owner still reads every level before approving it.
BAD_WORDS = {"fuck", "shit", "bitch", "cunt", "dick", "cock", "pussy", "bastard", "slut", "whore", "nazi", "porn", "sex", "fucking", "shitty"}
# Caught even inside other words or with gaps ("f.u.c.k"): only words that don't hide inside harmless ones.
BAD_ANYWHERE = {"fuck", "shit", "cunt", "bitch", "whore", "nazi"}


class Refused(Exception):
    pass


def decode(code):
    """The level inside a share code, or Refused."""
    code = (code or "").strip()
    if len(code) > MAX_CODE or not code.startswith(PREFIX):
        raise Refused("That isn't a level code (it should start with PJP1:).")
    b64 = code[len(PREFIX):].replace("-", "+").replace("_", "/")
    if not re.fullmatch(r"[A-Za-z0-9+/]*", b64):
        raise Refused("The level code has letters in it that don't belong. Copy it again from the game.")
    b64 += "=" * (-len(b64) % 4)
    try:
        packed = base64.b64decode(b64, validate=True)
        d = zlib.decompressobj(-15)
        raw = d.decompress(packed, MAX_JSON + 1)
        if len(raw) > MAX_JSON or d.unconsumed_tail:
            raise Refused("That level is far too big.")
        level = json.loads(raw.decode("utf-8"))
    except Refused:
        raise
    except Exception:
        raise Refused("The level code is broken or cut short. Copy it again from the game.")
    check_level(level)
    return level


def is_int(v):
    return isinstance(v, int) and not isinstance(v, bool) and abs(v) < 10**9


def is_num(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return False
    try:
        return math.isfinite(v) and abs(v) < 1e9
    except OverflowError:                        # an integer far too big to be a float
        return False


def name_ok(n):
    return isinstance(n, str) and n.strip() != "" and len(n) <= MAX_NAME and all(c.isalnum() or c in NAME_EXTRA for c in n)


def clean_words(text):
    words = re.split(r"[^a-z0-9]+", text.lower())
    squashed = re.sub(r"[^a-z]", "", text.lower())
    return not any(w in BAD_WORDS for w in words) and not any(b in squashed for b in BAD_ANYWHERE)


def check_level(l):
    if not isinstance(l, dict):
        raise Refused("That isn't a level.")
    w, h = l.get("width"), l.get("height")
    if not (is_int(w) and is_int(h) and MIN_W <= w <= MAX_W and MIN_H <= h <= MAX_H):
        raise Refused("The level is the wrong size.")
    tiles = l.get("tiles")
    if not (isinstance(tiles, list) and len(tiles) == h and all(isinstance(r, str) and len(r) == w and set(r) <= TILES for r in tiles)):
        raise Refused("The level's ground is broken.")
    if not name_ok(l.get("name")):
        raise Refused("The level needs a name made of letters and numbers (30 at most).")
    if l.get("theme") not in LOOKS or l.get("music") not in TUNES:
        raise Refused("The level's look or music isn't one the game has.")
    if not isinstance(l.get("beaten"), bool):
        raise Refused("That isn't a level.")

    def inside(a):
        return isinstance(a, list) and len(a) == 2 and all(is_num(v) for v in a) and 0 <= a[0] < w and 0 <= a[1] < h

    for key in ("start", "goal"):
        if l.get(key) is not None and not inside(l[key]):
            raise Refused("The level's start or finish is outside it.")
    things, ropes = l.get("things"), l.get("ropes")
    if not (isinstance(things, list) and isinstance(ropes, list) and len(things) <= MAX_THINGS and len(ropes) <= MAX_ROPES):
        raise Refused("The level has too many things in it.")
    for t in things:
        if not (isinstance(t, dict) and t.get("type") in KINDS and inside(t.get("at"))):
            raise Refused("The level has something in it the maker doesn't offer.")
        props = t.get("props")
        if props is not None:
            if not isinstance(props, dict) or not all(k in PROP_KEYS and is_num(v) and abs(v) <= 1000 for k, v in props.items()):
                raise Refused("The level has something odd in it.")
    if sum(1 for t in things if t["type"] == "goldenOrnament") > MAX_ORNAMENTS:
        raise Refused("A level can hold 3 golden ornaments at most.")
    for r in ropes:
        if not (isinstance(r, dict) and r.get("kind") == "climb" and inside(r.get("at")) and is_num(r.get("length")) and 1 <= r["length"] <= h):
            raise Refused("The level has a broken rope.")


def read_form(body):
    """The answers in a GitHub issue form: {heading: text}."""
    out, heading, lines = {}, None, []
    for line in (body or "").replace("\r\n", "\n").split("\n"):
        m = re.match(r"^###\s+(.*?)\s*$", line)
        if m:
            if heading is not None:
                out[heading] = "\n".join(lines).strip()
            heading, lines = m.group(1).lower(), []
        elif heading is not None:
            lines.append(line)
    if heading is not None:
        out[heading] = "\n".join(lines).strip()
    return {k: ("" if v == "_No response_" else v) for k, v in out.items()}


def approve(body, issue, index):
    """The index with this level added at the front, and the message for the issue."""
    form = read_form(body)
    code = re.sub(r"\s+", "", form.get("level code", "")).strip("`")
    nick = form.get("nickname", "").strip()
    level = decode(code)
    if not level.get("beaten"):
        raise Refused("This level hasn't been beaten by its maker yet. Finish it once in Maker World, then share it again.")
    if level.get("start") is None or level.get("goal") is None:
        raise Refused("This level needs a Start and a Finish.")
    if not (1 <= len(nick) <= MAX_NICK and re.fullmatch(r"[A-Za-z0-9 _.\-]+", nick)):
        raise Refused("Please use a nickname of letters and numbers (24 at most). Never use your real name.")
    if not clean_words(level["name"]) or not clean_words(nick):
        raise Refused("Please choose a kinder name for the level or the nickname.")
    if any(e.get("code") == code for e in index):
        raise Refused("This level is already in the hub.")
    if any(e.get("id") == issue for e in index):
        raise Refused("A level from this issue is already in the hub.")
    entry = {"id": issue, "name": level["name"].strip(), "maker": nick, "theme": level["theme"], "code": code}
    return ([entry] + index)[:MAX_LEVELS], f"Thank you! **{entry['name']}** is now in the community hub."


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--issue", type=int, required=True)
    a.add_argument("--index", default="hub/index.json")
    args = a.parse_args()
    with open(args.index) as f:
        index = json.load(f)
    try:
        index, message = approve(os.environ.get("HUB_BODY", ""), args.issue, index)
    except Refused as e:
        print(f"Sorry, this level couldn't go in the hub: {e}")
        return 1
    except Exception:                            # never leave the issue without an answer
        print("Sorry, this level couldn't go in the hub: something in it couldn't be read. Copy the code again from the game.")
        return 1
    with open(args.index, "w") as f:
        json.dump(index, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(message)
    return 0


if __name__ == "__main__":
    sys.exit(main())
