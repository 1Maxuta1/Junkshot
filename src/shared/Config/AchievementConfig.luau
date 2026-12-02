--!strict
--[[
	AchievementConfig: every achievement (server: AchievementService, client: the ACHIEVEMENTS tab
	of the QUESTS window and the reveal when one is earned).

	  Event   what is counted: Collect (items picked up), Throw, Recycle, Craft, Wish (Wish Furnace
	          results), Sell (Klunks earned at the dealer), Race (races finished), Win (races won),
	          Level (the player level reached), Legendary / Mythic (such an item reached the hands)
	  Goal    how much of it
	  BadgeId the Roblox badge awarded with it (0 = none yet). Badges are created in Creator Hub;
	          the id is pasted here.
	Achievements give no Klunks: they are for pride and badges.
]]

export type Achievement = {
	Id: string,
	Name: string,
	Description: string,
	Event: string,
	Goal: number,
	Tier: number, -- 1 bronze, 2 silver, 3 gold, 4 diamond (the medal in the reveal)
	BadgeId: number,
}

local list: { Achievement } = {
	{ Id = "first_find", Name = "First Find", Description = "Pick up your first piece of junk.", Event = "Collect", Goal = 1, Tier = 1, BadgeId = 3005030039516748 },
	{ Id = "scrapper", Name = "Scrapper", Description = "Pick up 100 items.", Event = "Collect", Goal = 100, Tier = 2, BadgeId = 0 },
	{ Id = "junk_king", Name = "Junk King", Description = "Pick up 1000 items.", Event = "Collect", Goal = 1000, Tier = 3, BadgeId = 0 },
	{ Id = "pitcher", Name = "Pitcher", Description = "Throw 100 items.", Event = "Throw", Goal = 100, Tier = 2, BadgeId = 0 },
	{ Id = "recycler", Name = "Recycler", Description = "Finish 10 recycling jobs.", Event = "Recycle", Goal = 10, Tier = 1, BadgeId = 0 },
	{ Id = "master_recycler", Name = "Master Recycler", Description = "Finish 100 recycling jobs.", Event = "Recycle", Goal = 100, Tier = 3, BadgeId = 0 },
	{ Id = "first_craft", Name = "Inventor", Description = "Craft your first creation.", Event = "Craft", Goal = 1, Tier = 1, BadgeId = 2431363978047093 },
	{ Id = "engineer", Name = "Engineer", Description = "Craft 25 creations.", Event = "Craft", Goal = 25, Tier = 3, BadgeId = 0 },
	{ Id = "wish_maker", Name = "Wish Maker", Description = "Get a result from the Wish Furnace.", Event = "Wish", Goal = 1, Tier = 2, BadgeId = 0 },
	{ Id = "legend_finder", Name = "Legend Finder", Description = "Get a Legendary item.", Event = "Legendary", Goal = 1, Tier = 3, BadgeId = 0 },
	{ Id = "mythic_hunter", Name = "Mythic Hunter", Description = "Get a Mythic item.", Event = "Mythic", Goal = 1, Tier = 4, BadgeId = 2710087412914624 },
	{ Id = "trader", Name = "Trader", Description = "Earn 1000 Klunks at the Scrap Dealer.", Event = "Sell", Goal = 1000, Tier = 1, BadgeId = 0 },
	{ Id = "tycoon", Name = "Tycoon", Description = "Earn 100000 Klunks at the Scrap Dealer.", Event = "Sell", Goal = 100000, Tier = 4, BadgeId = 0 },
	{ Id = "racer", Name = "Racer", Description = "Finish a race.", Event = "Race", Goal = 1, Tier = 1, BadgeId = 0 },
	{ Id = "champion", Name = "Champion", Description = "Win a race.", Event = "Win", Goal = 1, Tier = 3, BadgeId = 2724090374961075 },
	{ Id = "racing_legend", Name = "Racing Legend", Description = "Win 10 races.", Event = "Win", Goal = 10, Tier = 4, BadgeId = 0 },
	{ Id = "level_10", Name = "Rising Star", Description = "Reach level 10.", Event = "Level", Goal = 10, Tier = 2, BadgeId = 3739683253129856 },
	{ Id = "level_25", Name = "Veteran", Description = "Reach level 25.", Event = "Level", Goal = 25, Tier = 3, BadgeId = 0 },
}

local byId: { [string]: Achievement } = {}
for _, achievement in list do
	assert(byId[achievement.Id] == nil, `[AchievementConfig] duplicate "{achievement.Id}"`)
	byId[achievement.Id] = table.freeze(achievement)
end

local AchievementConfig = {}
AchievementConfig.List = table.freeze(list)

function AchievementConfig.Get(id: string): Achievement?
	return byId[id]
end

return table.freeze(AchievementConfig)
