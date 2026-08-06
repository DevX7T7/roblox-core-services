local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PlayerDataService = {}

local DATA_STORE_NAME = "PlayerData_v1.0"
local MAX_RETRIES = 3
local RETRY_DELAY = 2

type PlayerData = {
	Money: number,
	PurchasedSlots: number,
	PlacedGenerators: {{[string]: any}},
	LastSeen: number,
}

local DEFAULT_DATA: PlayerData = {
	Money = 0,
	PurchasedSlots = 1,
	PlacedGenerators = {},
	LastSeen = 0,
}

local dataStore = DataStoreService:GetDataStore(DATA_STORE_NAME)
local sessions: {[Player]: PlayerData} = {}
local loadingPlayers: {[Player]: boolean} = {}
local savingPlayers: {[Player]: boolean} = {}

local snapshotProvider: ((player: Player, data: PlayerData) -> ())? = nil

local function deepCopy<T>(original: T): T
	if type(original) ~= "table" then
		return original
	end
	local copy = {}
	for key, value in pairs(original :: any) do
		copy[deepCopy(key)] = deepCopy(value)
	end
	return copy :: any
end

local function reconcileData(target: {[string]: any}, template: {[string]: any})
	for key, value in pairs(template) do
		if target[key] == nil then
			target[key] = deepCopy(value)
		elseif type(target[key]) == "table" and type(value) == "table" then
			reconcileData(target[key], value)
		end
	end
end

function PlayerDataService.SetSnapshotProvider(provider: (player: Player, data: PlayerData) -> ())
	snapshotProvider = provider
end

function PlayerDataService.IsLoaded(player: Player): boolean
	return sessions[player] ~= nil
end

function PlayerDataService.IsLoading(player: Player): boolean
	return loadingPlayers[player] == true
end

function PlayerDataService.LoadPlayer(player: Player): (PlayerData?, string?)
	if sessions[player] then
		return sessions[player], nil
	end

	if loadingPlayers[player] then
		return nil, "AlreadyLoading"
	end

	loadingPlayers[player] = true
	local key = "Player_" .. player.UserId
	local loadedData: PlayerData? = nil
	local success = false
	local err: any = nil

	for attempt = 1, MAX_RETRIES do
		success, err = pcall(function()
			loadedData = dataStore:GetAsync(key)
		end)

		if success then
			break
		end
		task.wait(RETRY_DELAY * attempt)
	end

	loadingPlayers[player] = nil

	if not success then
		return nil, tostring(err)
	end

	local data = loadedData or deepCopy(DEFAULT_DATA)
	reconcileData(data :: any, DEFAULT_DATA :: any)

	sessions[player] = data
	return data, nil
end

function PlayerDataService.SavePlayer(player: Player): boolean
	local data = sessions[player]
	if not data or savingPlayers[player] then
		return false
	end

	savingPlayers[player] = true

	if snapshotProvider then
		pcall(snapshotProvider, player, data)
	end

	data.LastSeen = os.time()
	local key = "Player_" .. player.UserId
	local success = false

	for attempt = 1, MAX_RETRIES do
		success = pcall(function()
			dataStore:UpdateAsync(key, function(oldData)
				return data
			end)
		end)

		if success then
			break
		end
		task.wait(RETRY_DELAY * attempt)
	end

	savingPlayers[player] = nil
	return success
end

function PlayerDataService.GetMoney(player: Player): number
	local data = sessions[player]
	return data and data.Money or 0
end

function PlayerDataService.AddMoney(player: Player, amount: number)
	local data = sessions[player]
	if data and amount > 0 then
		data.Money += math.floor(amount)
	end
end

function PlayerDataService.SetMoney(player: Player, amount: number)
	local data = sessions[player]
	if data then
		data.Money = math.max(0, math.floor(amount))
	end
end

function PlayerDataService.WaitForStoreIdle(player: Player, timeout: number)
	local deadline = os.clock() + timeout
	while (savingPlayers[player] or loadingPlayers[player]) and os.clock() < deadline do
		task.wait(0.1)
	end
end

function PlayerDataService.RemovePlayer(player: Player)
	sessions[player] = nil
	loadingPlayers[player] = nil
	savingPlayers[player] = nil
end

return PlayerDataService
