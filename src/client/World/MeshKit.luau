--!strict
-- Chantier 9 : copie les objets faits par Blender, rangés par le serveur dans ReplicatedStorage
-- (voir MeshLoader et MeshConfig). Les modèles n'ont pas de couleurs : chaque pièce porte le nom
-- de son rôle ("Body", "Fire"...), que le module appelant traduit en style.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeshKit = {}

export type Style = {
	color: Color3,
	neon: boolean?,
	glass: boolean?,
	transparency: number?,
	paint: boolean?, -- prend la couleur des variantes dorée et arc-en-ciel (créatures)
}

-- Le modèle `name` de la famille rangée dans `folder`, ou nil s'il n'est pas (encore) chargé.
function MeshKit.template(folder: string, name: string): Model?
	local family = ReplicatedStorage:FindFirstChild(folder)
	local template = family and family:FindFirstChild(name)
	return if template and template:IsA("Model") then template else nil
end

-- Copie les pièces de `template` dans `parent`, déplacées par `place`, avec le style de leur
-- rôle. `each` reçoit chaque pièce posée, son rôle et son style.
function MeshKit.copy(
	template: Model,
	parent: Instance,
	place: CFrame,
	style: (role: string) -> Style,
	each: ((part: BasePart, role: string, style: Style) -> ())?
)
	for _, source in template:GetChildren() do
		if not source:IsA("BasePart") then
			continue
		end
		local part = source:Clone()
		local role = part.Name
		local look = style(role)
		part.CFrame = place * source.CFrame
		part.Color = look.color
		part.Material = if look.neon
			then Enum.Material.Neon
			elseif look.glass then Enum.Material.Glass
			else Enum.Material.SmoothPlastic
		part.Transparency = look.transparency or 0
		part.Parent = parent
		if each then
			each(part, role, look)
		end
	end
end

return MeshKit
