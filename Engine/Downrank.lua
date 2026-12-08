local _, ns = ...

local Compat = ns.Compat
local Scanner = ns.Scanner

local Downrank = {
    calculated = {}, -- spellKey -> { ranks = {...}, tiers = { LOW = entry, EFFICIENT = entry, MAX = entry } }
    lastBonusHealing = 0,
    lastPlayerLevel = 1,
}
ns.Downrank = Downrank

local function ComputeRankStats(rEntry, bonusHealing, playerLevel, applyForeverPenalty)
    local liveMana = Compat.GetSpellManaCost(rEntry.spellID)
    local manaCost = (liveMana and liveMana > 0) and liveMana or (rEntry.mana or 0)

    local parsedTooltipHeal = Compat.ParseTooltipHealValues(rEntry.spellID)
    local tableAvg = (rEntry.minHeal and rEntry.maxHeal) and ((rEntry.minHeal + rEntry.maxHeal) * 0.5) or nil

    local baseAvg = tableAvg or parsedTooltipHeal or 100
    -- Sub-20 spell coefficient penalty (Classic rule)
    local learnedLevel = rEntry.level or playerLevel
    local sub20Penalty = 1.0
    if learnedLevel < 20 then
        sub20Penalty = math.max(0.05, 1.0 - (20 - learnedLevel) * 0.0375)
    end

    -- WoW Forever progressive penalty when > 18 levels below player level
    local foreverPenalty = 1.0
    if applyForeverPenalty and (playerLevel - learnedLevel) > 18 then
        local over = (playerLevel - learnedLevel) - 18
        foreverPenalty = math.max(0.10, 1.0 - over * 0.05)
    end

    local scalingRatio = sub20Penalty * foreverPenalty
    local coeff = rEntry.coeff or (1.5 / 3.5)
    local effectiveHeal
    if tableAvg then
        effectiveHeal = tableAvg + bonusHealing * coeff * scalingRatio
        -- If live tooltip parsed cleanly and is higher (e.g., talents or Forever buffed base values), blend safely
        if parsedTooltipHeal and parsedTooltipHeal > effectiveHeal * 0.90 and parsedTooltipHeal < effectiveHeal * 2.5 then
            effectiveHeal = parsedTooltipHeal
        end
    else
        effectiveHeal = (parsedTooltipHeal or 100)
    end

    local hpm = (manaCost > 0) and (effectiveHeal / manaCost) or effectiveHeal

    return {
        spellKey = rEntry.spellKey,
        rank = rEntry.rank,
        spellID = rEntry.spellID,
        level = learnedLevel,
        name = rEntry.name,
        subtext = rEntry.subtext,
        iconID = rEntry.iconID,
        castSpec = rEntry.castSpec,
        manaCost = manaCost,
                        effectiveHeal = effectiveHeal,
        hpm = hpm,
        scalingPct = math.floor(scalingRatio * 100 + 0.5),
        scalingRatio = scalingRatio,
    }
end

function Downrank.Recalculate()
    Downrank.calculated = {}

    local prof = ns.Database.GetProfile()
    local bonusHealing = Compat.GetSpellBonusHealing()
    local playerLevel = UnitLevel("player") or 60
    local applyForever = prof.applyForeverDownrankPenalty ~= false
    local efficientMinRatio = math.max(0.05, math.min(1.0, (prof.efficientMinPct or 35) / 100))
    local lowMinRatio = math.max(0.05, math.min(1.0, (prof.lowMinPct or 20) / 100))

    Downrank.lastBonusHealing = bonusHealing
    Downrank.lastPlayerLevel = playerLevel

    for spellKey, rawRanks in pairs(Scanner.learnedHealRanks) do
        local statsList = {}
        for i = 1, #rawRanks do
            statsList[#statsList + 1] = ComputeRankStats(rawRanks[i], bonusHealing, playerLevel, applyForever)
        end

        if #statsList > 0 then
            -- MAX: highest learned rank (last in sorted list)
            local maxEntry = statsList[#statsList]
            local maxHeal = math.max(1, maxEntry.effectiveHeal)

            -- EFFICIENT: highest HPM among ranks healing >= efficientMinRatio * maxHeal
            local effEntry = nil
            for i = 1, #statsList do
                local s = statsList[i]
                if s.effectiveHeal >= (maxHeal * efficientMinRatio) then
                    if not effEntry or s.hpm > effEntry.hpm or (math.abs(s.hpm - effEntry.hpm) < 0.01 and s.rank > effEntry.rank) then
                        effEntry = s
                    end
                end
            end
            effEntry = effEntry or maxEntry

            -- LOW: lowest mana cost rank healing >= lowMinRatio * maxHeal
            local lowEntry = nil
            for i = 1, #statsList do
                local s = statsList[i]
                if s.effectiveHeal >= (maxHeal * lowMinRatio) then
                    if not lowEntry or s.manaCost < lowEntry.manaCost then
                        lowEntry = s
                    end
                end
            end
            lowEntry = lowEntry or statsList[1]

            -- Ensure ordering sanity: if lowEntry ended up higher than effEntry, keep lowEntry <= effEntry
            if lowEntry.rank > effEntry.rank then
                lowEntry = effEntry
            end

            for i = 1, #statsList do
                statsList[i].isMaxRank = (statsList[i].spellID == maxEntry.spellID)
            end

            Downrank.calculated[spellKey] = {
                ranks = statsList,
                tiers = {
                    LOW = lowEntry,
                    EFFICIENT = effEntry,
                    MAX = maxEntry,
                },
            }
        end
    end
end

function Downrank.GetSpellData(spellKey)
    return Downrank.calculated[spellKey]
end

function Downrank.ResolveTier(spellKey, tier, fixedRank)
    local calc = Downrank.calculated[spellKey]
    if not calc or not calc.ranks or #calc.ranks == 0 then
        return nil
    end
    if tier == "FIXED" and fixedRank then
        for i = 1, #calc.ranks do
            if calc.ranks[i].rank == fixedRank then
                return calc.ranks[i]
            end
        end
        return calc.tiers.MAX
    end
    if tier == "LOW" then
        return calc.tiers.LOW
    elseif tier == "MAX" then
        return calc.tiers.MAX
    else
        return calc.tiers.EFFICIENT
    end
end

function Downrank.PickSmartRankOutOfCombat(spellKey, unit, fallbackTier)
    local fallback = Downrank.ResolveTier(spellKey, fallbackTier or "EFFICIENT")
    if InCombatLockdown() or not unit or not UnitExists(unit) then
        return fallback
    end

    local calc = Downrank.calculated[spellKey]
    if not calc or not calc.ranks or #calc.ranks == 0 then
        return fallback
    end

    local _, _, missingHP = Compat.GetUnitHealthInfo(unit)
    local availMana = Compat.GetPlayerMana()
    if missingHP == nil then
        return fallback
    end

    -- Filter by affordable mana if mana is readable
    local candidates = {}
    if availMana ~= nil then
        for i = 1, #calc.ranks do
            if calc.ranks[i].manaCost <= availMana then
                candidates[#candidates + 1] = calc.ranks[i]
            end
        end
    end
    if #candidates == 0 then
        -- Either mana wasn't readable or player is below cheapest rank; use cheapest/all
        if availMana ~= nil then
            return calc.ranks[1]
        end
        candidates = calc.ranks
    end

    if missingHP <= 0 then
        return calc.tiers.LOW and (availMana == nil or calc.tiers.LOW.manaCost <= availMana) and calc.tiers.LOW or candidates[1]
    end

    local prof = ns.Database.GetProfile()
    local overhealMult = 1 + ((prof.smartOverhealPct or 10) / 100)
    local maxTargetHeal = missingHP * overhealMult

    -- 1) Highest-HPM affordable rank within [missingHP, missingHP * (1 + overhealPct)]
    local bestInWindow = nil
    for i = 1, #candidates do
        local r = candidates[i]
        if r.effectiveHeal >= missingHP and r.effectiveHeal <= maxTargetHeal then
            if not bestInWindow or r.hpm > bestInWindow.hpm then
                bestInWindow = r
            end
        end
    end
    if bestInWindow then
        return bestInWindow
    end

    -- 2) Smallest affordable rank that covers missingHP
    for i = 1, #candidates do
        if candidates[i].effectiveHeal >= missingHP then
            return candidates[i]
        end
    end

    -- 3) Otherwise maximize healing possible given available mana
    return candidates[#candidates]
end
