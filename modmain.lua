GLOBAL.setmetatable(env, { __index = function(t, k) return GLOBAL.rawget(GLOBAL, k) end })

local ENABLE_EMOTION = GetModConfigData("ENABLE_EMOTION")
local EMOTION_CYCLE_DAYS = GetModConfigData("EMOTION_CYCLE_DAYS")
local ANNOUNCE_EMOTION = GetModConfigData("ANNOUNCE_EMOTION")
local BOSS_SUPPRESS_ENABLE = GetModConfigData("BOSS_SUPPRESS_ENABLE")
local SUPPRESS_DAYS = GetModConfigData("SUPPRESS_DAYS")
local CUSTOM_BOSS_ENABLE = GetModConfigData("CUSTOM_BOSS_ENABLE")
local FORCE_EMOTION = GetModConfigData("FORCE_EMOTION")
local FOODTYPE = GLOBAL.FOODTYPE

-- 自定义区域：直接在这里改
local CUSTOM_BOSS_LIST = {
    -- "your_custom_boss_prefab",
}

local EXCLUDE_BOSS_LIST = {
    -- "deerclops",
}

local BOSS_SUPPRESS_OVERRIDE = {
    -- deerclops = 15,
    -- dragonfly = 45,
}

local EMOTION_WEIGHTS = {
    -- angry = 2,
    -- sad = 0,
    -- bored = 1,
}

local BASE_BOSS_LIST = {
    "deerclops",
    "bearger",
    "dragonfly",
    "beequeen",
    "minotaur",
    "klaus",
    "malbatross",
    "toadstool",
    "toadstool_dark",
    "crabking",
    "antlion",
    "stalker",
    "daywalker",
    "daywalker2",
    "eyeofterror",
    "twinofterror1",
    "twinofterror2",
    "alterguardian_phase1",
    "alterguardian_phase2",
    "alterguardian_phase3",
    "mutatedbearger",
    "mutateddeerclops",
    "mutatedwarg",
}

local EMOTIONS = {
    "angry", "sad", "bored", "pain", "gluttony",
    "haste", "fragile", "lucky", "weary", "frenzy",
    "chill", "spark", "shadow", "lunar", "vampire",
    "greedy", "stoic", "berserk", "alchemist", "echo",
}

local EMOTION_TAGS = {
    angry = "daily_emotion_angry",
    sad = "daily_emotion_sad",
    bored = "daily_emotion_bored",
    pain = "daily_emotion_pain",
    gluttony = "daily_emotion_gluttony",
    haste = "daily_emotion_haste",
    fragile = "daily_emotion_fragile",
    lucky = "daily_emotion_lucky",
    weary = "daily_emotion_weary",
    frenzy = "daily_emotion_frenzy",
    chill = "daily_emotion_chill",
    spark = "daily_emotion_spark",
    shadow = "daily_emotion_shadow",
    lunar = "daily_emotion_lunar",
    vampire = "daily_emotion_vampire",
    greedy = "daily_emotion_greedy",
    stoic = "daily_emotion_stoic",
    berserk = "daily_emotion_berserk",
    alchemist = "daily_emotion_alchemist",
    echo = "daily_emotion_echo",
}

local EMOTION_NAMES_ZH = {
    angry = "愤怒", sad = "悲伤", bored = "无聊", pain = "痛苦", gluttony = "暴食",
    haste = "迅捷", fragile = "玻璃大炮", lucky = "幸运", weary = "疲惫", frenzy = "狂热",
    chill = "冰心", spark = "静电", shadow = "暗影", lunar = "月华", vampire = "嗜血",
    greedy = "贪婪", stoic = "坚毅", berserk = "狂战", alchemist = "炼金", echo = "回响",
}

local EMOTION_NAMES_EN = {
    angry = "Angry", sad = "Sad", bored = "Bored", pain = "Pain", gluttony = "Gluttony",
    haste = "Haste", fragile = "Glass Cannon", lucky = "Lucky", weary = "Weary", frenzy = "Frenzy",
    chill = "Chill", spark = "Spark", shadow = "Shadow", lunar = "Lunar", vampire = "Vampire",
    greedy = "Greedy", stoic = "Stoic", berserk = "Berserk", alchemist = "Alchemist", echo = "Echo",
}

local function BuildBossList()
    local result = {}
    local included = {}

    local function add(prefab)
        if prefab and not included[prefab] then
            included[prefab] = true
            result[#result + 1] = prefab
        end
    end

    for _, prefab in ipairs(BASE_BOSS_LIST) do
        add(prefab)
    end

    if CUSTOM_BOSS_ENABLE then
        for _, prefab in ipairs(CUSTOM_BOSS_LIST) do
            add(prefab)
        end
    end

    for _, prefab in ipairs(EXCLUDE_BOSS_LIST) do
        included[prefab] = nil
    end

    local final = {}
    for _, prefab in ipairs(result) do
        if included[prefab] then
            final[#final + 1] = prefab
        end
    end

    return final
end

local BOSS_LIST = BuildBossList()

local current_emotion = nil
local current_day = -1
local player_states = {}

local function Now()
    return GLOBAL.TheSim:GetTime()
end

local function IsServer()
    return GLOBAL.TheNet:GetIsServer()
end

local function GetPlayerState(player)
    local uid = player.userid or tostring(player)
    if not player_states[uid] then
        player_states[uid] = {
            angry_count = 0,
            angry_last_time = -100,
            pain_stacks = 0,
            pain_expire = 0,
            gluttony_stack = 0,
            second_acc = 0,
            five_acc = 0,
        }
    end
    return player_states[uid]
end

local function IsEmotion(player, emotion)
    if not player or not player:IsValid() then return false end
    return player:HasTag(EMOTION_TAGS[emotion])
end

local function IsMoving(inst)
    if not inst then return false end
    if inst.sg and inst.sg.HasStateTag then
        return inst.sg:HasStateTag("moving")
    end
    if inst.components.locomotor and inst.components.locomotor.isrunning ~= nil then
        return inst.components.locomotor.isrunning
    end
    return false
end

local function IsDay(world)
    if not world or not world.state then return true end
    return world.state.isday
end

local function IsNightOrDusk(world)
    if not world or not world.state then return false end
    return not world.state.isday
end

local function ResetPlayerState(player)
    local state = GetPlayerState(player)
    state.angry_count = 0
    state.angry_last_time = -100
    state.pain_stacks = 0
    state.pain_expire = 0
    state.gluttony_stack = 0
    state.second_acc = 0
    state.five_acc = 0

    if player.components.locomotor then
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_sad_speed")
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_haste_speed")
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_weary_speed")
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_chill_speed")
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_stoic_speed")
    end

    if player.components.health and player.components.health.externaldamagetakenmultipliers then
        player.components.health.externaldamagetakenmultipliers:RemoveModifier(player, "daily_pain")
        player.components.health.externaldamagetakenmultipliers:RemoveModifier(player, "daily_bored")
    end
end

local function SetPlayerEmotion(player, emotion)
    if not player or not player:IsValid() then return end

    for _, tag in pairs(EMOTION_TAGS) do
        player:RemoveTag(tag)
    end

    ResetPlayerState(player)

    if emotion then
        player:AddTag(EMOTION_TAGS[emotion])
    end

    player._daily_emotion = emotion
end

local function SyncPlayerEmotion(player, emotion)
    if not player or not player:IsValid() then return end

    local want = emotion and EMOTION_TAGS[emotion] or nil
    local changed = false

    for _, tag in pairs(EMOTION_TAGS) do
        if player:HasTag(tag) and tag ~= want then
            player:RemoveTag(tag)
            changed = true
        end
    end

    if want and not player:HasTag(want) then
        player:AddTag(want)
        changed = true
    end

    if changed then
        ResetPlayerState(player)
    end

    player._daily_emotion = emotion
end

local function ApplyEmotionToAll(emotion)
    for _, player in ipairs(GLOBAL.AllPlayers) do
        SetPlayerEmotion(player, emotion)
    end
end

local function SyncAllPlayers()
    for _, player in ipairs(GLOBAL.AllPlayers) do
        SyncPlayerEmotion(player, current_emotion)
    end
end

local function GetWorldCycles()
    local world = GLOBAL.TheWorld
    if world and world.state and world.state.cycles then
        return world.state.cycles
    end
    return nil
end

local function PickEmotion()
    if FORCE_EMOTION and FORCE_EMOTION ~= "random" and EMOTION_TAGS[FORCE_EMOTION] then
        return FORCE_EMOTION
    end

    local total = 0
    local weights = {}

    for _, emotion in ipairs(EMOTIONS) do
        local w = EMOTION_WEIGHTS[emotion]
        if w == nil then w = 1 end
        if w > 0 then
            weights[emotion] = w
            total = total + w
        end
    end

    if total <= 0 then
        return EMOTIONS[math.random(#EMOTIONS)]
    end

    local r = math.random() * total
    local acc = 0

    for _, emotion in ipairs(EMOTIONS) do
        local w = weights[emotion]
        if w then
            acc = acc + w
            if r <= acc then
                return emotion
            end
        end
    end

    return EMOTIONS[1]
end

local function GetSuppressDays(boss)
    local override = BOSS_SUPPRESS_OVERRIDE[boss]
    if override ~= nil then
        return override
    end
    return SUPPRESS_DAYS
end

local function NewDay(day)
    current_day = day
    local world = GLOBAL.TheWorld

    if not ENABLE_EMOTION then
        current_emotion = nil
        ApplyEmotionToAll(nil)
        return
    end

    if BOSS_SUPPRESS_ENABLE and world and world._daily_emotion_block_until and day < world._daily_emotion_block_until then
        current_emotion = nil
        ApplyEmotionToAll(nil)

        if ANNOUNCE_EMOTION then
            GLOBAL.TheNet:Announce(string.format(
                "[每日情绪] 情绪被压制，剩余 %d 天",
                world._daily_emotion_block_until - day
            ))
        end
        return
    end

    local emotion = PickEmotion()
    current_emotion = emotion
    ApplyEmotionToAll(emotion)

    if ANNOUNCE_EMOTION then
        GLOBAL.TheNet:Announce(string.format(
            "[每日情绪] 今日：%s / %s",
            EMOTION_NAMES_ZH[emotion],
            EMOTION_NAMES_EN[emotion]
        ))
    end
end

for _, boss in ipairs(BOSS_LIST) do
    AddPrefabPostInit(boss, function(inst)
        if not IsServer() then return end

        inst:ListenForEvent("death", function()
            if not BOSS_SUPPRESS_ENABLE then return end

            local days = GetSuppressDays(boss)
            if not days or days <= 0 then return end

            local world = GLOBAL.TheWorld
            local cycles = GetWorldCycles()
            if world and cycles then
                world._daily_emotion_block_until = math.floor(cycles) + days
                current_emotion = nil
                ApplyEmotionToAll(nil)

                if ANNOUNCE_EMOTION then
                    GLOBAL.TheNet:Announce(string.format(
                        "[每日情绪] %s 已被击败，未来 %d 天内不会刷新情绪力量！",
                        inst:GetDisplayName() or boss,
                        days
                    ))
                end
            end
        end)
    end)
end

AddPrefabPostInit("world", function(inst)
    if not IsServer() then return end

    inst:DoTaskInTime(3, function()
        local cycles = GetWorldCycles()
        if cycles then
            NewDay(math.floor(cycles))
        end
    end)

    inst:DoPeriodicTask(1, function()
        local cycles = GetWorldCycles()
        if cycles then
            local day = math.floor(cycles)
            if day ~= current_day and (day % EMOTION_CYCLE_DAYS == 0) then
                NewDay(day)
            end
        end
        SyncAllPlayers()
    end)
end)

AddPlayerPostInit(function(inst)
    if not IsServer() then return end

    inst:DoTaskInTime(1, function()
        SyncPlayerEmotion(inst, current_emotion)
    end)

    inst:DoPeriodicTask(1, function()
        if not inst:IsValid() then return end

        SyncPlayerEmotion(inst, current_emotion)

        local state = GetPlayerState(inst)
        local world = GLOBAL.TheWorld

        if IsEmotion(inst, "sad") then
            if inst.components.moisture then
                inst.components.moisture:DoDelta(1)
            end

            if inst.components.locomotor then
                inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "daily_sad_speed")

                local moisture = inst.components.moisture and inst.components.moisture:GetMoisturePercent() or 0
                local mult = nil

                if moisture >= 1.0 then
                    mult = 5
                elseif moisture >= 0.5 then
                    mult = 2
                elseif moisture >= 0.25 then
                    mult = 1.25
                end

                if mult then
                    if math.random() < 0.1 then
                        mult = 0.01
                    end
                    if math.random() < 0.5 then
                        mult = -mult
                    end
                    inst.components.locomotor:SetExternalSpeedMultiplier(inst, "daily_sad_speed", mult)
                end
            end
        end

        if IsEmotion(inst, "haste") then
            if inst.components.locomotor then
                inst.components.locomotor:SetExternalSpeedMultiplier(inst, "daily_haste_speed", 1.3)
            end
            if inst.components.hunger then
                inst.components.hunger:DoDelta(-0.5, true)
            end
        elseif inst.components.locomotor then
            inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "daily_haste_speed")
        end

        if IsEmotion(inst, "weary") then
            if inst.components.locomotor then
                inst.components.locomotor:SetExternalSpeedMultiplier(inst, "daily_weary_speed", 0.85)
            end
        elseif inst.components.locomotor then
            inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "daily_weary_speed")
        end

        if IsEmotion(inst, "chill") then
            if inst.components.locomotor then
                inst.components.locomotor:SetExternalSpeedMultiplier(inst, "daily_chill_speed", 0.9)
            end
            if inst.components.temperature then
                local temp = inst.components.temperature:GetCurrent()
                if temp > 30 then
                    inst.components.temperature:SetTemperature(temp - 5)
                end
            end
        elseif inst.components.locomotor then
            inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "daily_chill_speed")
        end

        if IsEmotion(inst, "stoic") then
            if inst.components.locomotor then
                inst.components.locomotor:SetExternalSpeedMultiplier(inst, "daily_stoic_speed", 0.9)
            end
        elseif inst.components.locomotor then
            inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "daily_stoic_speed")
        end

        if IsEmotion(inst, "frenzy") then
            if inst.components.hunger then
                inst.components.hunger:DoDelta(-0.5, true)
            end
        end

        if IsEmotion(inst, "greedy") then
            if inst.components.hunger then
                inst.components.hunger:DoDelta(-0.3, true)
            end
        end

        if IsEmotion(inst, "shadow") then
            if IsNightOrDusk(world) and inst.components.sanity then
                inst.components.sanity:DoDelta(0.5)
            end
        end

        if IsEmotion(inst, "lunar") then
            if IsDay(world) and inst.components.sanity then
                inst.components.sanity:DoDelta(1)
            end
        end

        if IsEmotion(inst, "alchemist") then
            if inst.components.health and not inst.components.health:IsDead() then
                inst.components.health:DoDelta(1)
            end
        end

        state.five_acc = state.five_acc + 1
        if state.five_acc >= 5 then
            state.five_acc = 0
            if IsEmotion(inst, "echo") then
                if inst.components.health and not inst.components.health:IsDead() then
                    inst.components.health:DoDelta(2)
                end
                if inst.components.sanity then
                    inst.components.sanity:DoDelta(2)
                end
            end
        end

        state.second_acc = state.second_acc + 1
        if state.second_acc >= 10 then
            state.second_acc = 0
            if IsEmotion(inst, "spark") and inst.components.sanity then
                inst.components.sanity:DoDelta(-2)
            end
        end

        if IsEmotion(inst, "pain") then
            local now = Now()
            if state.pain_expire < now then
                state.pain_stacks = 0
                if inst.components.health and inst.components.health.externaldamagetakenmultipliers then
                    inst.components.health.externaldamagetakenmultipliers:RemoveModifier(inst, "daily_pain")
                end
            else
                if inst.components.health and inst.components.health.externaldamagetakenmultipliers then
                    local defense_mult = 1 - state.pain_stacks * 0.1
                    inst.components.health.externaldamagetakenmultipliers:SetModifier(inst, defense_mult, "daily_pain")
                end
            end
        end
    end)
end)

AddComponentPostInit("combat", function(self)
    local _oldGetAttacked = self.GetAttacked

    function self:GetAttacked(attacker, damage, weapon, stimuli, spdamage)
        if not IsServer() then
            return _oldGetAttacked(self, attacker, damage, weapon, stimuli, spdamage)
        end

        local victim = self.inst
        local now = Now()
        local world = GLOBAL.TheWorld

        if attacker and attacker:HasTag(EMOTION_TAGS.angry) then
            local state = GetPlayerState(attacker)
            if (now - state.angry_last_time) <= 2 then
                state.angry_count = state.angry_count + 1
            else
                state.angry_count = 1
            end
            state.angry_last_time = now

            local base = damage
            local total = 0
            for i = 1, state.angry_count do
                total = total + base * (2 ^ i)
            end
            damage = total
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.fragile) then
            damage = damage * 1.5
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.bored) then
            if not IsMoving(attacker) then
                damage = damage * 0.1
            else
                damage = damage * 10
            end
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.berserk) then
            local hp_percent = 1
            if attacker.components.health and attacker.components.health.maxhealth > 0 then
                hp_percent = attacker.components.health.currenthealth / attacker.components.health.maxhealth
            end
            damage = damage * (1 + (1 - hp_percent))
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.spark) then
            if math.random() < 0.25 then
                damage = damage + 50
            end
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.shadow) then
            if IsNightOrDusk(world) then
                damage = damage * 1.3
            elseif IsDay(world) then
                damage = damage * 0.8
            end
        end

        if attacker and attacker:HasTag(EMOTION_TAGS.lunar) then
            if IsDay(world) then
                damage = damage * 1.3
            else
                damage = damage * 0.8
            end
        end

        if victim then
            if victim:HasTag(EMOTION_TAGS.lucky) then
                if math.random() < 0.2 then
                    return nil
                end
            end

            if victim:HasTag(EMOTION_TAGS.angry) then
                local state = GetPlayerState(victim)
                if (now - state.angry_last_time) <= 2 then
                    damage = damage * 2
                end
            end

            if victim:HasTag(EMOTION_TAGS.bored) then
                if IsMoving(victim) then
                    damage = damage * 10
                else
                    damage = damage * 0.1
                end
            end

            if victim:HasTag(EMOTION_TAGS.weary) then
                damage = damage * 0.7
            end

            if victim:HasTag(EMOTION_TAGS.fragile) then
                damage = damage * 1.2
            end

            if victim:HasTag(EMOTION_TAGS.stoic) then
                damage = damage * 0.75
            end

            if victim:HasTag(EMOTION_TAGS.berserk) then
                damage = damage * 1.2
            end

            if victim:HasTag(EMOTION_TAGS.echo) then
                damage = damage * 1.1
            end

            if victim:HasTag(EMOTION_TAGS.shadow) then
                if IsNightOrDusk(world) then
                    damage = damage * 0.8
                end
            end

            if victim:HasTag(EMOTION_TAGS.lunar) then
                if IsDay(world) then
                    damage = damage * 0.8
                end
            end

            if victim:HasTag(EMOTION_TAGS.chill) then
                local is_fire = false
                if spdamage then
                    for _, v in ipairs(spdamage) do
                        if v.type == "FIRE" or v.type == "BURN" then
                            is_fire = true
                        end
                    end
                end
                if attacker and (attacker:HasTag("fire") or attacker:HasTag("firehound") or attacker.prefab == "dragonfly" or attacker.prefab == "lavae") then
                    is_fire = true
                end
                if is_fire then
                    damage = damage * 0.5
                end
            end

            if victim:HasTag(EMOTION_TAGS.pain) then
                local state = GetPlayerState(victim)
                if state.pain_expire < now then
                    state.pain_stacks = 0
                end

                local result
                for i = 1, 3 do
                    state.pain_stacks = math.min(state.pain_stacks + 1, 10)
                    state.pain_expire = now + 60

                    if victim.components.health and victim.components.health.externaldamagetakenmultipliers then
                        local defense_mult = 1 - state.pain_stacks * 0.1
                        victim.components.health.externaldamagetakenmultipliers:SetModifier(victim, defense_mult, "daily_pain")
                    end

                    result = _oldGetAttacked(self, attacker, damage, weapon, stimuli, spdamage)

                    if not victim:IsValid() then break end
                    if victim.components.health and victim.components.health:IsDead() then break end
                end
                return result
            end
        end

        local result = _oldGetAttacked(self, attacker, damage, weapon, stimuli, spdamage)

        if attacker and attacker:IsValid() then
            if attacker:HasTag(EMOTION_TAGS.frenzy) then
                if attacker.components.health and not attacker.components.health:IsDead() then
                    attacker.components.health:DoDelta(2)
                end
                if attacker.components.sanity then
                    attacker.components.sanity:DoDelta(2)
                end
            end

            if attacker:HasTag(EMOTION_TAGS.vampire) then
                if attacker.components.health and not attacker.components.health:IsDead() then
                    attacker.components.health:DoDelta(damage * 0.05)
                end
            end
        end

        return result
    end

    local _oldGetAttackPeriod = self.GetAttackPeriod or function(combat)
        return combat.attackperiod or 1
    end

    function self:GetAttackPeriod()
        local period = _oldGetAttackPeriod(self)
        local inst = self.inst

        if inst then
            if inst:HasTag(EMOTION_TAGS.bored) then
                if IsMoving(inst) then
                    period = period / 10
                else
                    period = period * 10
                end
            end
            if inst:HasTag(EMOTION_TAGS.haste) then
                period = period / 1.2
            end
            if inst:HasTag(EMOTION_TAGS.weary) then
                period = period * 1.2
            end
        end

        return period
    end
end)

AddComponentPostInit("freezable", function(self)
    local _oldFreeze = self.Freeze
    function self:Freeze(...)
        if not IsServer() then
            return _oldFreeze(self, ...)
        end
        if self.inst and self.inst:HasTag(EMOTION_TAGS.chill) then
            return
        end
        return _oldFreeze(self, ...)
    end
end)

AddComponentPostInit("sanity", function(self)
    local _oldDoDelta = self.DoDelta
    function self:DoDelta(delta, ...)
        if IsServer() and self.inst and delta and delta < 0 and self.inst:HasTag(EMOTION_TAGS.stoic) then
            delta = delta * 0.75
        end
        return _oldDoDelta(self, delta, ...)
    end
end)

AddComponentPostInit("lootdropper", function(self)
    local _oldDropLoot = self.DropLoot
    function self:DropLoot(pt, ...)
        _oldDropLoot(self, pt, ...)
        if not IsServer() then return end
        local attacker = self.inst.components.combat and self.inst.components.combat.lastattacker
        if attacker and attacker:HasTag(EMOTION_TAGS.greedy) then
            if math.random() < 0.15 then
                _oldDropLoot(self, pt, ...)
            end
        end
    end
end)

local function EnsureEdibleForGluttony(item)
    if not item or not item:IsValid() then return end
    if item.components.edible then return end
    if item:HasTag("_gluttony_edible") then return end
    if not item:HasTag("_inventoryitem") then return end

    item:AddComponent("edible")
    item.components.edible.foodtype = FOODTYPE.GENERIC
    item.components.edible.healthvalue = 1
    item.components.edible.hungervalue = 1
    item.components.edible.sanityvalue = -1
    item:AddTag("_gluttony_edible")
end

local function CheckGluttonyItem(item)
    EnsureEdibleForGluttony(item)
    if item and item.components.container then
        for _, v in pairs(item.components.container.slots) do
            EnsureEdibleForGluttony(v)
        end
    end
end

AddPlayerPostInit(function(inst)
    if not IsServer() then return end

    inst:DoPeriodicTask(1, function()
        if not inst:IsValid() then return end
        if IsEmotion(inst, "gluttony") and inst.components.inventory then
            for _, item in pairs(inst.components.inventory.itemslots) do
                CheckGluttonyItem(item)
            end
            for _, item in pairs(inst.components.inventory.equipslots) do
                CheckGluttonyItem(item)
            end
        end
    end)
end)

AddComponentPostInit("eater", function(self)
    local _oldEat = self.Eat
    function self:Eat(inst, ...)
        local eater = self.inst
        if IsServer() and eater and eater:HasTag(EMOTION_TAGS.gluttony) and inst and inst.components.edible then
            local edible = inst.components.edible
            if edible.foodtype and edible.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                state.gluttony_stack = math.min(state.gluttony_stack + 1, 3)
            end
        end
        return _oldEat(self, inst, ...)
    end
end)

AddComponentPostInit("edible", function(self)
    local _oldGetHunger = self.GetHunger
    function self:GetHunger(eater)
        local val = _oldGetHunger(self, eater)
        if not eater then return val end

        if eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = math.min(val, 1)
            end
        end

        if eater:HasTag(EMOTION_TAGS.alchemist) then
            val = val * 0.8
        end

        return val
    end

    local _oldGetHealth = self.GetHealth
    function self:GetHealth(eater)
        local val = _oldGetHealth(self, eater)
        if not eater then return val end

        if eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = math.min(val, 1)
            end
        end

        if eater:HasTag(EMOTION_TAGS.alchemist) then
            val = val * 1.5
        end

        return val
    end

    local _oldGetSanity = self.GetSanity
    function self:GetSanity(eater)
        local val = _oldGetSanity(self, eater)
        if not eater then return val end

        if eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = -1
            end
        end

        if eater:HasTag(EMOTION_TAGS.alchemist) then
            val = val * 1.5
        end

        return val
    end
end)