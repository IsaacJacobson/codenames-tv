import { WORD_BANK as ORIGINAL_WORDS } from "./words/original.js";
import { WORD_BANK as DEEP_WORDS } from "./words/deep.js";

export const TYPES = {
  red: "red",
  blue: "blue",
  assassin: "assassin",
  civilian: "civilian",
};

export const PACKS = {
  original: "original",
  deep: "deep",
};

const BANKS = {
  [PACKS.original]: ORIGINAL_WORDS,
  [PACKS.deep]: DEEP_WORDS,
};

export function normalizePack(pack) {
  return pack === PACKS.deep ? PACKS.deep : PACKS.original;
}

/** Deterministic RNG from a string seed (mulberry32). */
export function rngFromSeed(seed) {
  let h = 2166136261;
  for (let i = 0; i < seed.length; i++) {
    h ^= seed.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  let t = h >>> 0;
  return function next() {
    t += 0x6d2b79f5;
    let r = Math.imul(t ^ (t >>> 15), 1 | t);
    r ^= r + Math.imul(r ^ (r >>> 7), 61 | r);
    return ((r ^ (r >>> 14)) >>> 0) / 4294967296;
  };
}

function shuffle(arr, rand) {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

export function newSeed() {
  const a = Math.floor(Math.random() * 1e9).toString(36);
  const b = Date.now().toString(36);
  return `${a}${b}`.slice(0, 12);
}

/**
 * Build a full Codenames game from a seed + word pack.
 * Starting team: 9 agents; other: 8; assassin: 1; civilians: 7.
 */
export function generateGame(seed, pack = PACKS.original) {
  const packId = normalizePack(pack);
  const rand = rngFromSeed(`${seed}|${packId}`);
  const unique = [
    ...new Set(
      (BANKS[packId] || ORIGINAL_WORDS)
        .map((w) => w.trim())
        .filter(Boolean)
        .map((w) => w.toUpperCase())
    ),
  ];
  if (unique.length < 25) {
    throw new Error("Word bank needs at least 25 unique words.");
  }

  const words = shuffle(unique, rand).slice(0, 25);
  const redStarts = rand() < 0.5;
  const key = shuffle(
    [
      ...Array(redStarts ? 9 : 8).fill(TYPES.red),
      ...Array(redStarts ? 8 : 9).fill(TYPES.blue),
      TYPES.assassin,
      ...Array(7).fill(TYPES.civilian),
    ],
    rand
  );

  return {
    seed,
    pack: packId,
    words,
    key,
    starter: redStarts ? "red" : "blue",
  };
}

export function revealStorageKey(seed, pack) {
  return `codenames-revealed:${normalizePack(pack)}:${seed}`;
}

export function loadRevealed(seed, pack) {
  try {
    const raw = sessionStorage.getItem(revealStorageKey(seed, pack));
    if (!raw) return new Set();
    return new Set(JSON.parse(raw));
  } catch {
    return new Set();
  }
}

export function saveRevealed(seed, pack, revealed) {
  sessionStorage.setItem(
    revealStorageKey(seed, pack),
    JSON.stringify([...revealed])
  );
}
