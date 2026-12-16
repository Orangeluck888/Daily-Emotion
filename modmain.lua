GLOBAL.setmetatable(env, { __index = function(t, k) return GLOBAL.rawget(GLOBAL, k) end })

-- 向严格模式声明接下来要使用的全局变量
GLOBAL.global("_daily_emotion_current")

local ENABLE_EMOTION = GetModConfigData("ENABLE_EMOTION")
local EMOTION_CYCLE_DAYS = GetModConfigData("EMOTION_CYCLE_DAYS")
local ANNOUNCE_EMOTION = GetModConfigData("ANNOUNCE_EMOTION")
local FOODTYPE = GLOBAL.FOODTYPE

local EMOTIONS = { "angry", "sad", "bored", "pain", "gluttony" }
local EMOTION_TAGS = {
    angry = "daily_emotion_angry",
    sad = "daily_emotion_sad",
    bored = "daily_emotion_bored",
    pain = "daily_emotion_pain",
    gluttony = "daily_emotion_gluttony",
}
local EMOTION_NAMES_ZH = { angry = "愤怒", sad = "悲伤", bored = "无聊", pain = "痛苦", gluttony = "暴食" }
local EMOTION_NAMES_EN = { angry = "Angry", sad = "Sad", bored = "Bored", pain = "Pain", gluttony = "Gluttony" }

local current_emotion = nil
local current_day = -1
local player_states = {}

local function Now()
    if GLOBAL.GetTime then
        return GLOBAL.GetTime()
    end
    return os.time()
end

local function GetPlayerState(player)
    local uid = player.userid or tostring(player)
    if not player_states[uid] then
        player_states[uid] = {
            angry_count = 0,
            angry_last_time = -100,
            pain_stacks = 0,
            pain_expire = 0,
            pain_chain = 0,
            gluttony_stack = 0,
        }
    end
    return player_states[uid]
end

local function IsEmotion(player, emotion)
    if not player or not player:IsValid() then return false end
    return player:HasTag(EMOTION_TAGS[emotion])
end

local function ResetPlayerState(player)
    local state = GetPlayerState(player)
    state.angry_count = 0
    state.angry_last_time = -100
    state.pain_stacks = 0
    state.pain_expire = 0
    state.pain_chain = 0
    state.gluttony_stack = 0
    if player.components.locomotor then
        player.components.locomotor:RemoveExternalSpeedMultiplier(player, "daily_sad_speed")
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
        SyncPlayerEmotion(player, GLOBAL._daily_emotion_current)
    end
end

local function NewDay(day)
    current_day = day
    if not ENABLE_EMOTION then
        current_emotion = nil
        GLOBAL._daily_emotion_current = nil
        ApplyEmotionToAll(nil)
        return
    end
    local emotion = EMOTIONS[math.random(#EMOTIONS)]
    current_emotion = emotion
    GLOBAL._daily_emotion_current = emotion
    ApplyEmotionToAll(emotion)
    if ANNOUNCE_EMOTION then
        TheNet:Announce(string.format("[每日情绪] 今日：%s / %s", EMOTION_NAMES_ZH[emotion], EMOTION_NAMES_EN[emotion]))
    end
end

local function GetWorldCycles(inst)
    if inst and inst.state and inst.state.cycles then
        return inst.state.cycles
    end
    local world = GLOBAL.TheWorld
    if world and world.state and world.state.cycles then
        return world.state.cycles
    end
    return nil
end

AddPrefabPostInit("world", function(inst)
    if not GLOBAL.TheNet:GetIsServer() then return end

    inst:DoTaskInTime(3, function()
        local cycles = GetWorldCycles(inst)
        if cycles then
            NewDay(math.floor(cycles))
        end
    end)

    inst:DoPeriodicTask(1, function()
        local cycles = GetWorldCycles(inst)
        if cycles then
            local day = math.floor(cycles)
            if day ~= current_day and (day % EMOTION_CYCLE_DAYS == 0) then
                NewDay(day)
            end
        end
    end)

    inst:DoPeriodicTask(1, function()
        SyncAllPlayers()
    end)
end)

AddPlayerPostInit(function(inst)
    if not GLOBAL.TheNet:GetIsServer() then return end

    inst:DoTaskInTime(1, function()
        SyncPlayerEmotion(inst, GLOBAL._daily_emotion_current)
    end)

    inst:DoPeriodicTask(1, function()
        if not inst:IsValid() then return end
        SyncPlayerEmotion(inst, GLOBAL._daily_emotion_current)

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
    end)
end)

AddComponentPostInit("combat", function(self)
    local _oldGetAttacked = self.GetAttacked
    function self:GetAttacked(attacker, damage, weapon, stimuli, spdamage)
        local victim = self.inst
        local now = Now()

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

        if victim and victim:HasTag(EMOTION_TAGS.angry) then
            local state = GetPlayerState(victim)
            if (now - state.angry_last_time) <= 2 then
                damage = damage * 2
            end
        end

        if victim and victim:HasTag(EMOTION_TAGS.pain) then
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

        return _oldGetAttacked(self, attacker, damage, weapon, stimuli, spdamage)
    end

    local _oldGetAttackPeriod = self.GetAttackPeriod or function(combat)
        return combat.attackperiod or 1
    end
    function self:GetAttackPeriod()
        local period = _oldGetAttackPeriod(self)
        local inst = self.inst
        if inst and inst:HasTag(EMOTION_TAGS.bored) then
            local moving = inst.sg ~= nil and inst.sg:HasStateTag("moving")
            if moving then
                period = period / 10
            else
                period = period * 10
            end
        end
        return period
    end
end)

AddPlayerPostInit(function(inst)
    if not GLOBAL.TheNet:GetIsServer() then return end

    inst:DoPeriodicTask(0.5, function()
        if not inst:IsValid() then return end
        if IsEmotion(inst, "bored") then
            local moving = inst.sg ~= nil and inst.sg:HasStateTag("moving")
            if inst.components.health and inst.components.health.externaldamagetakenmultipliers then
                if moving then
                    inst.components.health.externaldamagetakenmultipliers:SetModifier(inst, 10, "daily_bored")
                else
                    inst.components.health.externaldamagetakenmultipliers:SetModifier(inst, 0.1, "daily_bored")
                end
            end
        else
            if inst.components.health and inst.components.health.externaldamagetakenmultipliers then
                inst.components.health.externaldamagetakenmultipliers:RemoveModifier(inst, "daily_bored")
            end
        end
    end)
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
    if not GLOBAL.TheNet:GetIsServer() then return end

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
        if eater and eater:HasTag(EMOTION_TAGS.gluttony) and inst and inst.components.edible then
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
        if eater and eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = math.min(val, 1)
            end
        end
        return val
    end

    local _oldGetHealth = self.GetHealth
    function self:GetHealth(eater)
        local val = _oldGetHealth(self, eater)
        if eater and eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = math.min(val, 1)
            end
        end
        return val
    end

    local _oldGetSanity = self.GetSanity
    function self:GetSanity(eater)
        local val = _oldGetSanity(self, eater)
        if eater and eater:HasTag(EMOTION_TAGS.gluttony) then
            if self.foodtype and self.foodtype ~= FOODTYPE.GENERIC then
                local state = GetPlayerState(eater)
                val = val * (2 ^ state.gluttony_stack)
            else
                val = -1
            end
        end
        return val
    end
end)