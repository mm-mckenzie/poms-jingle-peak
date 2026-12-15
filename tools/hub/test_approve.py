#!/usr/bin/env python3
"""Tests for approve.py. Run: python3 tools/hub/test_approve.py"""
import base64, json, os, re, sys, unittest, zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import approve  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))


def make_code(level):
    c = zlib.compressobj(9, zlib.DEFLATED, -15)
    raw = c.compress(json.dumps(level).encode()) + c.flush()
    return "PJP1:" + base64.b64encode(raw).decode().replace("+", "-").replace("/", "_").rstrip("=")


def level(**change):
    l = {"name": "From Python", "theme": "woods", "music": "woods", "width": 20, "height": 12,
         "tiles": ["." * 20] * 10 + ["#" * 20] * 2, "things": [{"type": "peppermint", "at": [5, 3]}], "ropes": [],
         "start": [1, 2], "goal": [18, 2], "beaten": True}
    l.update(change)
    return l


def body(code, nick="pom_fan"):
    return f"### Nickname\n\n{nick}\n\n### Level code\n\n{code}\n"


class Approve(unittest.TestCase):
    def refused(self, b, issue=1, index=None, why=""):
        with self.assertRaises(approve.Refused, msg=why):
            approve.approve(b, issue, index or [])

    def test_good_code_added(self):
        index, msg = approve.approve(body(make_code(level())), 7, [{"id": 3, "code": "PJP1:old"}])
        self.assertEqual(index[0], {"id": 7, "name": "From Python", "maker": "pom_fan", "theme": "woods", "code": make_code(level())})
        self.assertEqual(index[1]["id"], 3)
        self.assertIn("From Python", msg)

    def test_swift_code_reads(self):
        with open(os.path.join(HERE, "fixtures", "swift_code.txt")) as f:
            l = approve.decode(f.read())
        self.assertEqual((l["name"], l["width"], len(l["ropes"])), ("From Swift", 24, 1))

    def test_python_code_matches_swift_fixture(self):
        with open(os.path.join(ROOT, "Tests", "HubFixtures.swift")) as f:
            self.assertIn(make_code(level()), f.read())

    def test_bad_codes_refused(self):
        good = make_code(level())
        for code, why in [("", "empty"), ("hello", "not a code"), (good[: len(good) // 2], "cut short"),
                          ("PJP2:" + good[5:], "wrong prefix"), ("PJP1:" + "A" * 70000, "too long"),
                          (good + "!", "odd letters"),
                          (make_code(level(width=401, tiles=["." * 401] * 12)), "too wide"),
                          (make_code(level(things=[{"type": "crookedStar", "at": [1, 1]}])), "unknown kind"),
                          (make_code(level(things=[{"type": "peppermint", "at": [99, 1]}])), "outside"),
                          (make_code(level(things=[{"type": "peppermint", "at": [1, 1]}] * 601)), "too many"),
                          (make_code(level(things=[{"type": "goldenOrnament", "at": [i, 3]} for i in range(4)])), "4 ornaments"),
                          (make_code(level(tiles=["Z" * 20] * 12)), "bad tiles"),
                          (make_code(level(theme="space")), "bad look"),
                          (make_code(level(width=20.5)), "fractional size"),
                          (make_code(level(things=[{"type": "seal", "at": [1, 1], "props": {"script": 1}}])), "odd props"),
                          (make_code(level(ropes=[{"kind": "climb", "at": [1, 5], "length": 99}])), "long rope"),
                          (make_code([1, 2]), "not an object")]:
            self.refused(body(code), why=why)
        bomb = zlib.compressobj(9, zlib.DEFLATED, -15)
        raw = bomb.compress(b'{"name": "' + b"a" * 5_000_000 + b'"}') + bomb.flush()
        self.refused(body("PJP1:" + base64.b64encode(raw).decode().replace("+", "-").replace("/", "_").rstrip("=")), why="zip bomb")

    def test_huge_numbers_refused_not_crashed(self):
        for change in [dict(width=10**400), dict(start=[10**400, 2]), dict(things=[{"type": "seal", "at": [1, 1], "props": {"range": 10**400}}])]:
            self.refused(body(make_code(level(**change))), why=str(list(change)))

    def test_bad_names_refused(self):
        for name in ["", "   ", "x" * 31, "<script>", "Shit Hill", "f.u.c.k"]:
            self.refused(body(make_code(level(name=name))), why=name)
        for nick in ["", "a" * 25, "bad<nick>", "Bitch"]:
            self.refused(body(make_code(level()), nick=nick), why=nick)

    def test_kind_names_allowed(self):
        for name in ["Peacock Pass", "Skill Jump", "Snow & Ice!", "Chateau", "Élan"]:
            approve.approve(body(make_code(level(name=name))), 1, [])

    def test_unbeaten_or_unfinished_refused(self):
        self.refused(body(make_code(level(beaten=False))), why="not beaten")
        self.refused(body(make_code(level(goal=None))), why="no finish")

    def test_duplicate_refused(self):
        code = make_code(level())
        self.refused(body(code), index=[{"id": 2, "code": code}], why="same code")
        self.refused(body(make_code(level(name="Other"))), issue=2, index=[{"id": 2, "code": code}], why="same issue")

    def test_index_stays_short(self):
        index = [{"id": i, "code": f"c{i}"} for i in range(1000, 1500)]
        new, _ = approve.approve(body(make_code(level())), 1, index)
        self.assertEqual((len(new), new[0]["id"], new[-1]["id"]), (500, 1, 1498))

    def test_form_reading(self):
        f = approve.read_form("### Nickname\r\n\r\n_No response_\r\n\r\n### Level code\r\n\r\nPJP1:abc\r\n")
        self.assertEqual(f, {"nickname": "", "level code": "PJP1:abc"})

    def test_limits_match_the_game(self):
        with open(os.path.join(ROOT, "Sources", "Core", "Maker.swift")) as f:
            swift = f.read()
        def swift_set(name):
            m = re.search(rf"static let {name}[^=]*= \[(.*?)\]", swift, re.S)
            return set(re.findall(r'"([^"]+)"', m.group(1)))
        self.assertEqual(swift_set("kinds"), approve.KINDS)
        self.assertEqual(swift_set("looks"), approve.LOOKS)
        self.assertEqual(swift_set("tunes"), approve.TUNES)
        self.assertEqual(swift_set("propKeys"), approve.PROP_KEYS)
        self.assertEqual(set(re.search(r'tileChars: Set<Character> = \[(.*?)\]', swift).group(1).replace('"', "").replace(",", "").replace(" ", "")), approve.TILES)
        for k, v in {"minWidth": approve.MIN_W, "maxWidth": approve.MAX_W, "minHeight": approve.MIN_H, "maxHeight": approve.MAX_H,
                     "maxThings": approve.MAX_THINGS, "maxRopes": approve.MAX_ROPES, "maxOrnaments": approve.MAX_ORNAMENTS,
                     "maxCode": approve.MAX_CODE, "maxName": approve.MAX_NAME}.items():
            self.assertRegex(swift, rf"\b{k} = {v:_}\b" if v >= 10000 else rf"\b{k} = {v}\b", k)

    def test_command_line(self):
        import subprocess, tempfile
        with tempfile.TemporaryDirectory() as d:
            idx = os.path.join(d, "index.json")
            with open(idx, "w") as f:
                f.write("[]")
            env = dict(os.environ, HUB_BODY=body(make_code(level())))
            r = subprocess.run([sys.executable, os.path.join(HERE, "approve.py"), "--issue", "9", "--index", idx], env=env, capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            with open(idx) as f:
                self.assertEqual(json.load(f)[0]["id"], 9)
            env["HUB_BODY"] = body("hello")
            r = subprocess.run([sys.executable, os.path.join(HERE, "approve.py"), "--issue", "10", "--index", idx], env=env, capture_output=True, text=True)
            self.assertEqual(r.returncode, 1)
            self.assertIn("isn't a level code", r.stdout)
            with open(idx) as f:
                self.assertEqual(len(json.load(f)), 1)


if __name__ == "__main__":
    unittest.main()
