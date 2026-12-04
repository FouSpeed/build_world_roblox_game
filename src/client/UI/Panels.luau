--!strict
-- Les menus ouverts par le joueur : boutique du marchand, machines, arbres, animaux,
-- socles des reliques, renaissance et boutique Robux. Ils affichent les prix et les chances ;
-- le serveur vérifie et décide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local PlanetCatalog = require(Shared.Config.PlanetCatalog)
local RebirthConfig = require(Shared.Config.RebirthConfig)
local Economy = require(Shared.Game.Economy)
local TreeRules = require(Shared.Game.TreeRules)
local Locale = require(Shared.Locale)

local ClientState = require(script.Parent.Parent.ClientState)
local StorePrices = require(script.Parent.Parent.StorePrices)
local Window = require(script.Parent.Window)
local AnimalPage = require(script.Parent.Pages.AnimalPage)
local BookPage = require(script.Parent.Pages.BookPage)
local DailyPage = require(script.Parent.Pages.DailyPage)
local GuidePage = require(script.Parent.Pages.GuidePage)
local SettingsPage = require(script.Parent.Pages.SettingsPage)
local StatsPage = require(script.Parent.Pages.StatsPage)
local MachinePage = require(script.Parent.Pages.MachinePage)
local PedestalPage = require(script.Parent.Pages.PedestalPage)
local PlanetShopPage = require(script.Parent.Pages.PlanetShopPage)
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
	-- La confirmation du rebirth (retour à la planète 1).
	openRebirthRun: (self: Panels) -> (),
	openMachines: (self: Panels) -> (),
	openTrees: (self: Panels) -> (),
	openAnimals: (self: Panels) -> (),
	openSkills: (self: Panels) -> (),
	openSettings: (self: Panels) -> (),
	openStats: (self: Panels) -> (),
	-- La réponse du serveur aux statistiques demandées : la fenêtre se met à jour.
	statsArrived: (self: Panels, stats: any) -> (),
	-- Le cadeau du jour (bouton 🎁).
	openDaily: (self: Panels) -> (),
	-- Le carnet de collection (bouton 📖), sur la page voulue (la dernière ouverte sinon).
	openBook: (self: Panels, page: string?) -> (),
	-- Le Sommaire (pastille en bas à droite), sur sa liste.
	openGuide: (self: Panels) -> (),
	-- Plus de place pour les arbres : planter quand même cette graine ?
	openPlantExtra: (self: Panels, seed: string) -> (),
	-- L'arbre tiré est plus rare que le plus faible : les échanger ?
	openExtraAll: (self: Panels) -> (),
	openSwap: (self: Panels, offer: { kind: string, old: string, level: number }) -> (),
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
	local skill = "greenHands" -- la compétence dont la fiche est montrée
	local pedestal = 1 -- planète du socle ouvert
	local storeTab = "passes"
	local bookTab = "animals"
	local guideEntry: string? = nil -- point du Sommaire ouvert (nil : la liste)
	local window: Window.Window
	local show: (top: boolean?) -> ()

	local function close()
		if opened == "swap" then
			-- Refusé (ou fermé) : le nouvel arbre est perdu. Après « Remplacer », le serveur n'a
			-- déjà plus d'échange en attente et ne fait rien.
			ClientState.send("answerSwap", false)
		end
		opened = nil
		odds = nil
		window:hide()
	end

	window = Window.new(close, function(tab)
		if opened == "store" then
			storeTab = tab
		elseif opened == "book" then
			bookTab = tab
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
		elseif opened == "machines" then
			page = MachinePage.page(placeMachine)
		elseif opened == "trees" then
			page = TreePage.page(treeActions)
		elseif opened == "animals" then
			page = AnimalPage.page()
		elseif opened == "skills" then
			page = SkillPage.page(skill, function(key: string)
				skill = key
				show()
			end)
		elseif opened == "settings" then
			page = SettingsPage.page()
		elseif opened == "stats" then
			page = StatsPage.page()
		elseif opened == "book" then
			page = BookPage.page(bookTab, function(key: string)
				ClientState.send("claimPage", key)
			end)
		elseif opened == "guide" then
			page = GuidePage.page(guideEntry, function(key: string)
				guideEntry = key
				show(true)
			end, function()
				guideEntry = nil
				show(true)
			end)
		elseif opened == "daily" then
			page = DailyPage.page(function()
				ClientState.send("claimDaily")
			end)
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
		openRebirthRun = function(_)
			opened = "rebirthRun"
			window:confirm(
				Locale.text("reborn.title"),
				Locale.text("reborn.body", {
					n = RebirthConfig.PointsPerRebirth,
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
		openPlantExtra = function(_, seed: string)
			local _, trees = ClientState.plot()
			local weakest = TreeRules.weakestOf(trees)
			opened = "plantExtra"
			window:confirm(
				Locale.text("extra.title"),
				Locale.text("extra.body", {
					max = Economy.treeLimit(ClientState.data),
					weakest = if weakest then Locale.text(`tree.{weakest.kind}`) else "",
				}),
				Locale.text("extra.yes"),
				Locale.text("button.later"),
				function()
					ClientState.send("plantExtra", seed)
				end
			)
		end,
		-- Planète pleine après « Planter tout » : tirer les graines qui restent une par une ?
		openExtraAll = function(_)
			local _, trees = ClientState.plot()
			local weakest = TreeRules.weakestOf(trees)
			opened = "plantExtraAll"
			window:confirm(
				Locale.text("extra.title"),
				Locale.text("extraAll.body", {
					max = Economy.treeLimit(ClientState.data),
					weakest = if weakest then Locale.text(`tree.{weakest.kind}`) else "",
				}),
				Locale.text("extra.yes"),
				Locale.text("button.later"),
				function()
					ClientState.send("plantExtraAll")
				end
			)
		end,
		openSwap = function(_, offer)
			opened = "swap"
			window:confirm(
				Locale.text("swap.title", { kind = Locale.text(`tree.{offer.kind}`) }),
				Locale.text("swap.body", { old = Locale.text(`tree.{offer.old}`), level = offer.level }),
				Locale.text("swap.yes"),
				Locale.text("swap.no"),
				function()
					ClientState.send("answerSwap", true)
				end
			)
		end,
		openSettings = function(_)
			open("settings")
		end,
		openStats = function(_)
			StatsPage.set(nil)
			ClientState.send("askStats")
			open("stats")
		end,
		openDaily = function(_)
			open("daily")
		end,
		openGuide = function(_)
			guideEntry = nil
			open("guide")
		end,
		openBook = function(_, page: string?)
			bookTab = page or bookTab
			open("book")
		end,
		statsArrived = function(_, stats: any)
			StatsPage.set(stats)
			if opened == "stats" then
				show()
			end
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
					else Locale.text("rebirth.body", {
						planet = Locale.planetName(next),
						coins = math.round(GameConfig.Rebirth.CoinBonusPerCrystal * 100),
						speed = math.round(GameConfig.Rebirth.SpeedBonusPerCrystal * 100),
					}),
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
