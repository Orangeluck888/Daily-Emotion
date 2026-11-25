name = "每日增益 (Daily Buff)"
description = "每天开始时从三个随机增益中选择一个。可配置是否叠加之前的所有属性，默认关闭。\nAt the start of each day, choose one of three random buffs. Configurable whether to stack all previous buffs, off by default."
author = "橙小幸, salt510"
version = "1.2"
forumthread = ""
api_version = 10
dst_compatible = true
client_only_mod = false
all_clients_require_mod = true
server_only_mod = false
server_filter_tags = { "橙小幸", "salt510" }

configuration_options = {
    {
        name = "language",
        label = "语言 / Language",
        hover = "选择模组显示的语言。\nChoose the language for the mod display.",
        options = {
            { description = "中文", data = "zh" },
            { description = "English", data = "en" },
        },
        default = "zh",
    },
    {
        name = "stack_buffs",
        label = "叠加之前所有属性 / Stack Previous Buffs",
        hover = "开启后，每天选择的增益会永久叠加；关闭则每天开始时清除之前所有增益。默认关闭。\nWhen on, each day's chosen buff stacks permanently. When off, all previous buffs are cleared at the start of each day. Off by default.",
        options = {
            { description = "关闭 / Off", data = false },
            { description = "开启 / On", data = true },
        },
        default = false,
    },
}