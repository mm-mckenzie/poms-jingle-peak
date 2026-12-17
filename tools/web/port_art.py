#!/usr/bin/env python3
"""One-shot: converts Sources/Game/Art/<Name>.swift into web/js/game/art/<Name>.js for hand finishing."""
import re, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from swift2js import convert

TILES = {'empty', 'solid', 'oneWay', 'ice', 'breakable', 'spikes', 'beltRight', 'beltLeft', 'frozen'}
PRELUDE = """// Ported from Sources/Game/Art/{name}.swift.
import {{ Color }} from '../engine/color.js';
import {{ CGPath, CGGradient }} from '../engine/cg.js';
import {{ tc }} from '../engine/texture.js';
import {{ P, S, R, V, rnd, range, CGAffineTransform }} from '../engine/geom.js';
import {{ Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite }} from '../engine/nodes.js';
import {{ A }} from '../engine/actions.js';
import {{ Palette, hex, hash2 }} from './Palette.js';
import {{ Tile }} from '../../core/TileMap.js';
import {{ Tuning }} from '../../core/Tuning.js';
{imports}
const {{ sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot }} = Math;

"""
def post(s):
    s = re.sub(r'^(\s+)(?!static\b|if\b|for\b|while\b|switch\b)(\w+)\(([^()]*)\) @@\{', r'\1function \2(\3) {', s, flags=re.M)
    s = s.replace('@@{', '{')
    s = re.sub(r'\bSKNode\(\)', 'new Node()', s)
    s = re.sub(r'\bSKLabelNode\(', 'new LabelNode(', s)
    s = re.sub(r'\bSKEmitterNode\(\)', 'new EmitterNode()', s)
    s = re.sub(r'\bSKSpriteNode\(', 'sprite(', s)
    s = re.sub(r'\bTextureCache\.shared\b', 'tc', s)
    s = re.sub(r'= \.(center|left|right|top|bottom|baseline)\b', r"= '\1'", s)
    s = re.sub(r'(?<![\w)\]])\.(drawsAfterEndLocation|drawsBeforeStartLocation)\b', r"'\1'", s)
    s = re.sub(r'\(\s*(\S+?)\.\.<(\S+?)\)\.map', r'range(\1, \2).map', s)
    s = re.sub(r'\.joined\(\)', ".join('')", s); s = re.sub(r'\.joined\(', '.join(', s)
    s = re.sub(r'(==|!=)\s*\.(\w+)', lambda m: f"{m.group(1)}= " + (f"Tile.{m.group(2)}" if m.group(2) in TILES else f"'{m.group(2)}'"), s)
    s = re.sub(r'(?<![=!<>])==(?!=)', '===', s); s = re.sub(r'!=(?!=)', '!==', s)
    s = re.sub(r'\bcase \.(\w+)', r"case '\1'", s)
    s = re.sub(r'(?<![\w)\]])\.zero\b', 'P(0, 0)', s)
    s = re.sub(r'\bweak let\b', 'let', s)
    s = re.sub(r'(,\s*\w+)\s*:\s*(?:CGFloat|Double|Int|Bool|String|SKColor|CGPoint)\??\s*=(?!=)', r'\1 =', s)
    s = re.sub(r'\.contains\(', '.includes(', s); s = re.sub(r'\.append\(', '.push(', s)
    s = s.replace('A.wait(', 'A.wait(')
    s = re.sub(r'(?<![\w)\]])\.(sequence|group|wait|fadeOut|fadeIn|fadeAlpha|moveBy|scale|rotate|removeFromParent|repeatForever|move|moveTo)\(', lambda m: 'A.' + {'scale': 'scaleTo', 'fadeAlpha': 'fadeAlphaTo', 'rotate': 'rotateBy', 'move': 'moveTo'}.get(m.group(1), m.group(1)) + '(', s)
    # static a = x, b = y  →  separate statics
    def split_static(m):
        from swift2js import split_top
        parts = split_top(m.group(2))
        if len(parts) < 2 or not all(re.match(r'\s*\w+\s*=', x) for x in parts): return m.group(0)
        return '\n'.join(m.group(1) + 'static ' + x.strip() for x in parts)
    s = re.sub(r'^(\s*)static ((?!get\b)\w+\s*=.*)$', split_static, s, flags=re.M)
    return s

if __name__ == '__main__':
    name = sys.argv[1]; imports = '\n'.join(sys.argv[2:])
    js = post(convert(open(f'Sources/Game/Art/{name}.swift').read()))
    os.makedirs('web/js/game/art', exist_ok=True)
    open(f'web/js/game/art/{name}.js', 'w').write(PRELUDE.format(name=name, imports=imports) + js)
