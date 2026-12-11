class_name Palette
extends RefCounted
## Shared art-direction palette: dark metallic armor + crisp cyan / amber emissive accents.

const GUNMETAL := Color("2d343d")
const OBSIDIAN := Color("12151b")
const OLIVE_STEEL := Color("4a5340")
const STEEL := Color("66717c")
const CYAN := Color("38d9ff")
const AMBER := Color("ffb830")
const GREEN := Color("46e07a")
const RED := Color("ff5a4a")
const HUD_BG := Color("0f1620")
const HUD_BORDER := Color("3a5570")

## Emissive tone-down (bloom calm-down pass): every glow() energy is multiplied by this and capped,
## so accents read as crisp lit panels instead of washed-out neon glare.
const EMISSIVE_SCALE := 0.45
const EMISSIVE_MAX := 2.2

const METALLIC := 0.75
const ROUGHNESS := 0.36


## PBR armor plating (metallic 0.6-0.85, roughness 0.3-0.45).
static func armor(color: Color, metallic := METALLIC, roughness := ROUGHNESS) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.metallic_specular = 0.7
	m.roughness = roughness
	return m


## Crisp emissive core / ring / accent.
static func glow(color: Color, energy := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.5)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = emissive_energy(energy)
	m.roughness = 0.4
	return m


static func emissive_energy(requested: float) -> float:
	return minf(requested * EMISSIVE_SCALE, EMISSIVE_MAX)
