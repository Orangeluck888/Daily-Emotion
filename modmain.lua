GLOBAL.setmetatable(env, { __index = function(t, k) return GLOBAL.rawget(GLOBAL, k) end })

local LANG = GetModConfigData("language") or "zh"

local STRINGS = {
    zh = {
        panel_title = "每日增益三选一",
        buffs = {
            speed = { name = "轻盈步伐", desc = "移动速度 +10%" },
            damage_reduction = { name = "坚韧体魄", desc = "受到伤害 -5%" },
            damage_boost = { name = "锐利武器", desc = "攻击伤害 +10%" },
            max_health = { name = "生命强化", desc = "最大生命 +10" },
            night_vision = { name = "夜视", desc = "获得夜视能力" },
        },
    },
    en = {
        panel_title = "Daily Buff: Choose One of Three",
        buffs = {
            speed = { name = "Light Steps", desc = "Movement speed +10%" },
            damage_reduction = { name = "Tough Body", desc = "Damage taken -5%" },
            damage_boost = { name = "Sharp Weapon", desc = "Attack damage +10%" },
            max_health = { name = "Health Boost", desc = "Max health +10" },
            night_vision = { name = "Night Vision", desc = "Gain night vision" },
        },
    },
}

local T = STRINGS[LANG] or STRINGS.zh

local BUFFS = {
    {
        id = "speed",
        apply = function(player, key)
            if player.components.locomotor then
                player.components.locomotor:SetExternalSpeedMultiplier(player, key, 1.1)
                return function()
                    player.components.locomotor:RemoveExternalSpeedMultiplier(player, key)
                end
            end
        end,
    },
    {
        id = "damage_reduction",
        apply = function(player, key)
            if player.components.health then
                player.components.health.externaldamagemultipliers:SetModifier(player, 0.95, key)
                return function()
                    player.components.health.externaldamagemultipliers:RemoveModifier(player, key)
                end
            end
        end,
    },
    {
        id = "damage_boost",
        apply = function(player, key)
            if player.components.combat then
                player.components.combat.externaldamagemultipliers:SetModifier(player, 1.1, key)
                return function()
                    player.components.combat.externaldamagemultipliers:RemoveModifier(player, key)
                end
            end
        end,
    },
    {
        id = "max_health",
        apply = function(player, key)
            if player.components.health then
                local health = player.components.health
                local oldmax = health.maxhealth
                health:SetMaxHealth(oldmax + 10)
                health:SetVal(health.currenthealth + 10)
                return function()
                    health:SetMaxHealth(oldmax)
                    if health.currenthealth > oldmax then
                        health:SetVal(oldmax)
                    end
                end
            end
        end,
    },
    {
        id = "night_vision",
        apply = function(player, key)
            if player.components.playervision then
                player.components.playervision:ForceNightVision(true)
                return function()
                    player.components.playervision:ForceNightVision(false)
                end
            end
        end,
    },
}

local function ApplyBuff(player, buff_id)
    for _, b in ipairs(BUFFS) do
        if b.id == buff_id then
            local key = "daily_buff_" .. buff_id .. "_" .. tostring(os.time()) .. "_" .. tostring(math.random(100000))
            local remove_func = b.apply(player, key)
            if remove_func then
                player._daily_buff_records[key] = remove_func
            end
            return
        end
    end
end

local function OnDayStarted(inst)
    if not inst._daily_buff_records then
        inst._daily_buff_records = {}
    end
    local stack = GetModConfigData("stack_buffs")
    if not stack then
        for key, remove_func in pairs(inst._daily_buff_records) do
            remove_func()
        end
        inst._daily_buff_records = {}
    end
    if inst.components.health and not inst.components.health:IsDead() then
        local pool = {}
        for _, b in ipairs(BUFFS) do
            table.insert(pool, b.id)
        end
        for i = #pool, 2, -1 do
            local j = math.random(i)
            pool[i], pool[j] = pool[j], pool[i]
        end
        local ids = { pool[1], pool[2], pool[3] }
        SendModRPCToClient(GetClientRPCId("DailyBuff", "ShowChoice"), inst, ids)
    end
end

AddPlayerPostInit(function(inst)
    if not GLOBAL.TheWorld.ismastersim then return end
    inst._daily_buff_records = {}
    inst:ListenForEvent("daystarted", OnDayStarted)
end)

AddModRPCHandler("DailyBuff", "SelectBuff", function(player, buff_id)
    if player and player._daily_buff_records then
        ApplyBuff(player, buff_id)
    end
end)

local daily_buff_panel = nil

AddModRPCHandler("DailyBuff", "ShowChoice", function(ids)
    local player = ThePlayer
    if not player then return end
    if daily_buff_panel then
        daily_buff_panel:Kill()
        daily_buff_panel = nil
    end
    local screen = TheFrontEnd:GetScreen("HUD")
    if not screen then return end

    local panel = Widget("images/global.xml", "panel_square")
    panel:SetSize(360, 300)
    panel:SetPosition(0, 100)
    panel:SetScale(1.1, 1.1)
    screen:AddChild(panel)
    daily_buff_panel = panel

    local title = Text(T.panel_title, "fonts/Chinese_Font", 30)
    title:SetPosition(0, 120)
    panel:AddChild(title)

    for i, buff_id in ipairs(ids) do
        local buff_str = T.buffs[buff_id]
        if buff_str then
            local btn = ImageButton("images/global.xml", "button_long.tex")
            btn:SetSize(280, 60)
            btn:SetPosition(0, 50 - (i - 1) * 80)

            local btn_text = Text(buff_str.name .. "\n" .. buff_str.desc, "fonts/Chinese_Font", 20)
            btn_text:SetPosition(0, 0)
            btn:AddChild(btn_text)

            btn:SetOnClick(function()
                SendModRPCToServer(GetServerRPCId("DailyBuff", "SelectBuff"), buff_id)
                panel:Kill()
                daily_buff_panel = nil
            end)
            panel:AddChild(btn)
        end
    end
end)