export const GAMES = [
  {
    key: 'wuwa',
    slug: 'wuwa',
    name: 'Wuthering Waves',
    shortName: 'WuWa',
    description: 'Open World Gacha Game',
    gachaTerm: 'Convene',
    image: '',
    website: 'https://wutheringwaves.kurogames.com/en/main',
    developer: 'Kuro Games',
    status: 'live',
    features: {
      globalStats: true,
      import: true,
      allowImportRefresh: false,
      manualEntry: false,
      bannerHistory: true,
    },
    itemTypes: [
      {
        name: 'characters',
        label: 'Resonators',
        icon: 'character',
        mappedTo: 'r',
        rarities: [
          '5',
          '4',
        ],
        attrs: [
          'elements',
          'weapons',
        ],
      },
      {
        name: 'weapons',
        label: 'Weapons',
        icon: 'weapon',
        mappedTo: 'w',
        rarities: [
          '5',
          '4',
        ],
        attrs: [
          'weapons',
        ],
      },
    ],
    attrTypes: [
      {
        name: 'elements',
        label: 'Elements',
        icon: 'element',
        values: [
          'aero',
          'electro',
          'fusion',
          'glacio',
          'havoc',
          'spectro',
        ],
      },
      {
        name: 'weapons',
        label: 'Weapon Types',
        icon: 'weapon',
        values: [
          'broadblade',
          'gauntlets',
          'pistols',
          'rectifier',
          'sword',
        ],
      },
    ],
    collectionConfig: {
      characters: {
        countOffset: -1,
        countLabel: 'S',
      },
      weapons: {
        countOffset: 0,
        countLabel: 'R',
      },
    },
    mappings: {
      characters: {
        matchedAs: 'resonator',
        storedAs: 'r',
      },
      weapons: {
        matchedAs: 'weapon',
        storedAs: 'w',
      },
    },
    rarities: [
      {
        name: '5',
        label: '5✦',
        styles: {
          text: 'text-yellow-400',
          background: 'bg-yellow-500',
          gradientFrom: 'from-orange-500',
          gradientTo: 'to-yellow-500',
          border: 'border-yellow-500',
          glow: 'shadow-[0_0_15px_rgba(234,179,8,0.5)] hover:shadow-[0_0_20px_rgba(234,179,8,0.7)]',
        },
      },
      {
        name: '4',
        label: '4✦',
        styles: {
          text: 'text-purple-400',
          background: 'bg-purple-500',
          gradientFrom: 'from-indigo-500',
          gradientTo: 'to-purple-500',
          border: 'border-purple-500',
          glow: 'shadow-[0_0_10px_rgba(168,85,247,0.45)] hover:shadow-[0_0_15px_rgba(168,85,247,0.65)]',
        },
      },
      {
        name: '3',
        label: '3✦',
        styles: {
          text: 'text-blue-400',
          background: 'bg-blue-500',
          gradientFrom: 'from-blue-500',
          gradientTo: 'to-cyan-500',
          border: 'border-blue-500',
          glow: 'shadow-[0_0_8px_rgba(59,130,246,0.4)] hover:shadow-[0_0_12px_rgba(59,130,246,0.6)]',
        },
      },
    ],
  },
  {
    key: 'endfield',
    slug: 'endfield',
    name: 'Arknights: Endfield',
    shortName: 'Endfield',
    description: 'Open World Gacha Game',
    gachaTerm: 'Headhunt',
    image: '',
    website: 'https://endfield.gryphline.com/en-us',
    developer: 'Gryphline',
    status: 'live',
    features: {
      globalStats: true,
      import: true,
      allowImportRefresh: true,
      manualEntry: false,
      bannerHistory: true,
    },
    itemTypes: [
      {
        name: 'characters',
        label: 'operator',
        icon: 'character',
        mappedTo: 'c',
        rarities: [
          '6',
          '5',
        ],
        attrs: [
          'elements',
          'weapons',
          'classes',
        ],
      },
      {
        name: 'weapons',
        label: 'weapon',
        icon: 'weapon',
        mappedTo: 'w',
        rarities: [
          '6',
          '5',
        ],
        attrs: [
          'weapons',
        ],
      },
    ],
    attrTypes: [
      {
        name: 'elements',
        label: 'Elements',
        icon: 'element',
        values: [
          'cryo',
          'electric',
          'heat',
          'nature',
          'physical',
        ],
      },
      {
        name: 'weapons',
        label: 'Weapon Types',
        icon: 'weapon',
        values: [
          'arts unit',
          'greatsword',
          'handcannon',
          'polearm',
          'sword',
        ],
      },
      {
        name: 'classes',
        label: 'Class Types',
        icon: 'class',
        values: [
          'caster',
          'defender',
          'guard',
          'striker',
          'supporter',
          'vanguard',
        ],
      },
    ],
    collectionConfig: {
      characters: {
        countOffset: -1,
        countLabel: 'P',
      },
      weapons: {
        countOffset: 0,
        countLabel: 'P',
      },
    },
    mappings: {
      characters: {
        matchedAs: 'character',
        storedAs: 'c',
      },
      weapons: {
        matchedAs: 'weapon',
        storedAs: 'w',
      },
    },
    rarities: [
      {
        name: '6',
        label: '6✦',
        styles: {
          text: 'text-rose-400',
          background: 'bg-rose-500',
          gradientFrom: 'from-rose-500',
          gradientTo: 'to-rose-500',
          border: 'border-rose-500',
          glow: 'shadow-[0_0_15px_rgba(239,68,68,0.5)] hover:shadow-[0_0_20px_rgba(239,68,68,0.7)]',
        },
      },
      {
        name: '5',
        label: '5✦',
        styles: {
          text: 'text-yellow-400',
          background: 'bg-yellow-500',
          gradientFrom: 'from-orange-500',
          gradientTo: 'to-yellow-500',
          border: 'border-yellow-500',
          glow: 'shadow-[0_0_15px_rgba(234,179,8,0.5)] hover:shadow-[0_0_20px_rgba(234,179,8,0.7)]',
        },
      },
      {
        name: '4',
        label: '4✦',
        styles: {
          text: 'text-purple-400',
          background: 'bg-purple-500',
          gradientFrom: 'from-indigo-500',
          gradientTo: 'to-purple-500',
          border: 'border-purple-500',
          glow: 'shadow-[0_0_10px_rgba(168,85,247,0.45)] hover:shadow-[0_0_15px_rgba(168,85,247,0.65)]',
        },
      },
    ],
  },
  {
    key: 'zzz',
    slug: 'zzz',
    name: 'Zenless Zone Zero',
    shortName: 'ZZZ',
    description: 'Open World Gacha Game',
    gachaTerm: 'Signal',
    image: '',
    website: 'https://zenless.hoyoverse.com/en-us/',
    developer: 'miHoYo',
    status: 'live',
    features: {
      globalStats: true,
      import: true,
      allowImportRefresh: true,
      manualEntry: false,
      bannerHistory: true,
    },
    itemTypes: [
      {
        name: 'characters',
        label: 'Agents',
        icon: 'character',
        mappedTo: 'c',
        rarities: [
          '4',
          '3',
        ],
        attrs: [
          'elements',
          'specialties',
        ],
        forceIds: true,
      },
      {
        name: 'weapons',
        label: 'W-Engines',
        icon: 'weapon',
        mappedTo: 'w',
        rarities: [
          '4',
          '3',
        ],
        attrs: [
          'specialties',
        ],
        forceIds: true,
      },
      {
        name: 'bangboo',
        label: 'Bangboo',
        icon: 'cat',
        mappedTo: 'b',
        rarities: [
          '4',
          '3',
        ],
        attrs: [],
        forceIds: true,
      },
    ],
    attrTypes: [
      {
        name: 'elements',
        label: 'Attributes',
        icon: 'elements',
        values: [
          'physical',
          'fire',
          'ice',
          'electric',
          'wind',
          'ether',
          'lumiflux',
        ],
      },
      {
        name: 'specialties',
        label: 'Specialties',
        icon: 'specialties',
        values: [
          'attack',
          'stun',
          'anomaly',
          'support',
          'defense',
          'rupture',
          'armorer',
        ],
      },
    ],
    collectionConfig: {
      characters: {
        countOffset: -1,
        countLabel: 'M',
      },
      weapons: {
        countOffset: 0,
        countLabel: 'P',
      },
      bangboo: {
        countOffset: 0,
        countLabel: 'L',
      },
    },
    mappings: {
      characters: {
        matchedAs: 'Agents',
        storedAs: 'c',
      },
      weapons: {
        matchedAs: 'W-Engine',
        storedAs: 'w',
      },
      bangboo: {
        matchedAs: 'Bangboo',
        storedAs: 'b',
      },
    },
    rarities: [
      {
        name: '4',
        label: 'S Rank',
        styles: {
          text: 'text-yellow-400',
          background: 'bg-yellow-500',
          gradientFrom: 'from-orange-500',
          gradientTo: 'to-yellow-500',
          border: 'border-yellow-500',
          glow: 'shadow-[0_0_15px_rgba(234,179,8,0.5)] hover:shadow-[0_0_20px_rgba(234,179,8,0.7)]',
        },
      },
      {
        name: '3',
        label: 'A Rank',
        styles: {
          text: 'text-purple-400',
          background: 'bg-purple-500',
          gradientFrom: 'from-indigo-500',
          gradientTo: 'to-purple-500',
          border: 'border-purple-500',
          glow: 'shadow-[0_0_10px_rgba(168,85,247,0.45)] hover:shadow-[0_0_15px_rgba(168,85,247,0.65)]',
        },
      },
      {
        name: '2',
        label: 'B Rank',
        styles: {
          text: 'text-blue-400',
          background: 'bg-blue-500',
          gradientFrom: 'from-blue-500',
          gradientTo: 'to-cyan-500',
          border: 'border-blue-500',
          glow: 'shadow-[0_0_8px_rgba(59,130,246,0.4)] hover:shadow-[0_0_12px_rgba(59,130,246,0.6)]',
        },
      },
    ],
  },
  {
    key: 'sp',
    slug: 'silver-palace',
    name: 'Silver Palace',
    shortName: 'Silver Palace',
    sidebarName: 'SP',
    description: 'Gacha Game',
    gachaTerm: 'Revelation',
    image: '',
    website: 'https://silverpalacegame.com/',
    developer: 'Happy Elements',
    status: 'beta',
    features: {
      globalStats: false,
      import: true,
      allowImportRefresh: false,
      manualEntry: false,
      bannerHistory: false,
    },
    itemTypes: [
      {
        name: 'characters',
        label: 'Characters',
        icon: 'character',
        mappedTo: 'c',
        rarities: [
          '5',
          '4',
        ],
        attrs: [
          'elements',
          'identities',
        ],
      },
      {
        name: 'weapons',
        label: 'Motives',
        icon: 'weapon',
        mappedTo: 'w',
        rarities: [
          '5',
          '4',
        ],
        attrs: [],
      },
    ],
    attrTypes: [
      {
        name: 'elements',
        label: 'Reactor Attributes',
        icon: 'element',
        values: [
          'ignis',
          'glacies',
          'fulmen',
          'gravitas',
          'radiatio',
          'alba',
          'ferrugo',
        ],
      },
      {
        name: 'identities',
        label: 'Identities',
        icon: 'class',
        values: [
          'hero',
          'guardian',
          'witness',
          'outlaw',
          'victim',
          'saviour',
        ],
      },
    ],
    collectionConfig: {
      characters: {
        countOffset: -1,
        countLabel: 'C',
      },
      weapons: {
        countOffset: 0,
        countLabel: 'R',
      },
    },
    mappings: {
      characters: {
        matchedAs: 'Character',
        storedAs: 'c',
      },
      weapons: {
        matchedAs: 'Motive',
        storedAs: 'w',
      },
    },
    rarities: [
      {
        name: '5',
        label: '5✦',
        styles: {
          text: 'text-yellow-400',
          background: 'bg-yellow-500',
          gradientFrom: 'from-orange-500',
          gradientTo: 'to-yellow-500',
          border: 'border-yellow-500',
          glow: 'shadow-[0_0_15px_rgba(234,179,8,0.5)] hover:shadow-[0_0_20px_rgba(234,179,8,0.7)]',
        },
      },
      {
        name: '4',
        label: '4✦',
        styles: {
          text: 'text-purple-400',
          background: 'bg-purple-500',
          gradientFrom: 'from-indigo-500',
          gradientTo: 'to-purple-500',
          border: 'border-purple-500',
          glow: 'shadow-[0_0_10px_rgba(168,85,247,0.45)] hover:shadow-[0_0_15px_rgba(168,85,247,0.65)]',
        },
      },
      {
        name: '3',
        label: '3✦',
        styles: {
          text: 'text-blue-400',
          background: 'bg-blue-500',
          gradientFrom: 'from-blue-500',
          gradientTo: 'to-cyan-500',
          border: 'border-blue-500',
          glow: 'shadow-[0_0_8px_rgba(59,130,246,0.4)] hover:shadow-[0_0_12px_rgba(59,130,246,0.6)]',
        },
      },
    ],
  },
  {
    key: 'hsr',
    slug: 'hsr',
    name: 'Honkai Star Rail',
    shortName: 'HSR',
    description: 'Open World Gacha Game',
    gachaTerm: 'Warp',
    image: '',
    website: 'https://hsr.hoyoverse.com/en-us/',
    developer: 'miHoYo',
    status: 'draft',
    features: {
      globalStats: false,
      import: true,
      allowImportRefresh: false,
      manualEntry: false,
    },
    itemTypes: [
      {
        name: 'characters',
        label: 'Characters',
        icon: 'characters',
        mappedTo: 'c',
        rarities: [
          '5',
          '4',
        ],
        attrs: [
          'elements',
          'paths',
        ],
        forceIds: true,
      },
      {
        name: 'weapons',
        label: 'Light Cones',
        icon: 'weapons',
        mappedTo: 'w',
        rarities: [
          '5',
          '4',
        ],
        attrs: [
          'paths',
        ],
        forceIds: true,
      },
    ],
    attrTypes: [
      {
        name: 'elements',
        label: 'Elements',
        icon: 'element',
        values: [
          'physical',
          'fire',
          'ice',
          'lightning',
          'wind',
          'quantum',
          'imaginary',
        ],
      },
      {
        name: 'paths',
        label: 'Paths',
        icon: 'class',
        values: [
          'destruction',
          'the hunt',
          'erudition',
          'harmony',
          'nihility',
          'preservation',
          'abundance',
          'remembrance',
          'elation',
        ],
      },
    ],
    collectionConfig: {
      characters: {
        countOffset: -1,
        countLabel: 'E',
      },
      weapons: {
        countOffset: 0,
        countLabel: 'S',
      },
    },
    mappings: {
      characters: {
        matchedAs: 'Character',
        storedAs: 'c',
      },
      weapons: {
        matchedAs: 'Light Cone',
        storedAs: 'w',
      },
    },
    rarities: [
      {
        name: '5',
        label: '5✦',
        styles: {
          text: 'text-yellow-400',
          background: 'bg-yellow-500',
          gradientFrom: 'from-orange-500',
          gradientTo: 'to-yellow-500',
          border: 'border-yellow-500',
          glow: 'shadow-[0_0_15px_rgba(234,179,8,0.5)] hover:shadow-[0_0_20px_rgba(234,179,8,0.7)]',
        },
      },
      {
        name: '4',
        label: '4✦',
        styles: {
          text: 'text-purple-400',
          background: 'bg-purple-500',
          gradientFrom: 'from-indigo-500',
          gradientTo: 'to-purple-500',
          border: 'border-purple-500',
          glow: 'shadow-[0_0_10px_rgba(168,85,247,0.45)] hover:shadow-[0_0_15px_rgba(168,85,247,0.65)]',
        },
      },
      {
        name: '3',
        label: '3✦',
        styles: {
          text: 'text-blue-400',
          background: 'bg-blue-500',
          gradientFrom: 'from-blue-500',
          gradientTo: 'to-cyan-500',
          border: 'border-blue-500',
          glow: 'shadow-[0_0_8px_rgba(59,130,246,0.4)] hover:shadow-[0_0_12px_rgba(59,130,246,0.6)]',
        },
      },
    ],
  },
];
