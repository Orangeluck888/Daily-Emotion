local function GetLanguage()
    return locale ~= nil and locale or "zh"
end

local is_chinese = GetLanguage():find("zh") ~= nil

local MOD_VERSION = "2027.0.0.1"

name = is_chinese and "每日情绪 2027" or "Daily Emotion 2027"
description = is_chinese and [[
情绪探究组发现永恒领域被情绪笼罩，你，世界的探索者，能解开情绪笼罩的原因吗？
每天都会刷新一种情绪力量给所有玩家。
版本: ]]..MOD_VERSION..[[]] or [[
The Emotion Research Group discovered that the Constant is shrouded in emotions.
You, the explorer of the world, can you unravel the mystery of the emotional shroud?
Every day, a new emotional power will be refreshed for all players.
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
    Title("info", labels.section_info),
    Title("info_version", labels.version_info),
    Title("info_author", labels.author_info),
    Title("info_contact", labels.contact),
    Title("info_thanks", labels.thanks),
}