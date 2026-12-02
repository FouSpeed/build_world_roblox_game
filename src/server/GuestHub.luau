--!strict
-- Les visites entre joueurs d'un serveur : qui est chez qui, les portes ouvertes à chacun et
-- les images que le visiteur reçoit de la partie du propriétaire. Un visiteur regarde et
-- peut seulement attraper les créatures du propriétaire pour lui (voir PlayerSession).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared.Config.WorldConfig)
local Guests = require(Shared.Game.Guests)

-- Ce que la session d'un joueur offre aux visites (voir PlayerSession).
export type Member = {
	player: Player,
	slot: number,
	-- Le réglage du joueur : qui peut venir chez lui.
	setting: (self: Member) -> string,
	flush: (self: Member) -> (),
	-- Change dès que le visiteur doit tout redessiner (autre lieu ou autre planète).
	scene: (self: Member) -> string,
	-- Tout ce qu'un visiteur voit, et ce qui a changé depuis (nil : rien).
	image: (self: Member) -> { [string]: any },
	changes: (self: Member, events: { any }) -> { [string]: any }?,
	-- Côté visiteur : il arrive, reçoit des nouvelles, puis repart sur l'île.
	arrive: (self: Member, image: { [string]: any }) -> (),
	receive: (self: Member, news: { [string]: any }) -> (),
	depart: (self: Member, notice: { [string]: any }?) -> (),
	notify: (self: Member, key: string, values: { [string]: any }) -> (),
	doors: (self: Member, open: string) -> (),
}

type Visit = { owner: Member, scene: string }

export type Hub = {
	add: (self: Hub, member: Member) -> (),
	-- Le joueur quitte le serveur : ses visiteurs rentrent sur l'île.
	remove: (self: Hub, member: Member) -> (),
	-- Entre chez le joueur de cet emplacement, s'il le permet.
	enter: (self: Hub, visitor: Member, slot: number) -> boolean,
	-- Chez qui se trouve ce joueur, nil s'il n'est en visite nulle part.
	ownerOf: (self: Hub, visitor: Member) -> Member?,
	-- Renvoie le visiteur sur l'île ; `notice` : le texte qui lui dit pourquoi.
	leave: (self: Hub, visitor: Member, notice: string?) -> (),
	-- Met fin à la visite sans déplacer le joueur, parti ailleurs de lui-même.
	forget: (self: Hub, visitor: Member) -> (),
	-- Transmet aux visiteurs ce qui vient de se passer chez le propriétaire.
	share: (self: Hub, owner: Member, events: { any }) -> (),
	-- Renvoie ceux qui n'ont plus le droit d'être là et met les portes à jour.
	review: (self: Hub) -> (),
}

local GuestHub = {}

-- `isFriend` dit si deux joueurs sont amis sur Roblox.
function GuestHub.new(isFriend: (owner: Player, visitor: Player) -> boolean): Hub
	local members: { [number]: Member } = {} -- par emplacement
	local visits: { [Member]: Visit } = {}
	local hub: Hub

	local function mayVisit(visitor: Member, owner: Member): boolean
		if visitor == owner then
			return false
		end
		local setting = owner:setting()
		-- L'amitié n'est demandée à Roblox que si elle compte.
		return Guests.allows(setting, setting == "friends" and isFriend(owner.player, visitor.player))
	end

	local function visitorsOf(owner: Member): { Member }
		local list = {}
		for visitor, visit in visits do
			if visit.owner == owner then
				table.insert(list, visitor)
			end
		end
		return list
	end

	local function leave(visitor: Member, notice: string?)
		local visit = visits[visitor]
		if not visit then
			return
		end
		visits[visitor] = nil
		visitor:depart(
			if notice
				then { type = "notice", key = notice, values = { name = visit.owner.player.DisplayName } }
				else nil
		)
	end

	hub = {
		add = function(_, member: Member)
			members[member.slot] = member
		end,

		remove = function(_, member: Member)
			visits[member] = nil
			if members[member.slot] ~= member then
				return
			end
			members[member.slot] = nil
			for _, visitor in visitorsOf(member) do
				leave(visitor, "notice.guestOwnerLeft")
			end
		end,

		enter = function(_, visitor: Member, slot: number): boolean
			local owner = members[slot]
			if not owner or visits[visitor] or not mayVisit(visitor, owner) then
				return false
			end
			-- Ce qui attend d'être transmis l'est d'abord aux visiteurs déjà là.
			owner:flush()
			visits[visitor] = { owner = owner, scene = owner:scene() }
			visitor:arrive(owner:image())
			visitor:notify("notice.helpFriend", { name = owner.player.DisplayName })
			owner:notify("notice.guestArrived", { name = visitor.player.DisplayName })
			return true
		end,

		ownerOf = function(_, visitor: Member): Member?
			local visit = visits[visitor]
			return visit and visit.owner
		end,

		leave = function(_, visitor: Member, notice: string?)
			leave(visitor, notice)
		end,

		forget = function(_, visitor: Member)
			visits[visitor] = nil
		end,

		share = function(_, owner: Member, events: { any })
			local visitors = visitorsOf(owner)
			if #visitors == 0 then
				return
			end
			local scene = owner:scene()
			local image: { [string]: any }? = nil
			local changes = owner:changes(events)
			for _, visitor in visitors do
				local visit = visits[visitor]
				if visit.scene ~= scene then
					visit.scene = scene
					local drawn = image or owner:image()
					image = drawn
					visitor:receive({ image = drawn })
				elseif changes then
					visitor:receive(changes)
				end
			end
		end,

		review = function(_)
			for visitor, visit in table.clone(visits) do
				if not mayVisit(visitor, visit.owner) then
					leave(visitor, "notice.guestClosed")
				end
			end
			for _, visitor in members do
				local open: { [number]: boolean } = {}
				for slot, owner in members do
					open[slot] = mayVisit(visitor, owner)
				end
				visitor:doors(Guests.doors(open, WorldConfig.SlotCount))
			end
		end,
	}
	return hub
end

return GuestHub
