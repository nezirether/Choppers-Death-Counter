local _, CDC = ...

-- Sounds already inside the game client, played by sound kit id. No audio is copied
-- or redistributed. An entry is registered only when the client names that kit in
-- SOUNDKIT, or when a fallback id is listed. Not yet verified in WoW: Forever.
local native = {
    { "wow_raid_warning", "Raid Warning", "RAID_WARNING", 8959 },
    { "wow_ready_check", "Ready Check", "READY_CHECK", 8960 },
    { "wow_alarm_clock", "Alarm Clock", "ALARM_CLOCK_WARNING_3", 12889 },
    { "wow_pvp_queue", "Battle Is Ready", "PVP_THROUGH_QUEUE", 8459 },
    { "wow_map_ping", "Map Ping", "MAP_PING", 3175 },
    { "wow_level_up", "Level Up", "LEVELUP", 888 },
    { "wow_murloc", "Murloc Aggro", "MURLOC_AGGRO", 416 },
    { "wow_quest_complete", "Quest Complete", "IG_QUEST_LIST_COMPLETE", 878 },
    { "wow_epic_loot", "Epic Loot", "UI_EPICLOOT_TOAST" },
}

for _, row in ipairs(native) do
    local kit = (type(SOUNDKIT) == "table" and SOUNDKIT[row[3]]) or row[4]
    if kit then
        CDC.Sounds:Register({ id = row[1], name = row[2], kit = kit, category = "warcraft" })
    end
end
