local _, ns = ...

local Data = {}
ns.Data = Data

Data.SUPPORTED_CLASSES = {
    PRIEST = true,
    PALADIN = true,
    DRUID = true,
    SHAMAN = true,
    MAGE = true,
    WARLOCK = true,
}

-- Healing spells per class (Classic / WoW Forever base ranks + coefficients).
-- SpellScanner also inspects live C_SpellBook & C_TooltipInfo for any Forever-custom ranks.
Data.Heals = {
    PRIEST = {
        {
            key = "LESSER_HEAL",
            kind = "direct",
            baseCastTime = 1.5,
            coeff = 1.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 2050, level = 1, minHeal = 46, maxHeal = 56, mana = 30 },
                { rank = 2, spellID = 2052, level = 4, minHeal = 71, maxHeal = 85, mana = 45 },
                { rank = 3, spellID = 2053, level = 10, minHeal = 135, maxHeal = 157, mana = 75 },
            },
        },
        {
            key = "HEAL",
            kind = "direct",
            baseCastTime = 3.0,
            coeff = 3.0 / 3.5,
            ranks = {
                { rank = 1, spellID = 2054, level = 16, minHeal = 295, maxHeal = 341, mana = 155 },
                { rank = 2, spellID = 2055, level = 22, minHeal = 429, maxHeal = 491, mana = 205 },
                { rank = 3, spellID = 6063, level = 28, minHeal = 566, maxHeal = 642, mana = 255 },
                { rank = 4, spellID = 6064, level = 34, minHeal = 712, maxHeal = 804, mana = 305 },
            },
        },
        {
            key = "GREATER_HEAL",
            kind = "direct",
            baseCastTime = 3.0,
            coeff = 3.0 / 3.5,
            ranks = {
                { rank = 1, spellID = 2060, level = 40, minHeal = 899, maxHeal = 1013, mana = 370 },
                { rank = 2, spellID = 10963, level = 46, minHeal = 1149, maxHeal = 1289, mana = 455 },
                { rank = 3, spellID = 10964, level = 52, minHeal = 1437, maxHeal = 1609, mana = 545 },
                { rank = 4, spellID = 10965, level = 58, minHeal = 1798, maxHeal = 2006, mana = 655 },
                { rank = 5, spellID = 25314, level = 60, minHeal = 1966, maxHeal = 2194, mana = 710 },
            },
        },
        {
            key = "FLASH_HEAL",
            kind = "direct",
            baseCastTime = 1.5,
            coeff = 1.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 2061, level = 20, minHeal = 193, maxHeal = 237, mana = 125 },
                { rank = 2, spellID = 9472, level = 26, minHeal = 258, maxHeal = 314, mana = 155 },
                { rank = 3, spellID = 9473, level = 32, minHeal = 327, maxHeal = 393, mana = 185 },
                { rank = 4, spellID = 9474, level = 38, minHeal = 400, maxHeal = 478, mana = 215 },
                { rank = 5, spellID = 10915, level = 44, minHeal = 518, maxHeal = 616, mana = 265 },
                { rank = 6, spellID = 10916, level = 50, minHeal = 644, maxHeal = 764, mana = 315 },
                { rank = 7, spellID = 10917, level = 56, minHeal = 812, maxHeal = 958, mana = 380 },
            },
        },
        {
            key = "RENEW",
            kind = "hot",
            baseCastTime = 0,
            duration = 15,
            coeff = 1.0,
            ranks = {
                { rank = 1, spellID = 139, level = 8, minHeal = 45, maxHeal = 45, mana = 30 },
                { rank = 2, spellID = 6074, level = 14, minHeal = 100, maxHeal = 100, mana = 65 },
                { rank = 3, spellID = 6075, level = 20, minHeal = 175, maxHeal = 175, mana = 105 },
                { rank = 4, spellID = 6076, level = 26, minHeal = 245, maxHeal = 245, mana = 140 },
                { rank = 5, spellID = 6077, level = 32, minHeal = 315, maxHeal = 315, mana = 170 },
                { rank = 6, spellID = 6078, level = 38, minHeal = 400, maxHeal = 400, mana = 205 },
                { rank = 7, spellID = 10927, level = 44, minHeal = 510, maxHeal = 510, mana = 250 },
                { rank = 8, spellID = 10928, level = 50, minHeal = 650, maxHeal = 650, mana = 305 },
                { rank = 9, spellID = 10929, level = 56, minHeal = 810, maxHeal = 810, mana = 365 },
                { rank = 10, spellID = 25315, level = 60, minHeal = 970, maxHeal = 970, mana = 410 },
            },
        },
        {
            key = "PRAYER_OF_HEALING",
            kind = "direct",
            baseCastTime = 3.0,
            coeff = (3.0 / 3.5) / 3.0,
            ranks = {
                { rank = 1, spellID = 596, level = 30, minHeal = 301, maxHeal = 321, mana = 410 },
                { rank = 2, spellID = 996, level = 40, minHeal = 444, maxHeal = 472, mana = 560 },
                { rank = 3, spellID = 10960, level = 50, minHeal = 657, maxHeal = 695, mana = 770 },
                { rank = 4, spellID = 10961, level = 60, minHeal = 939, maxHeal = 991, mana = 1030 },
                { rank = 5, spellID = 25316, level = 60, minHeal = 1041, maxHeal = 1099, mana = 1070 },
            },
        },
        {
            key = "POWER_WORD_SHIELD",
            kind = "shield",
            baseCastTime = 0,
            coeff = 0.10,
            ranks = {
                { rank = 1, spellID = 17, level = 6, minHeal = 44, maxHeal = 44, mana = 45 },
                { rank = 2, spellID = 592, level = 12, minHeal = 88, maxHeal = 88, mana = 80 },
                { rank = 3, spellID = 600, level = 18, minHeal = 158, maxHeal = 158, mana = 130 },
                { rank = 4, spellID = 3747, level = 24, minHeal = 234, maxHeal = 234, mana = 175 },
                { rank = 5, spellID = 6065, level = 30, minHeal = 301, maxHeal = 301, mana = 210 },
                { rank = 6, spellID = 6066, level = 36, minHeal = 381, maxHeal = 381, mana = 250 },
                { rank = 7, spellID = 10898, level = 42, minHeal = 484, maxHeal = 484, mana = 300 },
                { rank = 8, spellID = 10899, level = 48, minHeal = 605, maxHeal = 605, mana = 355 },
                { rank = 9, spellID = 10900, level = 54, minHeal = 763, maxHeal = 763, mana = 425 },
                { rank = 10, spellID = 10901, level = 60, minHeal = 942, maxHeal = 942, mana = 500 },
            },
        },
    },
    PALADIN = {
        {
            key = "HOLY_LIGHT",
            kind = "direct",
            baseCastTime = 2.5,
            coeff = 2.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 635, level = 1, minHeal = 39, maxHeal = 47, mana = 35 },
                { rank = 2, spellID = 639, level = 6, minHeal = 76, maxHeal = 90, mana = 60 },
                { rank = 3, spellID = 647, level = 14, minHeal = 159, maxHeal = 187, mana = 110 },
                { rank = 4, spellID = 1026, level = 22, minHeal = 310, maxHeal = 356, mana = 190 },
                { rank = 5, spellID = 1042, level = 30, minHeal = 491, maxHeal = 553, mana = 275 },
                { rank = 6, spellID = 3472, level = 38, minHeal = 698, maxHeal = 780, mana = 365 },
                { rank = 7, spellID = 10328, level = 46, minHeal = 945, maxHeal = 1053, mana = 465 },
                { rank = 8, spellID = 10329, level = 54, minHeal = 1246, maxHeal = 1388, mana = 580 },
                { rank = 9, spellID = 25292, level = 60, minHeal = 1590, maxHeal = 1770, mana = 660 },
            },
        },
        {
            key = "FLASH_OF_LIGHT",
            kind = "direct",
            baseCastTime = 1.5,
            coeff = 1.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 19750, level = 20, minHeal = 62, maxHeal = 72, mana = 35 },
                { rank = 2, spellID = 19939, level = 26, minHeal = 96, maxHeal = 110, mana = 50 },
                { rank = 3, spellID = 19940, level = 34, minHeal = 145, maxHeal = 163, mana = 70 },
                { rank = 4, spellID = 19941, level = 42, minHeal = 197, maxHeal = 221, mana = 90 },
                { rank = 5, spellID = 19942, level = 50, minHeal = 267, maxHeal = 299, mana = 115 },
                { rank = 6, spellID = 19943, level = 58, minHeal = 343, maxHeal = 383, mana = 140 },
            },
        },
        {
            key = "HOLY_SHOCK",
            kind = "direct",
            baseCastTime = 0,
            coeff = 1.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 20473, level = 40, minHeal = 204, maxHeal = 220, mana = 225 },
                { rank = 2, spellID = 20929, level = 48, minHeal = 279, maxHeal = 301, mana = 275 },
                { rank = 3, spellID = 20930, level = 56, minHeal = 365, maxHeal = 395, mana = 325 },
            },
        },
    },
    DRUID = {
        {
            key = "HEALING_TOUCH",
            kind = "direct",
            baseCastTime = 3.5,
            coeff = 3.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 5185, level = 1, minHeal = 37, maxHeal = 51, mana = 25 },
                { rank = 2, spellID = 5186, level = 8, minHeal = 88, maxHeal = 112, mana = 55 },
                { rank = 3, spellID = 5187, level = 14, minHeal = 195, maxHeal = 243, mana = 110 },
                { rank = 4, spellID = 5188, level = 20, minHeal = 363, maxHeal = 445, mana = 185 },
                { rank = 5, spellID = 5189, level = 26, minHeal = 572, maxHeal = 694, mana = 270 },
                { rank = 6, spellID = 6778, level = 32, minHeal = 742, maxHeal = 894, mana = 335 },
                { rank = 7, spellID = 8903, level = 38, minHeal = 936, maxHeal = 1120, mana = 405 },
                { rank = 8, spellID = 9758, level = 44, minHeal = 1199, maxHeal = 1427, mana = 495 },
                { rank = 9, spellID = 9888, level = 50, minHeal = 1516, maxHeal = 1796, mana = 600 },
                { rank = 10, spellID = 9889, level = 56, minHeal = 1890, maxHeal = 2230, mana = 720 },
                { rank = 11, spellID = 25297, level = 60, minHeal = 2267, maxHeal = 2677, mana = 800 },
            },
        },
        {
            key = "REGROWTH",
            kind = "hybrid",
            baseCastTime = 2.0,
            coeff = 0.286 + 0.50, -- Direct (~0.286) + HoT (~0.50)
            ranks = {
                { rank = 1, spellID = 8936, level = 12, minHeal = 182, maxHeal = 196, mana = 120 },
                { rank = 2, spellID = 8938, level = 18, minHeal = 339, maxHeal = 365, mana = 205 },
                { rank = 3, spellID = 8939, level = 24, minHeal = 497, maxHeal = 533, mana = 280 },
                { rank = 4, spellID = 8940, level = 30, minHeal = 656, maxHeal = 702, mana = 350 },
                { rank = 5, spellID = 8941, level = 36, minHeal = 819, maxHeal = 875, mana = 420 },
                { rank = 6, spellID = 9750, level = 42, minHeal = 1018, maxHeal = 1086, mana = 510 },
                { rank = 7, spellID = 9856, level = 48, minHeal = 1277, maxHeal = 1363, mana = 615 },
                { rank = 8, spellID = 9857, level = 54, minHeal = 1561, maxHeal = 1665, mana = 740 },
                { rank = 9, spellID = 9858, level = 60, minHeal = 1984, maxHeal = 2116, mana = 880 },
            },
        },
        {
            key = "REJUVENATION",
            kind = "hot",
            baseCastTime = 0,
            duration = 12,
            coeff = 0.80,
            ranks = {
                { rank = 1, spellID = 774, level = 4, minHeal = 32, maxHeal = 32, mana = 25 },
                { rank = 2, spellID = 1058, level = 10, minHeal = 56, maxHeal = 56, mana = 40 },
                { rank = 3, spellID = 1430, level = 16, minHeal = 116, maxHeal = 116, mana = 75 },
                { rank = 4, spellID = 2090, level = 22, minHeal = 180, maxHeal = 180, mana = 105 },
                { rank = 5, spellID = 2091, level = 28, minHeal = 244, maxHeal = 244, mana = 135 },
                { rank = 6, spellID = 3627, level = 34, minHeal = 304, maxHeal = 304, mana = 160 },
                { rank = 7, spellID = 8910, level = 40, minHeal = 388, maxHeal = 388, mana = 195 },
                { rank = 8, spellID = 9839, level = 46, minHeal = 488, maxHeal = 488, mana = 235 },
                { rank = 9, spellID = 9840, level = 52, minHeal = 608, maxHeal = 608, mana = 280 },
                { rank = 10, spellID = 9841, level = 58, minHeal = 756, maxHeal = 756, mana = 335 },
                { rank = 11, spellID = 25299, level = 60, minHeal = 888, maxHeal = 888, mana = 360 },
            },
        },
        {
            key = "TRANQUILITY",
            kind = "hot",
            baseCastTime = 0,
            duration = 10,
            coeff = 0.33,
            ranks = {
                { rank = 1, spellID = 740, level = 30, minHeal = 470, maxHeal = 470, mana = 405 },
                { rank = 2, spellID = 8918, level = 40, minHeal = 690, maxHeal = 690, mana = 570 },
                { rank = 3, spellID = 9862, level = 50, minHeal = 1025, maxHeal = 1025, mana = 815 },
                { rank = 4, spellID = 9863, level = 60, minHeal = 1470, maxHeal = 1470, mana = 1110 },
            },
        },
    },
    SHAMAN = {
        {
            key = "HEALING_WAVE",
            kind = "direct",
            baseCastTime = 3.0,
            coeff = 3.0 / 3.5,
            ranks = {
                { rank = 1, spellID = 331, level = 1, minHeal = 34, maxHeal = 44, mana = 25 },
                { rank = 2, spellID = 332, level = 6, minHeal = 64, maxHeal = 78, mana = 45 },
                { rank = 3, spellID = 547, level = 12, minHeal = 129, maxHeal = 155, mana = 80 },
                { rank = 4, spellID = 913, level = 18, minHeal = 268, maxHeal = 316, mana = 155 },
                { rank = 5, spellID = 939, level = 24, minHeal = 376, maxHeal = 440, mana = 200 },
                { rank = 6, spellID = 959, level = 32, minHeal = 536, maxHeal = 622, mana = 265 },
                { rank = 7, spellID = 8005, level = 40, minHeal = 740, maxHeal = 854, mana = 340 },
                { rank = 8, spellID = 10395, level = 48, minHeal = 1017, maxHeal = 1167, mana = 440 },
                { rank = 9, spellID = 10396, level = 56, minHeal = 1367, maxHeal = 1561, mana = 560 },
                { rank = 10, spellID = 25357, level = 60, minHeal = 1620, maxHeal = 1850, mana = 620 },
            },
        },
        {
            key = "LESSER_HEALING_WAVE",
            kind = "direct",
            baseCastTime = 1.5,
            coeff = 1.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 8004, level = 20, minHeal = 162, maxHeal = 186, mana = 105 },
                { rank = 2, spellID = 8008, level = 28, minHeal = 247, maxHeal = 281, mana = 145 },
                { rank = 3, spellID = 8010, level = 36, minHeal = 337, maxHeal = 381, mana = 185 },
                { rank = 4, spellID = 10466, level = 44, minHeal = 458, maxHeal = 514, mana = 235 },
                { rank = 5, spellID = 10467, level = 52, minHeal = 631, maxHeal = 705, mana = 305 },
                { rank = 6, spellID = 10468, level = 60, minHeal = 832, maxHeal = 928, mana = 380 },
            },
        },
        {
            key = "CHAIN_HEAL",
            kind = "direct",
            baseCastTime = 2.5,
            coeff = 2.5 / 3.5,
            ranks = {
                { rank = 1, spellID = 1064, level = 40, minHeal = 320, maxHeal = 368, mana = 260 },
                { rank = 2, spellID = 10622, level = 46, minHeal = 405, maxHeal = 465, mana = 315 },
                { rank = 3, spellID = 10623, level = 54, minHeal = 551, maxHeal = 629, mana = 405 },
            },
        },
    },
    MAGE = {},
    WARLOCK = {},
}

-- Priority-ordered dispels per class & debuff type
Data.Dispels = {
    PRIEST = {
        MAGIC = { 988, 527 },     -- Dispel Magic R2 > R1
        DISEASE = { 552, 528 },   -- Abolish Disease > Cure Disease
        primaryTypes = { "MAGIC", "DISEASE" },
        secondaryTypes = { "DISEASE", "MAGIC" },
    },
    PALADIN = {
        MAGIC = { 4987 },         -- Cleanse
        DISEASE = { 4987, 1152 }, -- Cleanse > Purify
        POISON = { 4987, 1152 },  -- Cleanse > Purify
        primaryTypes = { "MAGIC", "POISON", "DISEASE" },
        secondaryTypes = { "POISON", "DISEASE" },
    },
    DRUID = {
        POISON = { 2893, 8946 },  -- Abolish Poison > Cure Poison
        CURSE = { 2782 },         -- Remove Curse
        primaryTypes = { "POISON", "CURSE" },
        secondaryTypes = { "CURSE", "POISON" },
    },
    SHAMAN = {
        POISON = { 526 },         -- Cure Poison
        DISEASE = { 2870 },       -- Cure Disease
        primaryTypes = { "POISON", "DISEASE" },
        secondaryTypes = { "DISEASE", "POISON" },
    },
    MAGE = {
        CURSE = { 475 },          -- Remove Lesser Curse
        primaryTypes = { "CURSE" },
        secondaryTypes = {},
    },
    WARLOCK = {
        primaryTypes = {},
        secondaryTypes = {},
    },
}

-- Buff families per class: singleIDs (highest -> lowest), groupIDs (highest -> lowest), auraIDs (all satisfying spellIDs)
Data.Buffs = {
    PRIEST = {
        {
            key = "FORTITUDE",
            singleIDs = { 10938, 10937, 2791, 1245, 1244, 1243 },
            groupIDs = { 21564, 21562 },
            auraIDs = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 },
            defaultEnabled = true,
        },
        {
            key = "DIVINE_SPIRIT",
            singleIDs = { 27841, 14819, 14818, 14752 },
            groupIDs = { 27681 },
            auraIDs = { 14752, 14818, 14819, 27841, 27681 },
            defaultEnabled = true,
            manaOnly = true,
        },
        {
            key = "SHADOW_PROTECTION",
            singleIDs = { 10958, 10957, 976 },
            groupIDs = { 27683 },
            auraIDs = { 976, 10957, 10958, 27683 },
            defaultEnabled = true,
        },
        {
            key = "FEAR_WARD",
            singleIDs = { 6346 },
            groupIDs = {},
            auraIDs = { 6346 },
            defaultEnabled = false,
        },
    },
    PALADIN = {
        {
            key = "BLESSING_KINGS",
            singleIDs = { 20217 },
            groupIDs = { 25898 },
            auraIDs = { 20217, 25898 },
            defaultEnabled = true,
        },
        {
            key = "BLESSING_WISDOM",
            singleIDs = { 25290, 19854, 19853, 19852, 19850, 19742 },
            groupIDs = { 25918, 25894 },
            auraIDs = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 },
            defaultEnabled = false,
            manaOnly = true,
        },
        {
            key = "BLESSING_MIGHT",
            singleIDs = { 25291, 19838, 19837, 19836, 19835, 19834, 19740 },
            groupIDs = { 25916, 25782 },
            auraIDs = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 },
            defaultEnabled = false,
        },
        {
            key = "BLESSING_SALVATION",
            singleIDs = { 1038 },
            groupIDs = { 25895 },
            auraIDs = { 1038, 25895 },
            defaultEnabled = false,
        },
        {
            key = "BLESSING_SANCTUARY",
            singleIDs = { 20914, 20913, 20912, 20911 },
            groupIDs = { 25899 },
            auraIDs = { 20911, 20912, 20913, 20914, 25899 },
            defaultEnabled = false,
        },
        {
            key = "BLESSING_LIGHT",
            singleIDs = { 19979, 19978, 19977 },
            groupIDs = { 25890 },
            auraIDs = { 19977, 19978, 19979, 25890 },
            defaultEnabled = false,
        },
    },
    DRUID = {
        {
            key = "MARK_OF_THE_WILD",
            singleIDs = { 9885, 9884, 8907, 5234, 6756, 5232, 1126 },
            groupIDs = { 21850, 21849 },
            auraIDs = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 },
            defaultEnabled = true,
        },
        {
            key = "THORNS",
            singleIDs = { 9910, 9756, 8914, 1075, 782, 467 },
            groupIDs = {},
            auraIDs = { 467, 782, 1075, 8914, 9756, 9910 },
            defaultEnabled = true,
        },
        {
            key = "INNERVATE",
            singleIDs = { 29166 },
            groupIDs = {},
            auraIDs = { 29166 },
            defaultEnabled = false,
        },
    },
    SHAMAN = {
        {
            key = "WATER_BREATHING",
            singleIDs = { 131 },
            groupIDs = {},
            auraIDs = { 131 },
            defaultEnabled = false,
        },
        {
            key = "WATER_WALKING",
            singleIDs = { 546 },
            groupIDs = {},
            auraIDs = { 546 },
            defaultEnabled = false,
        },
    },
    MAGE = {
        {
            key = "ARCANE_INTELLECT",
            singleIDs = { 10157, 10156, 1461, 1460, 1459 },
            groupIDs = { 23028 },
            auraIDs = { 1459, 1460, 1461, 10156, 10157, 23028 },
            defaultEnabled = true,
            manaOnly = true,
        },
        {
            key = "AMPLIFY_MAGIC",
            singleIDs = { 10170, 10169, 8455, 1008 },
            groupIDs = {},
            auraIDs = { 1008, 8455, 10169, 10170 },
            defaultEnabled = false,
        },
        {
            key = "DAMPEN_MAGIC",
            singleIDs = { 10174, 10173, 10172, 8450, 604 },
            groupIDs = {},
            auraIDs = { 604, 8450, 10172, 10173, 10174 },
            defaultEnabled = false,
        },
    },
    WARLOCK = {
        {
            key = "UNENDING_BREATH",
            singleIDs = { 5697 },
            groupIDs = {},
            auraIDs = { 5697 },
            defaultEnabled = false,
        },
        {
            key = "DETECT_INVISIBILITY",
            singleIDs = { 11743, 2970, 132 },
            groupIDs = {},
            auraIDs = { 132, 2970, 11743 },
            defaultEnabled = false,
        },
    },
}

-- Useful utility spells for quick reference
Data.Utilities = {
    PRIEST = { 2006, 2008, 2010, 10880, 10881, 20770, 10060 }, -- Resurrection, Power Infusion
    PALADIN = { 7328, 10322, 10324, 20772, 20773, 1022, 5599, 10278, 1044, 6940, 20729, 19752, 633, 2800, 10310 }, -- Redemption, BoP, BoF, Sacrifice, Lay on Hands
    DRUID = { 20484, 20739, 20742, 20747, 20748, 29166, 18562 }, -- Rebirth, Innervate, Swiftmend
    SHAMAN = { 2008, 20609, 20610, 20776, 20777 }, -- Ancestral Spirit
    MAGE = {},
    WARLOCK = {},
}

-- Structured utility groups per class (highest -> lowest rank) for the UI Utilities section
Data.UtilityGroups = {
    PRIEST = {
        { key = "RESURRECTION", spellIDs = { 20770, 10881, 10880, 2010, 2008, 2006 } },
        { key = "POWER_INFUSION", spellIDs = { 10060 } },
    },
    PALADIN = {
        { key = "REDEMPTION", spellIDs = { 20773, 20772, 10324, 10322, 7328 } },
        { key = "BOP", spellIDs = { 10278, 5599, 1022 } },
        { key = "BOF", spellIDs = { 1044 } },
        { key = "BOSAC", spellIDs = { 6940 } },
        { key = "LAY_ON_HANDS", spellIDs = { 10310, 2800, 633 } },
    },
    DRUID = {
        { key = "REBIRTH", spellIDs = { 20748, 20747, 20742, 20739, 20484 } },
        { key = "SWIFTMEND", spellIDs = { 18562 } },
    },
    SHAMAN = {
        { key = "ANCESTRAL_SPIRIT", spellIDs = { 20777, 20776, 20610, 20609, 2008 } },
    },
    MAGE = {},
    WARLOCK = {},
}

-- Default ready-to-use presets per class
Data.Presets = {
    PRIEST = {
        { key = "BUTTON1", mods = {}, actionType = "heal_tier", spellKey = "HEAL", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { shift = true }, actionType = "heal_tier", spellKey = "HEAL", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON1", mods = { ctrl = true }, actionType = "heal_tier", spellKey = "HEAL", tier = "LOW", combatFallbackTier = "LOW" },
        { key = "BUTTON2", mods = {}, actionType = "heal_tier", spellKey = "FLASH_HEAL", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON2", mods = { shift = true }, actionType = "heal_tier", spellKey = "FLASH_HEAL", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON3", mods = {}, actionType = "heal_tier", spellKey = "RENEW", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { alt = true }, actionType = "dispel", dispelMode = "PRIMARY", combatFallback = "PRIMARY" },
        { key = "BUTTON2", mods = { alt = true }, actionType = "dispel", dispelMode = "SECONDARY", combatFallback = "SECONDARY" },
        { key = "BUTTON3", mods = { shift = true }, actionType = "buff", buffMode = "SMART_BUFF", combatFallbackBuffKey = "FORTITUDE" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
    PALADIN = {
        { key = "BUTTON1", mods = {}, actionType = "heal_tier", spellKey = "FLASH_OF_LIGHT", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { shift = true }, actionType = "heal_tier", spellKey = "FLASH_OF_LIGHT", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON2", mods = {}, actionType = "heal_tier", spellKey = "HOLY_LIGHT", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON2", mods = { shift = true }, actionType = "heal_tier", spellKey = "HOLY_LIGHT", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "heal_tier", spellKey = "HOLY_LIGHT", tier = "LOW", combatFallbackTier = "LOW" },
        { key = "BUTTON3", mods = {}, actionType = "heal_tier", spellKey = "HOLY_SHOCK", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON1", mods = { alt = true }, actionType = "dispel", dispelMode = "PRIMARY", combatFallback = "PRIMARY" },
        { key = "BUTTON3", mods = { shift = true }, actionType = "buff", buffMode = "SMART_BUFF", combatFallbackBuffKey = "BLESSING_KINGS" },
        { key = "BUTTON1", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
    DRUID = {
        { key = "BUTTON1", mods = {}, actionType = "heal_tier", spellKey = "HEALING_TOUCH", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { shift = true }, actionType = "heal_tier", spellKey = "HEALING_TOUCH", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON1", mods = { ctrl = true }, actionType = "heal_tier", spellKey = "HEALING_TOUCH", tier = "LOW", combatFallbackTier = "LOW" },
        { key = "BUTTON2", mods = {}, actionType = "heal_tier", spellKey = "REJUVENATION", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON2", mods = { shift = true }, actionType = "heal_tier", spellKey = "REGROWTH", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { alt = true }, actionType = "dispel", dispelMode = "PRIMARY", combatFallback = "PRIMARY" },
        { key = "BUTTON2", mods = { alt = true }, actionType = "dispel", dispelMode = "SECONDARY", combatFallback = "SECONDARY" },
        { key = "BUTTON3", mods = { shift = true }, actionType = "buff", buffMode = "SMART_BUFF", combatFallbackBuffKey = "MARK_OF_THE_WILD" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
    SHAMAN = {
        { key = "BUTTON1", mods = {}, actionType = "heal_tier", spellKey = "HEALING_WAVE", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { shift = true }, actionType = "heal_tier", spellKey = "HEALING_WAVE", tier = "MAX", combatFallbackTier = "MAX" },
        { key = "BUTTON1", mods = { ctrl = true }, actionType = "heal_tier", spellKey = "HEALING_WAVE", tier = "LOW", combatFallbackTier = "LOW" },
        { key = "BUTTON2", mods = {}, actionType = "heal_tier", spellKey = "LESSER_HEALING_WAVE", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON3", mods = {}, actionType = "heal_tier", spellKey = "CHAIN_HEAL", tier = "EFFICIENT", combatFallbackTier = "EFFICIENT" },
        { key = "BUTTON1", mods = { alt = true }, actionType = "dispel", dispelMode = "PRIMARY", combatFallback = "PRIMARY" },
        { key = "BUTTON2", mods = { alt = true }, actionType = "dispel", dispelMode = "SECONDARY", combatFallback = "SECONDARY" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
    MAGE = {
        { key = "BUTTON1", mods = { alt = true }, actionType = "dispel", dispelMode = "CURSE", combatFallback = "PRIMARY" },
        { key = "BUTTON3", mods = { shift = true }, actionType = "buff", buffMode = "SMART_BUFF", combatFallbackBuffKey = "ARCANE_INTELLECT" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
    WARLOCK = {
        { key = "BUTTON3", mods = { shift = true }, actionType = "buff", buffMode = "SMART_BUFF", combatFallbackBuffKey = "UNENDING_BREATH" },
        { key = "BUTTON2", mods = { ctrl = true }, actionType = "target" },
        { key = "BUTTON2", mods = { ctrl = true, alt = true }, actionType = "menu" },
    },
}
