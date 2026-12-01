--!strict
-- Les menus ouverts par le joueur : boutique du marchand, machines, arbres, animaux,
-- socles des reliques, renaissance et boutique Robux. Ils affichent les prix et les chances ;
-- le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local Economy = require(Shared.Game.Economy)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local StorePrices = require(script.Parent.Parent.StorePrices)
local Window = require(script.Parent.Window)
local AnimalPage = require(script.Parent.Pages.AnimalPage)
local GuestPage = require(script.Parent.Pages.GuestPage)
local MachinePage = require(script.Parent.Pages.MachinePage)
local PedestalPage = require(script.Parent.Pages.PedestalPage)
local PlanetShopPage = require(script.Parent.Pages.PlanetShopPage)
local AltarPage = require(script.Parent.Pages.AltarPage)
local ShopPage = require(script.Parent.Pages.ShopPage)
local SkillPage = require(script.Parent.Pages.SkillPage)
local StorePage = require(script.Parent.Pages.StorePage)
local TreePage = require(script.Parent.Pages.TreePage)

export type Actions = {
	placeMachine: (id: number) -> (),
	plantSeed: (seed: string) -> (),
	plantTree: (id: number, kind: string) -> (),
	removeTrees: () -> (),
}

export type Panels = {
	openShop: (self: Panels) -> (),
	openPlanetShop: (self: Panels) -> (),
	openAltar: (self: Panels) -> (),
	-- La confirmation du rebirth (retour à la planète 1).
	openRebirthRun: (self: Panels) -> (),
	openMachines: (self: Panels) -> (),
	openTrees: (self: Panels) -> (),
	openAnimals: (self: Panels) -> (),
	openSkills: (self: Panels) -> (),
	openGuests: (self: Panels) -> (),
	openRebirth: (self: Panels) -> (),
	-- Planète (ou niveau de Nexus) terminée : le dire, et proposer de décoller.
	openPlanetDone: (self: Panels) -> (),
	openStore: (self: Panels, tab: string?) -> (),
	-- Une structure d'œufs ou de graines : achat d'une rareté choisie (joueurs concernés).
	openStand: (self: Panels, kind: string) -> (),
	-- Toutes les chances d'un œuf ou d'une graine, avant l'achat.
	openOdds: (self: Panels, odds: ShopPage.Odds) -> (),
	openPedestal: (self: Panels, planet: number) -> (),
	refresh: (self: Panels) -> (),
	close: (self: Panels) -> (),
	current: (self: Panels) -> string?,
}

local Panels = {}

function Panels.new(actions: Actions): Panels
	local opened: string? = nil
	local shopTab = "machines"
	local odds: ShopPage.Odds? = nil
	local oddsOnly = false -- chances ouvertes depuis une structure : « Retour » ferme
	local branch = "harvest"
	local pedestal = 1 -- planète du socle ouvert
	local storeTab = "passes"
	local window: Window.Window
	local show: (top: boolean?) -> ()

	local function close()
		opened = nil
		odds = nil
		window:hide()
	end

	window = Window.new(close, function(tab)
		if opened == "skills" then
			branch = tab
		elseif opened == "store" then
			storeTab = tab
		else
			shopTab = tab
		end
		show(true)
	end)

	-- Ferme le menu avant de lancer une action qui se fait sur la planète.
	local function closing<T...>(run: (T...) -> ()): (T...) -> ()
		return function(...: T...)
			close()
			run(...)
		end
	end

	local treeActions: TreePage.Actions = {
		plantSeed = closing(actions.plantSeed),
		plantTree = closing(actions.plantTree),
		removeTrees = closing(actions.removeTrees),
	}
	local placeMachine = closing(actions.placeMachine)

	function show(top: boolean?)
		local page: Window.Page
		if opened == "shop" then
			local detail = odds
			if detail then
				page = ShopPage.odds(detail, function()
					if oddsOnly then
						close()
						return
					end
					odds = nil
					show(true)
				end)
			else
				page = ShopPage.page(shopTab, function(wanted)
					odds = wanted
					show(true)
				end)
			end
		elseif opened == "planetShop" then
			page = PlanetShopPage.page()
		elseif opened == "altar" then
			page = AltarPage.page()
		elseif opened == "machines" then
			page = MachinePage.page(placeMachine)
		elseif opened == "trees" then
			page = TreePage.page(treeActions)
		elseif opened == "animals" then
			page = AnimalPage.page()
		elseif opened == "skills" then
			page = SkillPage.page(branch)
		elseif opened == "guests" then
			page = GuestPage.page()
		elseif opened == "pedestal" then
			page = PedestalPage.page(pedestal, close)
		elseif opened == "store" then
			page = StorePage.page(storeTab)
		else
			return
		end
		window:show(page, top)
	end

	local function open(name: string)
		opened = name
		odds = nil
		oddsOnly = false
		show(true)
	end

	return {
		openShop = function(_)
			shopTab = "machines"
			open("shop")
		end,
		openStand = function(_, kind: string)
			shopTab = if kind == "egg" then "eggs" else "seeds"
			open("shop")
		end,
		openOdds = function(_, wanted: ShopPage.Odds)
			open("shop")
			odds = wanted
			oddsOnly = true
			show(true)
		end,
		openAltar = function(_)
			open("altar")
		end,
		openRebirthRun = function(_)
			local level = PlanetCatalog.coreLevel(ClientState.data.planet) or 1
			opened = "rebirthRun"
			window:confirm(
				Locale.text("reborn.title"),
				Locale.text("reborn.body", {
					n = level - 1,
					bonus = math.floor(RebirthConfig.SpeedBonus * 100 + 0.5),
				}),
				Locale.text("button.rebornConfirm"),
				Locale.text("button.later"),
				function()
					ClientState.send("rebirthRun")
				end
			)
		end,
		openPlanetShop = function(_)
			open("planetShop")
		end,
		openMachines = function(_)
			open("machines")
		end,
		openTrees = function(_)
			open("trees")
		end,
		openAnimals = function(_)
			open("animals")
		end,
		openSkills = function(_)
			open("skills")
		end,
		openGuests = function(_)
			open("guests")
		end,
		openStore = function(_, tab: string?)
			storeTab = tab or storeTab
			open("store")
			StorePrices.fetch(function()
				show(false)
			end)
		end,
		openPedestal = function(_, planet: number)
			pedestal = planet
			open("pedestal")
		end,
		openPlanetDone = function(self)
			local core = PlanetCatalog.coreLevel(ClientState.data.planet) ~= nil
			local button = Locale.text(if core then "button.coreLevel" else "button.rebirth")
			opened = "planetDone"
			window:confirm(
				Locale.text(if core then "done.coreTitle" else "done.title"),
				Locale.text("done.body", { button = button }),
				button,
				Locale.text("button.later"),
				function()
					-- Après la fermeture de cette fenêtre : la confirmation habituelle du décollage.
					task.defer(function()
						self:openRebirth()
					end)
				end
			)
		end,
		openRebirth = function(_)
			local next = ClientState.data.planet + 1
			local level = PlanetCatalog.coreLevel(ClientState.data.planet)
			opened = "rebirth"
			window:confirm(
				Locale.text(if level then "core.title" else "rebirth.title"),
				if level
					then Locale.text("core.body", {
						level = level + 1,
						n = Locale.number(Economy.shardsFor(level)),
					})
					else Locale.text("rebirth.body", { planet = Locale.planetName(next) }),
				Locale.text("button.confirm"),
				Locale.text("button.later"),
				function()
					ClientState.send("rebirth")
				end
			)
		end,
		refresh = function(_)
			show(false)
		end,
		close = function(_)
			close()
		end,
		current = function(_)
			return opened
		end,
	}
end

return Panels
