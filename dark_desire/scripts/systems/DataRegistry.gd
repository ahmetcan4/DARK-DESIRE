extends Node

# Central RPG Database for DARK DESIRE (All characters are adults aged 21+)

var characters: Dictionary = {}
var items: Dictionary = {}
var enemies: Dictionary = {}
var bosses: Dictionary = {}
var areas: Dictionary = {}
var quests: Dictionary = {}
var skill_trees: Dictionary = {}
var dialogues: Dictionary = {}


func _ready() -> void:
	_init_characters()
	_init_items()
	_init_skill_trees()
	_init_enemies_and_bosses()
	_init_areas()
	_init_quests()
	_init_dialogues()


func _init_characters() -> void:
	characters = {
		"kaelen": {
			"id": "kaelen",
			"age": 24,
			"name_en": "Kaelen Voss",
			"name_tr": "Kaelen Voss",
			"title_en": "Crimson Blade",
			"title_tr": "Kizil Kilic",
			"style_en": "Fast Katana Combos & Crimson Bleed",
			"style_tr": "Hizli Katana Kombolari ve Kanama",
			"bio_en": "A ruthless 24-year-old duelist whose cursed blood-forged katana drinks the essence of eclipse fiends.",
			"bio_tr": "24 yasinda acimasiz bir duellocu. Lanetli kan katanasiyla tutulma yaratiklarinin ozunu bicer.",
			"model_default": "res://assets/characters/kaelen_default.glb",
			"model_alt": "res://assets/characters/kaelen_alt.glb",
			"accent_color": Color(0.95, 0.18, 0.28),
			"base_hp": 140.0,
			"base_atk": 24.0,
			"base_def": 10.0,
			"base_crit": 0.18,
			"base_speed": 7.6,
			"base_stamina": 110.0,
			"default_weapon": "wpn_crimson_katana",
			"specials": [
				{"id": "crimson_dash", "name_en": "Scarlet Flash", "name_tr": "Kizil Parlama", "cost": 25.0, "cd": 4.0, "mult": 1.65, "range": 4.8, "bleed": 12.0},
				{"id": "blood_crescent", "name_en": "Blood Crescent", "name_tr": "Kan Hilali", "cost": 30.0, "cd": 6.0, "mult": 1.85, "range": 5.2, "bleed": 18.0},
				{"id": "crimson_parry_stance", "name_en": "Ruby Counter", "name_tr": "Yakut Karsiligi", "cost": 20.0, "cd": 7.0, "mult": 1.40, "heal": 18.0, "range": 3.5},
			],
			"ultimate": {"id": "ult_eclipse_blossom", "name_en": "Eclipse Lotus Execution", "name_tr": "Tutulma Lotusu Infazi", "cost": 100.0, "cd": 16.0, "mult": 4.2, "range": 6.5},
		},
		"seraphina": {
			"id": "seraphina",
			"age": 25,
			"name_en": "Seraphina Nyx",
			"name_tr": "Seraphina Nyx",
			"title_en": "Shadow Reaper",
			"title_tr": "Golge Bicici",
			"style_en": "Dual Daggers, Shadow Step & Crit Assassination",
			"style_tr": "Cift Hancer, Golge Adimi ve Kritik Suikast",
			"bio_en": "A seductive 25-year-old phantom assassin who weaves through darkness with lethal precision.",
			"bio_tr": "25 yasinda gizemli bir golge suikastcisi. Karanligin icinden olumcul bir zerafetle gecer.",
			"model_default": "res://assets/characters/seraphina_default.glb",
			"model_alt": "res://assets/characters/seraphina_alt.glb",
			"accent_color": Color(0.68, 0.25, 0.98),
			"base_hp": 120.0,
			"base_atk": 27.0,
			"base_def": 8.0,
			"base_crit": 0.28,
			"base_speed": 8.6,
			"base_stamina": 125.0,
			"default_weapon": "wpn_shadow_fangs",
			"specials": [
				{"id": "shadow_step", "name_en": "Shadow Blink", "name_tr": "Golge Sicrayisi", "cost": 22.0, "cd": 3.5, "mult": 1.55, "range": 5.5, "teleport": true},
				{"id": "phantom_flurry", "name_en": "Phantom Flurry", "name_tr": "Hayalet Firtinasi", "cost": 30.0, "cd": 5.5, "mult": 2.05, "range": 4.0},
				{"id": "veil_of_desire", "name_en": "Veil of Desire", "name_tr": "Arzu Perdesi", "cost": 25.0, "cd": 8.0, "mult": 1.30, "heal": 15.0, "range": 4.2},
			],
			"ultimate": {"id": "ult_midnight_eclipse", "name_en": "Nocturne Guillotine", "name_tr": "Gece Giyotini", "cost": 100.0, "cd": 16.0, "mult": 4.5, "range": 6.0},
		},
		"isolde": {
			"id": "isolde",
			"age": 27,
			"name_en": "Isolde Aurelia",
			"name_tr": "Isolde Aurelia",
			"title_en": "Arcane Empress",
			"title_tr": "Gizem Imparatoricesi",
			"style_en": "Elemental Magic, Ranged Orbs & AoE Control",
			"style_tr": "Element Buyusu, Menzilli Kureler ve Alan Kontrolu",
			"bio_en": "A regal 27-year-old archmage exiled from the Astral Court, commanding searing arcane storms.",
			"bio_tr": "27 yasinda asil bir basbuyucu. Yildiz Sarayi'ndan surgun edilmis, yakici buyu firtinalarina hukmeder.",
			"model_default": "res://assets/characters/isolde_default.glb",
			"model_alt": "res://assets/characters/isolde_alt.glb",
			"accent_color": Color(0.28, 0.78, 1.0),
			"base_hp": 115.0,
			"base_atk": 29.0,
			"base_def": 9.0,
			"base_crit": 0.20,
			"base_speed": 7.1,
			"base_stamina": 105.0,
			"default_weapon": "wpn_astral_scepter",
			"specials": [
				{"id": "arcane_nova", "name_en": "Astral Detonation", "name_tr": "Yildiz Patlamasi", "cost": 26.0, "cd": 4.5, "mult": 1.95, "range": 6.8},
				{"id": "frost_chain", "name_en": "Glacial Bind", "name_tr": "Buzul Zinciri", "cost": 28.0, "cd": 6.5, "mult": 1.60, "stagger": 35.0, "range": 7.5},
				{"id": "imperial_ward", "name_en": "Empress Sanctum", "name_tr": "Imparatorice Kalkani", "cost": 25.0, "cd": 9.0, "mult": 1.25, "heal": 28.0, "range": 5.0},
			],
			"ultimate": {"id": "ult_starfall", "name_en": "Sovereign Starfall", "name_tr": "Hukumdar Yildiz Yagmuru", "cost": 100.0, "cd": 16.0, "mult": 4.4, "range": 8.5},
		},
		"freya": {
			"id": "freya",
			"age": 26,
			"name_en": "Freya Ignis",
			"name_tr": "Freya Ignis",
			"title_en": "Scarlet Valkyrie",
			"title_tr": "Kizil Valkyrie",
			"style_en": "Heavy Greatsword, Guard Mastery & High Stagger",
			"style_tr": "Agir Buyuk Kilic, Savunma ve Yuksek Sersemletme",
			"bio_en": "A proud 26-year-old war-maiden wielding a molten greatsword capable of shattering demonic armor.",
			"bio_tr": "26 yasinda gururlu bir savasci. Iblis zirhlarini parcalayan erimis buyuk kiliciyla savasir.",
			"model_default": "res://assets/characters/freya_default.glb",
			"model_alt": "res://assets/characters/freya_alt.glb",
			"accent_color": Color(1.0, 0.52, 0.16),
			"base_hp": 180.0,
			"base_atk": 25.0,
			"base_def": 16.0,
			"base_crit": 0.14,
			"base_speed": 6.8,
			"base_stamina": 120.0,
			"default_weapon": "wpn_valkyrie_blade",
			"specials": [
				{"id": "valkyrie_breaker", "name_en": "Aegis Cleave", "name_tr": "Kalkan Yaran", "cost": 28.0, "cd": 5.0, "mult": 2.15, "stagger": 45.0, "range": 4.6},
				{"id": "solar_slam", "name_en": "Molten Judgment", "name_tr": "Erimis Yargi", "cost": 32.0, "cd": 6.5, "mult": 2.30, "stagger": 50.0, "range": 5.2},
				{"id": "iron_resolve", "name_en": "Valkyrie Bastion", "name_tr": "Valkyrie Kalesi", "cost": 22.0, "cd": 8.0, "mult": 1.35, "heal": 30.0, "range": 4.0},
			],
			"ultimate": {"id": "ult_ragnarok_cleave", "name_en": "Crimson Ragnarok", "name_tr": "Kizil Ragnarok", "cost": 100.0, "cd": 16.0, "mult": 4.6, "stagger": 80.0, "range": 6.8},
		},
		"lilith": {
			"id": "lilith",
			"age": 23,
			"name_en": "Lilith Vesper",
			"name_tr": "Lilith Vesper",
			"title_en": "Void Dancer",
			"title_tr": "Bosluk Danscisi",
			"style_en": "Aerial Acrobatic Chakrams & Dark Energy",
			"style_tr": "Havada Akrobatik Cemberler ve Karanlik Enerji",
			"bio_en": "A captivating 23-year-old aerial dancer whose twin void chakrams turn battlefields into deadly choreography.",
			"bio_tr": "23 yasinda buyuleyici bir dansci. Cift bosluk cemberleriyle savas alanini olumcul bir dansa cevirir.",
			"model_default": "res://assets/characters/lilith_default.glb",
			"model_alt": "res://assets/characters/lilith_alt.glb",
			"accent_color": Color(0.22, 0.92, 0.95),
			"base_hp": 128.0,
			"base_atk": 26.0,
			"base_def": 9.0,
			"base_crit": 0.24,
			"base_speed": 8.4,
			"base_stamina": 130.0,
			"default_weapon": "wpn_void_chakrams",
			"specials": [
				{"id": "void_pirouette", "name_en": "Void Pirouette", "name_tr": "Bosluk Donusu", "cost": 22.0, "cd": 4.0, "mult": 1.75, "range": 5.0},
				{"id": "abyss_rings", "name_en": "Abyssal Chakrams", "name_tr": "Ucurum Cemberleri", "cost": 28.0, "cd": 5.5, "mult": 1.90, "range": 6.5},
				{"id": "velvet_embrace", "name_en": "Velvet Drain", "name_tr": "Kadife Emisi", "cost": 24.0, "cd": 7.5, "mult": 1.50, "heal": 24.0, "range": 4.5},
			],
			"ultimate": {"id": "ult_void_waltz", "name_en": "Waltz of Oblivion", "name_tr": "Yok Olus Valsi", "cost": 100.0, "cd": 16.0, "mult": 4.35, "range": 7.0},
		},
	}


func _init_items() -> void:
	items = {
		# Weapons
		"wpn_crimson_katana": {"id": "wpn_crimson_katana", "type": "weapon", "rarity": "Common", "name_en": "Bloodthorn Katana", "name_tr": "Kan Dikeni Katana", "desc_en": "Kaelen's signature folded ruby blade.", "desc_tr": "Kaelen'in ozel yakut katanasi.", "atk": 12, "crit": 0.04, "hp": 0, "def": 0, "spd": 0.2, "price": 100},
		"wpn_eclipse_muramasa": {"id": "wpn_eclipse_muramasa", "type": "weapon", "rarity": "Epic", "name_en": "Eclipse Muramasa", "name_tr": "Tutulma Muramasa", "desc_en": "Forged in demon ash; thirsts for boss blood.", "desc_tr": "Iblis kulunde dovulmus efsanevi kilic.", "atk": 28, "crit": 0.10, "hp": 25, "def": 2, "spd": 0.4, "price": 450},
		"wpn_shadow_fangs": {"id": "wpn_shadow_fangs", "type": "weapon", "rarity": "Common", "name_en": "Twin Dusk Fangs", "name_tr": "Cift Alacakaranlik Disi", "desc_en": "Balanced shadowsteel daggers.", "desc_tr": "Dengeli golge celigi hancerler.", "atk": 14, "crit": 0.08, "hp": 0, "def": 0, "spd": 0.3, "price": 100},
		"wpn_phantom_stiletto": {"id": "wpn_phantom_stiletto", "type": "weapon", "rarity": "Legendary", "name_en": "Nightmare Stilettos", "name_tr": "Kabus Hancerleri", "desc_en": "Strikes slip past enemy guard.", "desc_tr": "Savunmalari delen karanlik hancerler.", "atk": 34, "crit": 0.14, "hp": 15, "def": 2, "spd": 0.6, "price": 620},
		"wpn_astral_scepter": {"id": "wpn_astral_scepter", "type": "weapon", "rarity": "Common", "name_en": "Moonlit Grimoire Staff", "name_tr": "Ay Isigi Asasi", "desc_en": "Channels crisp astral arcs.", "desc_tr": "Yildiz buyusu akisi saglayan asa.", "atk": 15, "crit": 0.05, "hp": 10, "def": 0, "spd": 0.0, "price": 100},
		"wpn_sovereign_rod": {"id": "wpn_sovereign_rod", "type": "weapon", "rarity": "Epic", "name_en": "Empress Comet Rod", "name_tr": "Imparatorice Kuyrukluyildiz Asasi", "desc_en": "Amplifies elemental detonations.", "desc_tr": "Element patlamalarini guclendirir.", "atk": 31, "crit": 0.09, "hp": 30, "def": 3, "spd": 0.2, "price": 480},
		"wpn_valkyrie_blade": {"id": "wpn_valkyrie_blade", "type": "weapon", "rarity": "Common", "name_en": "Ignis Greatsword", "name_tr": "Ignis Buyuk Kilici", "desc_en": "Heavy runic slab of scarlet iron.", "desc_tr": "Kizil demirden agir runik kilic.", "atk": 16, "crit": 0.03, "hp": 25, "def": 4, "spd": 0.0, "price": 100},
		"wpn_ragnarok_edge": {"id": "wpn_ragnarok_edge", "type": "weapon", "rarity": "Legendary", "name_en": "Sunbreaker Claymore", "name_tr": "Gunes Kiran Kilic", "desc_en": "Crushes elite guard bars on impact.", "desc_tr": "Elit savunmalarini tek darbede kirar.", "atk": 36, "crit": 0.08, "hp": 50, "def": 8, "spd": 0.1, "price": 650},
		"wpn_void_chakrams": {"id": "wpn_void_chakrams", "type": "weapon", "rarity": "Common", "name_en": "Vesper Rings", "name_tr": "Vesper Cemberleri", "desc_en": "Razor void-glass spinning blades.", "desc_tr": "Keskin bosluk camindan donen cemberler.", "atk": 13, "crit": 0.07, "hp": 5, "def": 0, "spd": 0.3, "price": 100},
		"wpn_oblivion_halos": {"id": "wpn_oblivion_halos", "type": "weapon", "rarity": "Epic", "name_en": "Abyssal Dancer Halos", "name_tr": "Ucurum Dansci Haleleri", "desc_en": "Slices through multiple foes mid-air.", "desc_tr": "Havada birden fazla dusmani bicer.", "atk": 30, "crit": 0.12, "hp": 20, "def": 3, "spd": 0.5, "price": 500},
		# Armors
		"arm_velvet_corset": {"id": "arm_velvet_corset", "type": "armor", "rarity": "Common", "name_en": "Velvet Duelist Corset", "name_tr": "Kadife Duellocu Korsesi", "desc_en": "Flexible crimson silk reinforced with dark leather.", "desc_tr": "Koyu deriyle guclendirilmis kizil ipek korse.", "atk": 2, "crit": 0.02, "hp": 35, "def": 6, "spd": 0.2, "price": 120},
		"arm_obsidian_plate": {"id": "arm_obsidian_plate", "type": "armor", "rarity": "Rare", "name_en": "Obsidian Rose Harness", "name_tr": "Obsidiyen Gul Zirhi", "desc_en": "Gleaming dark filigree offering strong protection.", "desc_tr": "Guclu koruma saglayan zarif obsidiyen zirh.", "atk": 4, "crit": 0.03, "hp": 65, "def": 12, "spd": 0.1, "price": 280},
		"arm_seraph_vestments": {"id": "arm_seraph_vestments", "type": "armor", "rarity": "Epic", "name_en": "Fallen Seraph Garb", "name_tr": "Dusmus Melek Giysisi", "desc_en": "Woven from sanctuary silk and gold.", "desc_tr": "Mabet ipegi ve altindan dokunmustur.", "atk": 8, "crit": 0.05, "hp": 95, "def": 16, "spd": 0.3, "price": 460},
		"arm_eclipse_regalia": {"id": "arm_eclipse_regalia", "type": "armor", "rarity": "Legendary", "name_en": "Sovereign Eclipse Regalia", "name_tr": "Hukumdar Tutulma Kiyafeti", "desc_en": "Masterwork dark fantasy couture forged for the final throne.", "desc_tr": "Nihai taht icin uretilmis ustun tutulma zirhi.", "atk": 14, "crit": 0.08, "hp": 140, "def": 24, "spd": 0.4, "price": 750},
		# Accessories
		"acc_ruby_choker": {"id": "acc_ruby_choker", "type": "accessory", "rarity": "Rare", "name_en": "Crimson Desire Choker", "name_tr": "Kizil Arzu Gerdanligi", "desc_en": "Pulses with warm vitality and critical focus.", "desc_tr": "Sicak yasam enerjisi ve kritik odak verir.", "atk": 6, "crit": 0.06, "hp": 30, "def": 3, "spd": 0.2, "price": 220},
		"acc_void_pendant": {"id": "acc_void_pendant", "type": "accessory", "rarity": "Epic", "name_en": "Abyssal Heart Pendant", "name_tr": "Ucurum Kalbi Kolyesi", "desc_en": "Boosts attack power and swift evasion.", "desc_tr": "Saldiri gucunu ve kacinma hizini artirir.", "atk": 12, "crit": 0.08, "hp": 40, "def": 5, "spd": 0.5, "price": 400},
		"acc_crown_thorns": {"id": "acc_crown_thorns", "type": "accessory", "rarity": "Legendary", "name_en": "Nocturna's Signet", "name_tr": "Nocturna'nin Muhru", "desc_en": "Dropped by the Eclipse Sovereigns.", "desc_tr": "Tutulma Hukumdarlarindan dusen efsanevi yuzuk.", "atk": 18, "crit": 0.12, "hp": 70, "def": 9, "spd": 0.5, "price": 800},
		# Consumables & Materials
		"con_crimson_elixir": {"id": "con_crimson_elixir", "type": "consumable", "rarity": "Common", "name_en": "Crimson Elixir", "name_tr": "Kizil Iksir", "desc_en": "Restores 85 HP instantly.", "desc_tr": "Aninda 85 Can yeniler.", "heal": 85.0, "price": 45},
		"con_eclipse_draught": {"id": "con_eclipse_draught", "type": "consumable", "rarity": "Rare", "name_en": "Eclipse Draught", "name_tr": "Tutulma Ickisi", "desc_en": "Restores 140 HP and +50 Eclipse Energy.", "desc_tr": "140 Can ve +50 Tutulma Enerjisi yeniler.", "heal": 140.0, "energy": 50.0, "price": 90},
		"mat_crimson_rose": {"id": "mat_crimson_rose", "type": "material", "rarity": "Rare", "name_en": "Velvet Crimson Rose", "name_tr": "Kadife Kizil Gul", "desc_en": "A rare romantic gift cherished by the heroines.", "desc_tr": "Kahramanlarin cok sevdigi nadir bir romantik hediye.", "price": 120},
		"mat_eclipse_ore": {"id": "mat_eclipse_ore", "type": "material", "rarity": "Rare", "name_en": "Eclipse Bloodstone", "name_tr": "Tutulma Kan Tasi", "desc_en": "Used at the Crimson Forge to upgrade weapon tiers.", "desc_tr": "Kizil Ocakta silahlari gelistirmek icin kullanilir.", "price": 110},
	}


func _init_skill_trees() -> void:
	# 6 meaningful passive/active upgrade nodes per character
	for cid in characters.keys():
		var c: Dictionary = characters[cid]
		skill_trees[cid] = [
			{"id": "edge_1", "name_en": "Lethal Grace I", "name_tr": "Olumcul Zarafet I", "desc_en": "+8 Base Attack", "desc_tr": "+8 Temel Saldiri", "cost": 1, "req": "", "atk": 8},
			{"id": "vital_1", "name_en": "Velvet Pulse I", "name_tr": "Kadife Nabiz I", "desc_en": "+35 Max HP & +15 Stamina", "desc_tr": "+35 Maks Can ve +15 Dayaniklilik", "cost": 1, "req": "", "hp": 35, "stamina": 15},
			{"id": "crit_1", "name_en": "Precision Eye", "name_tr": "Keskin Bakis", "desc_en": "+8% Critical Chance", "desc_tr": "+%8 Kritik Sansi", "cost": 1, "req": "edge_1", "crit": 0.08},
			{"id": "guard_1", "name_en": "Iron Corset", "name_tr": "Demir Zirh", "desc_en": "+8 Defense & +0.5 Move Speed", "desc_tr": "+8 Savunma ve +0.5 Hiz", "cost": 1, "req": "vital_1", "def": 8, "spd": 0.5},
			{"id": "mastery_1", "name_en": "Eclipse Mastery", "name_tr": "Tutulma Ustaligi", "desc_en": "+16 Attack & +25% Special Damage", "desc_tr": "+16 Saldiri ve +%25 Ozel Yetenek Hasari", "cost": 2, "req": "crit_1", "atk": 16, "skill_mult": 0.25},
			{"id": "sovereign_1", "name_en": "Sovereign Awakening", "name_tr": "Hukumdar Uyanisi", "desc_en": "+60 Max HP, +12 ATK, +6% Crit", "desc_tr": "+60 Can, +12 Saldiri, +%6 Kritik", "cost": 2, "req": "mastery_1", "hp": 60, "atk": 12, "crit": 0.06},
		]


func _init_enemies_and_bosses() -> void:
	enemies = {
		# 8 Regular Archetypes
		"ash_ghoul": {"id": "ash_ghoul", "name_en": "Ash Ghoul", "name_tr": "Kul Hortlagi", "model": "res://assets/enemies/ash_ghoul.glb", "hp": 85.0, "atk": 12.0, "speed": 4.0, "xp": 35, "gold": 25, "stagger": 35.0, "is_elite": false, "ranged": false, "dodge_chance": 0.05},
		"blood_acolyte": {"id": "blood_acolyte", "name_en": "Blood Acolyte", "name_tr": "Kan Muridi", "model": "res://assets/enemies/blood_acolyte.glb", "hp": 75.0, "atk": 15.0, "speed": 3.6, "xp": 42, "gold": 30, "stagger": 30.0, "is_elite": false, "ranged": true, "dodge_chance": 0.10},
		"shadow_hound": {"id": "shadow_hound", "name_en": "Shadow Hound", "name_tr": "Golge Tazisi", "model": "res://assets/enemies/shadow_hound.glb", "hp": 70.0, "atk": 14.0, "speed": 5.8, "xp": 40, "gold": 28, "stagger": 25.0, "is_elite": false, "ranged": false, "dodge_chance": 0.22},
		"iron_sentinel": {"id": "iron_sentinel", "name_en": "Iron Sentinel", "name_tr": "Demir Nobetci", "model": "res://assets/enemies/iron_sentinel.glb", "hp": 135.0, "atk": 18.0, "speed": 3.2, "xp": 55, "gold": 40, "stagger": 65.0, "is_elite": false, "ranged": false, "block_chance": 0.35},
		"blight_archer": {"id": "blight_archer", "name_en": "Blight Marksman", "name_tr": "Maraz Okcusu", "model": "res://assets/enemies/blight_archer.glb", "hp": 68.0, "atk": 16.0, "speed": 3.8, "xp": 44, "gold": 32, "stagger": 28.0, "is_elite": false, "ranged": true, "dodge_chance": 0.18},
		"void_wisp": {"id": "void_wisp", "name_en": "Void Seraph", "name_tr": "Bosluk Ruhu", "model": "res://assets/enemies/void_wisp.glb", "hp": 80.0, "atk": 19.0, "speed": 4.4, "xp": 50, "gold": 38, "stagger": 32.0, "is_elite": false, "ranged": true, "dodge_chance": 0.20},
		"crypt_brute": {"id": "crypt_brute", "name_en": "Crypt Brute", "name_tr": "Mahzen Zebanisi", "model": "res://assets/enemies/crypt_brute.glb", "hp": 160.0, "atk": 22.0, "speed": 2.9, "xp": 65, "gold": 48, "stagger": 80.0, "is_elite": false, "ranged": false, "block_chance": 0.20},
		"dusk_assassin": {"id": "dusk_assassin", "name_en": "Dusk Blade", "name_tr": "Alacakaranlik Suikastcisi", "model": "res://assets/enemies/dusk_assassin.glb", "hp": 95.0, "atk": 20.0, "speed": 5.6, "xp": 60, "gold": 45, "stagger": 35.0, "is_elite": false, "ranged": false, "dodge_chance": 0.32},
		# 4 Elite Archetypes
		"crimson_templar": {"id": "crimson_templar", "name_en": "Crimson Templar (Elite)", "name_tr": "Kizil Tapinakci (Elit)", "model": "res://assets/enemies/crimson_templar.glb", "hp": 260.0, "atk": 26.0, "speed": 4.2, "xp": 130, "gold": 110, "stagger": 100.0, "is_elite": true, "ranged": false, "block_chance": 0.35},
		"abyssal_matron": {"id": "abyssal_matron", "name_en": "Abyssal Matron (Elite)", "name_tr": "Ucurum Rahibesi (Elit)", "model": "res://assets/enemies/abyssal_matron.glb", "hp": 230.0, "atk": 28.0, "speed": 4.0, "xp": 140, "gold": 120, "stagger": 85.0, "is_elite": true, "ranged": true, "dodge_chance": 0.25},
		"bone_executioner": {"id": "bone_executioner", "name_en": "Bone Executioner (Elite)", "name_tr": "Kemik Celladi (Elit)", "model": "res://assets/enemies/bone_executioner.glb", "hp": 290.0, "atk": 30.0, "speed": 3.7, "xp": 150, "gold": 130, "stagger": 115.0, "is_elite": true, "ranged": false, "block_chance": 0.25},
		"obsidian_golem": {"id": "obsidian_golem", "name_en": "Obsidian Golem (Elite)", "name_tr": "Obsidiyen Golem (Elit)", "model": "res://assets/enemies/obsidian_golem.glb", "hp": 340.0, "atk": 32.0, "speed": 3.0, "xp": 165, "gold": 150, "stagger": 140.0, "is_elite": true, "ranged": false, "block_chance": 0.40},
	}

	bosses = {
		"boss_malakor": {
			"id": "boss_malakor", "name_en": "Malakor, Butcher of Ash", "name_tr": "Kul Kasabi Malakor",
			"model": "res://assets/bosses/boss_malakor.glb", "hp": 720.0, "atk": 28.0, "speed": 4.1,
			"stagger": 160.0, "xp": 420, "gold": 350, "reward_item": "arm_obsidian_plate",
			"unlock_area": "ancient_temple", "accent": Color(0.95, 0.22, 0.16),
		},
		"boss_vaelora": {
			"id": "boss_vaelora", "name_en": "High Priestess Vaelora", "name_tr": "Basrahibe Vaelora",
			"model": "res://assets/bosses/boss_vaelora.glb", "hp": 920.0, "atk": 32.0, "speed": 4.6,
			"stagger": 180.0, "xp": 560, "gold": 480, "reward_item": "wpn_eclipse_muramasa",
			"unlock_area": "haunted_forest", "accent": Color(0.95, 0.78, 0.28),
		},
		"boss_morwen": {
			"id": "boss_morwen", "name_en": "Dreadqueen Morwen", "name_tr": "Kabus Kralicesi Morwen",
			"model": "res://assets/bosses/boss_morwen.glb", "hp": 1150.0, "atk": 36.0, "speed": 5.3,
			"stagger": 200.0, "xp": 720, "gold": 600, "reward_item": "arm_seraph_vestments",
			"unlock_area": "underground_dungeon", "accent": Color(0.45, 0.95, 0.55),
		},
		"boss_kaelthar": {
			"id": "boss_kaelthar", "name_en": "Warden Kaelthar the Undying", "name_tr": "Olumsuz Gardiyan Kaelthar",
			"model": "res://assets/bosses/boss_kaelthar.glb", "hp": 1400.0, "atk": 40.0, "speed": 4.2,
			"stagger": 240.0, "xp": 900, "gold": 750, "reward_item": "wpn_ragnarok_edge",
			"unlock_area": "demonic_castle", "accent": Color(0.30, 0.85, 1.0),
		},
		"boss_azrael": {
			"id": "boss_azrael", "name_en": "Archfiend Azrael of the Eclipse", "name_tr": "Tutulma Basiblis Azrael",
			"model": "res://assets/bosses/boss_azrael.glb", "hp": 1850.0, "atk": 45.0, "speed": 5.0,
			"stagger": 280.0, "xp": 1500, "gold": 1200, "reward_item": "arm_eclipse_regalia",
			"unlock_area": "final_arena", "accent": Color(1.0, 0.22, 0.65),
		},
	}


func _init_areas() -> void:
	areas = {
		"hub": {"id": "hub", "order": 0, "name_en": "Velvet Sanctum (Hub)", "name_tr": "Kadife Mabet (Merkez)", "desc_en": "Sanctuary of the five heroines, Crimson Forge, and portals.", "desc_tr": "Bes kahramanin siginagi, Kizil Ocak ve gecitler.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.10, 0.04, 0.14), "floor": Color(0.14, 0.10, 0.16), "accent": Color(0.95, 0.25, 0.45), "bgm": "hub", "boss": ""},
		"dark_city": {"id": "dark_city", "order": 1, "name_en": "Ashenspire City", "name_tr": "Kul Kulesi Sehri", "desc_en": "A ruined gothic metropolis burning under crimson ash.", "desc_tr": "Kizil kul altinda yanan gotik harabe sehir.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.12, 0.04, 0.06), "floor": Color(0.16, 0.13, 0.14), "accent": Color(1.0, 0.28, 0.22), "bgm": "explore", "boss": "boss_malakor"},
		"ancient_temple": {"id": "ancient_temple", "order": 2, "name_en": "Sunless Sanctuary", "name_tr": "Gunessiz Tapinak", "desc_en": "Moonlit marble colonnades haunted by fallen priestesses.", "desc_tr": "Dusmus rahibelerin dolastigi ay isikli mermer tapinak.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.08, 0.09, 0.18), "floor": Color(0.22, 0.21, 0.26), "accent": Color(0.95, 0.78, 0.32), "bgm": "explore", "boss": "boss_vaelora"},
		"haunted_forest": {"id": "haunted_forest", "order": 3, "name_en": "Whispering Thornwood", "name_tr": "Fisildayan Diken Ormani", "desc_en": "Mist-choked cursed woods prowled by shadow beasts.", "desc_tr": "Golge yaratiklarinin avlandigi sisli lanetli orman.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.04, 0.10, 0.09), "floor": Color(0.10, 0.15, 0.12), "accent": Color(0.45, 0.95, 0.55), "bgm": "explore", "boss": "boss_morwen"},
		"underground_dungeon": {"id": "underground_dungeon", "order": 4, "name_en": "Netherbound Vaults", "name_tr": "Yeralti Zindanlari", "desc_en": "Frozen iron catacombs guarding ancient prison seals.", "desc_tr": "Kadim muhurleri koruyan donmus demir zindanlar.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.04, 0.07, 0.14), "floor": Color(0.13, 0.16, 0.21), "accent": Color(0.32, 0.84, 1.0), "bgm": "explore", "boss": "boss_kaelthar"},
		"demonic_castle": {"id": "demonic_castle", "order": 5, "name_en": "Obsidian Citadel", "name_tr": "Obsidiyen Kale", "desc_en": "The crimson fortress of the Eclipse Legion.", "desc_tr": "Tutulma Lejyonunun kizil kalesi.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.14, 0.03, 0.12), "floor": Color(0.12, 0.08, 0.15), "accent": Color(0.88, 0.20, 0.95), "bgm": "combat", "boss": ""},
		"final_arena": {"id": "final_arena", "order": 6, "name_en": "Throne of Endless Desire", "name_tr": "Sonsuz Arzu Tahti", "desc_en": "The shattered eclipse cathedral where Azrael awaits.", "desc_tr": "Azrael'in bekledigi parcalanmis tutulma katedrali.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.18, 0.02, 0.10), "floor": Color(0.10, 0.06, 0.12), "accent": Color(1.0, 0.22, 0.65), "bgm": "boss", "boss": "boss_azrael"},
		"training_arena": {"id": "training_arena", "order": 7, "name_en": "Training Arena", "name_tr": "Egitim Arenasi", "desc_en": "Hone combos, air juggles, and parries against practice waves.", "desc_tr": "Kombulari, hava saldirilarini ve savusturmalari calisin.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.08, 0.08, 0.12), "floor": Color(0.18, 0.18, 0.22), "accent": Color(0.4, 0.85, 1.0), "bgm": "combat", "boss": ""},
		"boss_rush": {"id": "boss_rush", "order": 8, "name_en": "Boss Rush Gauntlet", "name_tr": "Boss Kusatma Arenasi", "desc_en": "Confront all five Eclipse Wardens in succession.", "desc_tr": "Bes Tutulma Muhafiziyla art arda yuzlesin.", "scene": "res://scenes/levels/WorldArea.tscn", "sky": Color(0.16, 0.03, 0.08), "floor": Color(0.14, 0.08, 0.10), "accent": Color(1.0, 0.35, 0.25), "bgm": "boss", "boss": "boss_malakor"},
	}


func _init_quests() -> void:
	quests = {
		"mq_01_ashen": {
			"id": "mq_01_ashen", "is_main": true, "next_quest": "mq_02_temple",
			"title_en": "I. Blood Over Ashenspire", "title_tr": "I. Kul Kulesi Uzerinde Kan",
			"desc_en": "Enter Ashenspire City, defeat 3 eclipse beasts, and slay Malakor, Butcher of Ash.",
			"desc_tr": "Kul Kulesi Sehrine gir, 3 tutulma yaratigini yen ve Kul Kasabi Malakor'u katlet.",
			"target_kills": 3, "target_boss": "boss_malakor", "reward_xp": 250, "reward_gold": 200, "reward_item": "acc_ruby_choker",
		},
		"mq_02_temple": {
			"id": "mq_02_temple", "is_main": true, "next_quest": "mq_03_forest",
			"title_en": "II. Tears of the Sunless Temple", "title_tr": "II. Gunessiz Tapinagin Gozyaslari",
			"desc_en": "Cleanse Sunless Sanctuary by defeating 4 guardians and High Priestess Vaelora.",
			"desc_tr": "4 muhafizi ve Basrahibe Vaelora'yi yenerek Gunessiz Tapinagi arindir.",
			"target_kills": 4, "target_boss": "boss_vaelora", "reward_xp": 380, "reward_gold": 300, "reward_item": "wpn_sovereign_rod",
		},
		"mq_03_forest": {
			"id": "mq_03_forest", "is_main": true, "next_quest": "mq_04_dungeon",
			"title_en": "III. Whispers in the Thornwood", "title_tr": "III. Diken Ormanindaki Fisiltilar",
			"desc_en": "Survive Whispering Thornwood, slay 4 beasts, and defeat Dreadqueen Morwen.",
			"desc_tr": "Fisildayan Diken Ormaninda 4 yaratigi yen ve Kabus Kralicesi Morwen'i alt et.",
			"target_kills": 4, "target_boss": "boss_morwen", "reward_xp": 500, "reward_gold": 420, "reward_item": "wpn_oblivion_halos",
		},
		"mq_04_dungeon": {
			"id": "mq_04_dungeon", "is_main": true, "next_quest": "mq_05_citadel",
			"title_en": "IV. Chains of the Nether Vault", "title_tr": "IV. Yeralti Zindaninin Zincirleri",
			"desc_en": "Breach Netherbound Vaults, defeat 4 wardens, and shatter Warden Kaelthar.",
			"desc_tr": "Yeralti Zindanlarinda 4 muhafizi yen ve Olumsuz Gardiyan Kaelthar'i parcala.",
			"target_kills": 4, "target_boss": "boss_kaelthar", "reward_xp": 650, "reward_gold": 550, "reward_item": "acc_void_pendant",
		},
		"mq_05_citadel": {
			"id": "mq_05_citadel", "is_main": true, "next_quest": "mq_06_finale",
			"title_en": "V. Siege of Obsidian Citadel", "title_tr": "V. Obsidiyen Kale Kusatmasi",
			"desc_en": "Break the Crimson Templars inside Obsidian Citadel (defeat 5 elite/regular foes) to unlock the Final Arena.",
			"desc_tr": "Nihai Arenayi acmak icin Obsidiyen Kalede 5 dusmani yen.",
			"target_kills": 5, "target_boss": "", "unlock_area": "final_arena", "reward_xp": 800, "reward_gold": 700, "reward_item": "wpn_phantom_stiletto",
		},
		"mq_06_finale": {
			"id": "mq_06_finale", "is_main": true, "next_quest": "",
			"title_en": "VI. Throne of Endless Desire", "title_tr": "VI. Sonsuz Arzu Tahti",
			"desc_en": "Confront Archfiend Azrael at the Throne of Endless Desire and end the Crimson Eclipse.",
			"desc_tr": "Sonsuz Arzu Tahtinda Basiblis Azrael ile yuzles ve Kizil Tutulmayi sona erdir.",
			"target_kills": 0, "target_boss": "boss_azrael", "reward_xp": 1500, "reward_gold": 1500, "reward_item": "acc_crown_thorns",
		},
		# Side Quests
		"sq_01_crimson_roses": {
			"id": "sq_01_crimson_roses", "is_main": false, "next_quest": "",
			"title_en": "Side: Petals of Passion", "title_tr": "Yan: Tutku Yapraklari",
			"desc_en": "Defeat 6 Eclipse enemies anywhere to recover Crimson Roses and Elixirs.",
			"desc_tr": "Kizil Gulleri ve Iksirleri geri kazanmak icin 6 Tutulma dusmanini yen.",
			"target_kills": 6, "target_boss": "", "reward_xp": 220, "reward_gold": 250, "reward_item": "mat_crimson_rose",
		},
		"sq_02_forge_ore": {
			"id": "sq_02_forge_ore", "is_main": false, "next_quest": "",
			"title_en": "Side: Bloodstone Tempering", "title_tr": "Yan: Kan Tasi Dovme",
			"desc_en": "Defeat 10 enemies to gather Eclipse Bloodstone for weapon upgrades.",
			"desc_tr": "Silah gelistirmeleri icin 10 dusman yenerek Tutulma Kan Tasi topla.",
			"target_kills": 10, "target_boss": "", "reward_xp": 350, "reward_gold": 400, "reward_item": "mat_eclipse_ore",
		},
	}


func _init_dialogues() -> void:
	dialogues = {
		"kaelen": {
			"greeting_en": "\"My blade doesn't hesitate, and neither do I. Ready to paint Ashenspire crimson together, darling?\"",
			"greeting_tr": "\"Kilim tereddut etmez, ben de oyle. Kul Kulesini birlikte kizila boyamaya hazir misin canim?\"",
			"romance_1_en": "Kaelen leans close against the sanctum balcony, moonlight tracing her crimson hair. \"You're the only one whose pulse matches my blade's rhythm.\"",
			"romance_1_tr": "Kaelen mabedin balkonunda sana yaklasir, ay isigi kizil saclarinda parlar. \"Nabzi kilicimin ritmiyle uyusan tek kisi sensin.\"",
			"romance_2_en": "She gently rests her gloved hand over yours, a rare, tender smile softening her fierce gaze. \"When the Eclipse falls, stay by my side tonight.\"",
			"romance_2_tr": "Eldivenli elini senin elinin uzerine birakir, sert bakislarina nadir bir tebessum yayilir. \"Tutulma bittiginde bu gece yanimda kal.\"",
		},
		"seraphina": {
			"greeting_en": "\"Careful where you step in the dark... though I don't mind if you stumble right into me.\"",
			"greeting_tr": "\"Karanlikta adimlarina dikkat et... gerci dogruca kollarima dusersen itiraz etmem.\"",
			"romance_1_en": "Seraphina drapes her silk cloak near your shoulders, whispering softly. \"I've shadowed kings and assassins, yet you're the only mystery I want to keep.\"",
			"romance_1_tr": "Seraphina ipek pelerinini omzuna dogru yaklastirip fisildar. \"Krallari ve suikastcilari takip ettim ama saklamak istedigim tek sir sensin.\"",
			"romance_2_en": "Her amethyst eyes gleam playfully as she traces a finger along your collarbone. \"One more dance through the shadows—just the two of us.\"",
			"romance_2_tr": "Ametist gozleri cilveyle parlar, parmagini koprucuk kemigin boyunca gezdirir. \"Golgelerin arasinda bir dans daha—sadece ikimiz.\"",
		},
		"isolde": {
			"greeting_en": "\"Bow or stand beside me as an equal—both suit you rather well in this candlelight.\"",
			"greeting_tr": "\"Egil ya da yanimda esitim olarak dur—ikisi de bu mum isiginda sana cok yakisiyor.\"",
			"romance_1_en": "Arcane embers drift around Isolde's gown as she pours two chalices of velvet wine. \"An Empress rarely shares her sanctum. Consider yourself favored.\"",
			"romance_1_tr": "Isolde'nin elbisesi etrafinda buyulu kivilcimlar suzulurken iki kadeh kadife sarap doldurur. \"Bir Imparatorice mabedini nadiren paylasir. Kendini ayricalikli say.\"",
			"romance_2_en": "She steps close, warm starlight radiating from her fingertips as she holds your chin. \"Conquer the throne with me, and my heart is yours.\"",
			"romance_2_tr": "Yaklasir, parmak uclarindan sicak yildiz isigi yayilirken ceneni nazikce tutar. \"Tahti benimle fethet, kalbim senin olsun.\"",
		},
		"freya": {
			"greeting_en": "\"A warrior's armor is heavy, yet your presence makes every battle feel effortless.\"",
			"greeting_tr": "\"Bir savascinin zirhi agirdir ama senin varligin her savasi zahmetsiz kiliyor.\"",
			"romance_1_en": "Freya unclasps her scarred pauldron by the forge fire, her amber eyes blazing warmly. \"You fight with fearless passion. That is what drew me to you.\"",
			"romance_1_tr": "Freya ocak atesinin basinda zirhini gevsetir, kehribar gozleri sicaklikla parlar. \"Korkusuz bir tutkuyla savasiyorsun. Beni sana ceken de bu.\"",
			"romance_2_en": "She pulls you into a strong, breathless embrace beside the glowing embers. \"Promise we survive the citadel—I owe you a quiet night without steel.\"",
			"romance_2_tr": "Seni parlayan korlarin yaninda guclu, nefes kesici bir kucaklamaya ceker. \"Kaleden sag cikacagimiza soz ver—sana celiksiz, sakin bir gece borcluyum.\"",
		},
		"lilith": {
			"greeting_en": "\"The void hums whenever you're near~ Shall we choreograph a little chaos tonight?\"",
			"greeting_tr": "\"Ne zaman yaklasirsan bosluk sarki soyluyor~ Bu gece biraz kaos dansi yapalim mi?\"",
			"romance_1_en": "Lilith twirls effortlessly into your arms, her ribbons floating in cyan light. \"Everyone fears the abyss, yet you look at me like I'm a dream.\"",
			"romance_1_tr": "Lilith mavi isikta suzulen kurdeleleriyle zarifce kollarina doner. \"Herkes ucurumdan korkar ama sen bana bir ruya gibi bakiyorsun.\"",
			"romance_2_en": "She laughs softly, pressing her forehead against yours in the velvet dusk. \"My favorite stage will always be right beside you.\"",
			"romance_2_tr": "Yumusakca gulumser, kadife alacakaranlikta alnini alnina yaslar. \"En sevdigim sahne her zaman senin yanin olacak.\"",
		},
	}
