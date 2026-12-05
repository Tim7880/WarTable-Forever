local _, FLT = ...

-- WarTable Forever: the plan, per toon. Written from the plan docs:
--   WoW Forever Toon Roster & Profession Plan
--   WoW Forever Gold, Profession & Leveling Steps
-- Later the companion program rewrites this file from those docs; for now it is kept by hand.
-- This file ships with the addon from day one, so a rewrite is picked up by /reload or a toon switch.
--
-- Toons are keyed by in-game character name. Each step:
--   id    unique within the toon (used to remember a manual tick)
--   stage stage number from the steps doc
--   tag   "Gold", "Profession", "Level" or a mix
--   text  what to do and when to stop
--   from  (optional) character level the step starts at
--   done  (optional) conditions the game can check; all must be true:
--           { "level", 20 }                  character level 20 or more
--           { "skill", "Skinning", 150 }     current skill 150 or more
--           { "cap",   "Skinning", 225 }     skill cap 225 or more (the rank is trained)
--           { "known", "Mining" }            the profession is learned
--         done = { any = true, ... } is done when any one condition is true (a "stop at X, Y or Z" step).
--         Without done, the step is ticked by hand (click it in the This Toon tab).

FLT.WT_PLAN = {
  updated = "2026-12-05",
  toons = {
    -- HORDE ------------------------------------------------------------------------------------
    Sakhalka = {
      faction = "Horde", role = "Orc Rogue: Skinning + Leatherworking",
      steps = {
        { id = "s1", stage = 1, tag = "Profession", text = "Train Expert Skinning in Orgrimmar (50s).",
          done = { { "cap", "Skinning", 225 } } },
        { id = "s2", stage = 1, tag = "Gold + Level + Profession",
          text = "Skin Ornery Plainstriders in the southern Barrens. Stop at Skinning 150, a full bag, or level 18.",
          done = { any = true, { "skill", "Skinning", 150 }, { "level", 18 } } },
        { id = "s3", stage = 2, tag = "Profession",
          text = "Leatherworking from 104 to 150 with your own leather. Then it sits at the cap until level 20.",
          done = { { "skill", "Leatherworking", 150 } } },
        { id = "s4", stage = 3, tag = "Level",
          text = "Level 16 to 20 through Stonetalon and Ashenvale. Pick Pocket every humanoid on the way.",
          done = { { "level", 20 } } },
        { id = "s5", stage = 3, tag = "Profession", from = 20,
          text = "Train Expert Leatherworking (50s), and learn Pick Lock if you don't have it yet.",
          done = { { "cap", "Leatherworking", 225 } } },
        { id = "s6", stage = 3, tag = "Level", text = "Keep going to level 25 for the Rogue Legacy point.",
          done = { { "level", 25 } } },
        { id = "s7", stage = 4, tag = "Gold", from = 20,
          text = "Open the junkboxes you pickpocket. They hold coin and items to sell." },
      },
    },
    Varasil = {
      faction = "Horde", role = "Tauren Druid: Herbalism + Alchemy",
      steps = {
        { id = "v1", stage = 2, tag = "Profession",
          text = "Alchemy from 89 toward 150 with Jodani's herbs. When you run out, herb in the Barrens. Stop at 150.",
          done = { { "skill", "Alchemy", 150 } } },
        { id = "v2", stage = 3, tag = "Level", text = "Once Alchemy is at 150, level 10 to 20.",
          done = { { "level", 20 } } },
        { id = "v3", stage = 3, tag = "Profession", from = 20, text = "Train Expert Alchemy (50s).",
          done = { { "cap", "Alchemy", 225 } } },
      },
    },
    Jodani = {
      faction = "Horde", role = "Tauren Hunter: gatherer-banker (Herbalism + Skinning)",
      steps = {
        { id = "j1", stage = 1, tag = "Gold + Level",
          text = "One session skinning and herbing in Thousand Needles (or Stonetalon). Stop when your bags are full." },
        { id = "j2", stage = 1, tag = "Profession",
          text = "Train Expert Herbalism in Thunder Bluff (50s). Short of gold? Do the session above first.",
          done = { { "cap", "Herbalism", 225 } } },
        { id = "j3", stage = 1, tag = "Gold",
          text = "Banker run: mail Light and Medium Leather to Sakhalka and herbs to Varasil. Post the rest in full stacks once it beats the vendor price. Keep one stack of Heavy Leather." },
        { id = "j4", stage = 1, tag = "Gold",
          text = "Mail each crafter its next training cost plus about 20 silver for recipes." },
        { id = "j5", stage = 4, tag = "Gold + Level", from = 26,
          text = "Farm Pesterhide Hyenas in Thousand Needles for leather, levels 26 to 29. The best gold on your roster.",
          done = { { "level", 29 } } },
        { id = "j6", stage = 4, tag = "Gold",
          text = "Spend Legacy points on Bountiful Harvest for more Scarce materials, which sell well." },
      },
    },
    Daans = {
      faction = "Horde", role = "Skyborne Hunter: Mining + Blacksmithing",
      steps = {
        { id = "d1", stage = 2, tag = "Profession", text = "Blacksmithing from 44 to 50.",
          done = { { "skill", "Blacksmithing", 50 } } },
        { id = "d2", stage = 2, tag = "Profession", text = "Train Journeyman Blacksmithing.",
          done = { { "cap", "Blacksmithing", 150 } } },
        { id = "d3", stage = 2, tag = "Profession", text = "Make the Copper Rod Takluzzaka needs for Enchanting, and mail it." },
        { id = "d4", stage = 2, tag = "Gold",
          text = "Mine Copper and Tin for your own Blacksmithing, with spare ore for Jarnaj. Gold saved, not made." },
      },
    },
    Jarnaj = {
      faction = "Horde", role = "Undead Warlock: Mining + Engineering",
      steps = {
        { id = "w1", stage = 2, tag = "Profession", text = "Train Journeyman Mining at the Undercity (about 5s).",
          done = { { "cap", "Mining", 150 } } },
        { id = "w2", stage = 2, tag = "Profession", text = "Train Journeyman Engineering at the Undercity (about 5s).",
          done = { { "cap", "Engineering", 150 } } },
        { id = "w3", stage = 2, tag = "Profession",
          text = "Mine Copper and Tin in Tirisfal and Silverpine until Mining reaches 75 or more.",
          done = { { "skill", "Mining", 75 } } },
        { id = "w4", stage = 2, tag = "Profession",
          text = "Engineering from 63 toward 150. Use ore from Jarnaj and Daans; buy Bronze Bars if short. Stop when skill-ups stop.",
          done = { { "skill", "Engineering", 150 } } },
        { id = "w5", stage = 2, tag = "Gold",
          text = "Scarlet Crusade camps in Tirisfal Glades (levels 6 to 11), mining Copper and Tin on the way." },
      },
    },
    Takluzzaka = {
      faction = "Horde", role = "Troll Mage: Tailoring + Enchanting",
      steps = {
        { id = "t1", stage = 2, tag = "Profession",
          text = "Disenchant every green in the mailbox and push Enchanting to 50.",
          done = { { "skill", "Enchanting", 50 } } },
        { id = "t2", stage = 2, tag = "Profession", text = "Train Journeyman Enchanting (about 5s).",
          done = { { "cap", "Enchanting", 150 } } },
        { id = "t3", stage = 2, tag = "Profession",
          text = "Spend the rest of the session on Tailoring with the bank's Linen and Wool." },
        { id = "t4", stage = 3, tag = "Level", text = "Level 12 to 20 through the Kolkar camps and Silverpine.",
          done = { { "level", 20 } } },
        { id = "t5", stage = 3, tag = "Profession", from = 20, text = "Train Expert Tailoring (50s).",
          done = { { "cap", "Tailoring", 225 } } },
      },
    },
    Illithiad = {
      faction = "Horde", role = "Skyborne Rogue: flex toon, job not chosen yet",
      steps = {
        { id = "i1", stage = 1, tag = "Level", text = "Quest normally and Pick Pocket every humanoid for coin." },
        { id = "i2", stage = 1, tag = "Profession", from = 10,
          text = "Learn Mining and Herbalism. Both are cheap and can be dropped later.",
          done = { { "known", "Mining" }, { "known", "Herbalism" } } },
        { id = "i3", stage = 1, tag = "Gold", text = "Mail everything you gather to Jodani to sell or feed the crafters." },
      },
    },
    -- ALLIANCE ---------------------------------------------------------------------------------
    Constiffana = {
      faction = "Alliance", role = "Human Rogue: Skinning + Leatherworking",
      steps = {
        { id = "c1", stage = 1, tag = "Profession", from = 10, text = "Train Journeyman Skinning.",
          done = { { "cap", "Skinning", 150 } } },
        { id = "c2", stage = 1, tag = "Profession", from = 10, text = "Train Journeyman Leatherworking.",
          done = { { "cap", "Leatherworking", 150 } } },
        { id = "c3", stage = 2, tag = "Gold + Profession",
          text = "Follow Sakhalka's Stage 1 and 2 steps in Alliance zones." },
      },
    },
    Ullithor   = { faction = "Alliance", role = "Night Elf Druid: Herbalism + Alchemy", steps = {} },
    Galaurissa = { faction = "Alliance", role = "Night Elf Hunter: gatherer-banker (Herbalism + Skinning)", steps = {} },
    Arrailo    = { faction = "Alliance", role = "Dwarf Hunter: Mining + Blacksmithing", steps = {} },
    Bertimillus = { faction = "Alliance", role = "Gnome Warlock: Mining + Engineering", steps = {} },
    Miranvila  = { faction = "Alliance", role = "Skyborne Mage: Tailoring + Enchanting", steps = {} },
  },
}
