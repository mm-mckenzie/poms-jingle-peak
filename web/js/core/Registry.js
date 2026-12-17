// Port of ActorRegistry (Sources/Core/Actors.swift): actor kinds by name.
import { Tuning } from './Tuning.js';
import { Vec2 } from './Math.js';
import * as B from './ActorsBasic.js';
import * as M from './ActorsMore.js';
import * as N from './ActorsNorth.js';
import * as P from './Platforms.js';
import * as Bo from './Boss.js';
import * as G from './GloomSanta.js';
import { SnowLauncher } from './Lessons.js';

const types = {
  grumpyGift: B.GrumpyGift, hollyHedgehog: B.HollyHedgehog, jingleBat: B.JingleBat, fruitcakeBlob: B.FruitcakeBlob,
  fruitcakeCrumb: B.FruitcakeCrumb, peppermint: B.Peppermint, goldenOrnament: B.GoldenOrnament, powerupGift: B.PowerupGift,
  checkpoint: B.Checkpoint, goal: B.Goal, sign: B.Sign, windZone: B.WindZone, avalanche: B.Avalanche,
  fallingIcicle: B.FallingIcicle, giantSnowball: Bo.GiantSnowball, oldDrift: Bo.OldDrift, marshmallow: M.Marshmallow,
  cocoa: M.Cocoa, nutcracker: M.Nutcracker, candyShot: M.CandyShot, crumble: M.CrumbleStep, gondola: P.Gondola,
  twinkle: P.Twinkle, rideStar: P.Ride, toyTrain: P.Ride, cableCar: P.Ride, popper: M.Popper, bell: M.Bell, gate: M.Gate,
  snowLauncher: SnowLauncher, slush: M.Slush, penguin: M.Penguin, bauble: P.Bauble, candle: M.Candle, skyLantern: P.Ride,
  fairyLight: P.Twinkle, squirrel: M.Squirrel, pinecone: M.Pinecone, tangle: M.Tangle, gloomling: M.Gloomling,
  gloomTide: M.Slush, crookedStar: Bo.CrookedStar, starBulb: Bo.StarBulb, gloomShard: Bo.GloomShard,
  gloomBeam: Bo.GloomBeam, iceFloe: N.IceFloe, seal: N.Seal, gust: N.Gust, snowHare: N.SnowHare,
  auroraBridge: N.AuroraBridge, toyPress: N.ToyPress, lever: N.Lever, toySoldier: N.ToySoldier, ribbon: P.Ride,
  paperRolls: N.PaperRolls, paperRoll: N.PaperRoll, tapeBug: N.TapeBug, gloomCloud: N.GloomCloud,
  icicleStorm: N.IcicleStorm, gloomSanta: G.GloomSanta, gloomPresent: G.GloomPresent, shockwave: G.Shockwave,
};

export const ActorRegistry = {
  types,
  register(kind, cls) { types[kind] = cls; },
  /** `at` is in tiles: x = column (actor centered on it), y = row it stands on top of. */
  make(kind, tile, props) {
    const t = types[kind];
    if (!t || !tile || tile.length < 2) return null;
    return new t(kind, new Vec2((tile[0] + 0.5) * Tuning.tile, tile[1] * Tuning.tile), props ?? {});
  },
  get registeredKinds() { return new Set(Object.keys(types).filter(k => types[k])); },
};
