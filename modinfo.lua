local function GetLanguage()
    return locale ~= nil and locale or "zh"
end

local is_chinese = GetLanguage():find("zh") ~= nil

local MOD_VERSION = "2027.0.0.1"

name = is_chinese and "每日情绪 2027" or "Daily Emotion 2027"
description = is_chinese and [[
情绪探究组发现永恒领域被情绪笼罩，你，世界的探索者，能解开情绪笼罩的原因吗？
每天都会刷新一种情绪力量给所有玩家，共20种情绪。
击败强力Boss后，未来一段时间内不会刷新情绪力量。
版本: ]]..MOD_VERSION..[[]] or [[
The Emotion Research Group discovered that the Constant is shrouded in emotions.
You, the explorer of the world, can you unravel the mystery of the emotional shroud?
Every day, a new emotional power will be refreshed for all players. 20 emotions in total.
Defeating powerful bosses prevents emotions from refreshing for a period of time.
Version: ]]..MOD_VERSION..[[]]

author = "橙子（Orange）"
version = MOD_VERSION

dst_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false
shipwrecked_compatible = false
hamlet_compatible = true

client_only_mod = false
all_clients_require_mod = true

api_version = 10

icon_atlas = "preview.xml"
icon = "preview.tex"

server_filter_tags = {
    "每日情绪",
    "Daily Emotion",
    "橙",
    "Orange",
}

local function Title(key, title)
    return {
        name = "SECTION_" .. key,
        label = title,
        hover = "",
        options = {{description = "", data = 0}},
        default = 0,
    }
end

local labels = {
    section_basic = is_chinese and "========== 基础设置 ==========" or "========== Basic Settings ==========",
    section_boss = is_chinese and "========== Boss压制设置 ==========" or "========== Boss Suppress Settings ==========",
    section_custom = is_chinese and "========== 自定义设置 ==========" or "========== Custom Settings ==========",
    section_info = is_chinese and "========== 模组信息 ==========" or "========== Mod Info ==========",

    enable_emotion = is_chinese and "启用每日情绪系统" or "Enable Daily Emotion System",
    enable_emotion_hover = is_chinese and "关闭后每日情绪系统完全停止，所有情绪效果不生效。" or "When off, the daily emotion system is completely disabled.",
    on = is_chinese and "开启" or "Enable",
    off = is_chinese and "关闭" or "Disable",

    emotion_cycle_days = is_chinese and "情绪刷新周期" or "Emotion Refresh Cycle",
    emotion_cycle_days_hover = is_chinese and "每隔多少天刷新一次情绪。1 = 每天刷新。" or "How many days between emotion refreshes. 1 = every day.",

    announce_emotion = is_chinese and "公告今日情绪" or "Announce Today's Emotion",
    announce_emotion_hover = is_chinese and "每天刷新情绪时是否在屏幕上公告。" or "Whether to announce the emotion on screen when refreshed.",
    announce_on = is_chinese and "公告" or "Announce",
    announce_off = is_chinese and "不公告" or "Don't Announce",

    boss_suppress_enable = is_chinese and "击败Boss压制情绪" or "Boss Suppress Emotion",
    boss_suppress_enable_hover = is_chinese and "击败强力Boss后，未来一段时间内不刷新每日情绪。" or "After defeating a powerful boss, daily emotions will not refresh for a period of time.",
    boss_suppress_on = is_chinese and "开启" or "Enable",
    boss_suppress_off = is_chinese and "关闭" or "Disable",

    suppress_days = is_chinese and "默认压制天数" or "Default Suppress Days",
    suppress_days_hover = is_chinese and "击败Boss后压制多少天不刷新情绪。0 = 不压制。单个Boss可在 modmain 顶部覆盖。" or "How many days emotions are suppressed after defeating a boss. 0 = no suppression. Override per boss in modmain.",

    custom_boss_enable = is_chinese and "启用自定义Boss名单" or "Enable Custom Boss List",
    custom_boss_enable_hover = is_chinese and "开启后，modmain 顶部 CUSTOM_BOSS_LIST 中的Boss也会触发压制。" or "When enabled, bosses in CUSTOM_BOSS_LIST in modmain also trigger suppression.",
    custom_boss_on = is_chinese and "开启" or "Enable",
    custom_boss_off = is_chinese and "关闭" or "Disable",

    force_emotion = is_chinese and "固定情绪选择" or "Force Emotion",
    force_emotion_hover = is_chinese and "默认随机。选择固定情绪后每天都会刷新为指定情绪，适合测试或自定义玩法。" or "Default random. If set, every day refreshes to the chosen emotion, good for testing or custom gameplay.",
    random = is_chinese and "随机" or "Random",

    version_info = is_chinese and ("版本: "..MOD_VERSION) or ("Version: "..MOD_VERSION),
    author_info = is_chinese and "作者：橙子（Orange）" or "Author: Orange",
    contact = is_chinese and "Q群: 1042944194 欢迎交流。" or "QQ Group: 1042944194 Welcome!",
    thanks = is_chinese and "感谢您的大力支持！" or "Thank you for your support!",
}

configuration_options = {
    Title("basic", labels.section_basic),
    {
        name = "ENABLE_EMOTION",
        label = labels.enable_emotion,
        hover = labels.enable_emotion_hover,
        options = {
            {description = labels.on, data = true},
            {description = labels.off, data = false},
        },
        default = true,
    },
    {
        name = "EMOTION_CYCLE_DAYS",
        label = labels.emotion_cycle_days,
        hover = labels.emotion_cycle_days_hover,
        options = {
            {description = "1", data = 1},
            {description = "2", data = 2},
            {description = "3", data = 3},
        },
        default = 1,
    },
    {
        name = "ANNOUNCE_EMOTION",
        label = labels.announce_emotion,
        hover = labels.announce_emotion_hover,
        options = {
            {description = labels.announce_on, data = true},
            {description = labels.announce_off, data = false},
        },
        default = true,
    },

    Title("boss", labels.section_boss),
    {
        name = "BOSS_SUPPRESS_ENABLE",
        label = labels.boss_suppress_enable,
        hover = labels.boss_suppress_enable_hover,
        options = {
            {description = labels.boss_suppress_on, data = true},
            {description = labels.boss_suppress_off, data = false},
        },
        default = true,
    },
    {
        name = "SUPPRESS_DAYS",
        label = labels.suppress_days,
        hover = labels.suppress_days_hover,
        options = {
            {description = "0", data = 0},
            {description = "15", data = 15},
            {description = "30", data = 30},
            {description = "60", data = 60},
        },
        default = 30,
    },
    {
        name = "CUSTOM_BOSS_ENABLE",
        label = labels.custom_boss_enable,
        hover = labels.custom_boss_enable_hover,
        options = {
            {description = labels.custom_boss_on, data = true},
            {description = labels.custom_boss_off, data = false},
        },
        default = false,
    },

    Title("custom", labels.section_custom),
    {
        name = "FORCE_EMOTION",
        label = labels.force_emotion,
        hover = labels.force_emotion_hover,
        options = {
            {description = labels.random, data = "random"},
            {description = is_chinese and "愤怒" or "Angry", data = "angry"},
            {description = is_chinese and "悲伤" or "Sad", data = "sad"},
            {description = is_chinese and "无聊" or "Bored", data = "bored"},
            {description = is_chinese and "痛苦" or "Pain", data = "pain"},
            {description = is_chinese and "暴食" or "Gluttony", data = "gluttony"},
            {description = is_chinese and "迅捷" or "Haste", data = "haste"},
            {description = is_chinese and "玻璃大炮" or "Glass Cannon", data = "fragile"},
            {description = is_chinese and "幸运" or "Lucky", data = "lucky"},
            {description = is_chinese and "疲惫" or "Weary", data = "weary"},
            {description = is_chinese and "狂热" or "Frenzy", data = "frenzy"},
            {description = is_chinese and "冰心" or "Chill", data = "chill"},
            {description = is_chinese and "静电" or "Spark", data = "spark"},
            {description = is_chinese and "暗影" or "Shadow", data = "shadow"},
            {description = is_chinese and "月华" or "Lunar", data = "lunar"},
            {description = is_chinese and "嗜血" or "Vampire", data = "vampire"},
            {description = is_chinese and "贪婪" or "Greedy", data = "greedy"},
            {description = is_chinese and "坚毅" or "Stoic", data = "stoic"},
            {description = is_chinese and "狂战" or "Berserk", data = "berserk"},
            {description = is_chinese and "炼金" or "Alchemist", data = "alchemist"},
            {description = is_chinese and "回响" or "Echo", data = "echo"},
        },
        default = "random",
    },

    Title("info", labels.section_info),
    Title("info_version", labels.version_info),
    Title("info_author", labels.author_info),
    Title("info_contact", labels.contact),
    Title("info_thanks", labels.thanks),
}