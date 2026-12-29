local EggTiers = {
  Tiers = {
    [1] = {
      EggId = "BasicEgg",
      BaseHP = 240,
      LayerWeights = { 0.25, 0.35, 0.40 },
      LayerCoinReward = 40,
      LayerShardReward = 0,
      PetIds = { "Hamster", "Frog", "Owl", "Crab", "Goldfish" },
    },
    [2] = {
      EggId = "WaterEgg",
      BaseHP = 600,
      LayerWeights = { 0.20, 0.30, 0.50 },
      LayerCoinReward = 90,
      LayerShardReward = 1,
      PetIds = { "Koala", "Chicken", "Pigeon", "Snail", "Turtle" },
    },
    [3] = {
      EggId = "IceEgg",
      BaseHP = 1500,
      LayerWeights = { 0.20, 0.25, 0.25, 0.30 },
      LayerCoinReward = 180,
      LayerShardReward = 2,
      PetIds = { "Jellyfish", "Bat", "Cat", "Parrot", "Bunny" },
    },
    [4] = {
      EggId = "FireEgg",
      BaseHP = 3600,
      LayerWeights = { 0.15, 0.20, 0.25, 0.20, 0.20 },
      LayerCoinReward = 360,
      LayerShardReward = 4,
      PetIds = { "Ostrich", "Capybara", "GuineaPig", "Goat", "Wolf" },
    },
    [5] = {
      EggId = "MagmaEgg",
      BaseHP = 8000,
      LayerWeights = { 0.15, 0.20, 0.20, 0.20, 0.25 },
      LayerCoinReward = 750,
      LayerShardReward = 8,
      PetIds = { "Llama", "Dog", "Horse", "Pony", "Unicorn" },
    },
    [6] = {
      EggId = "HeartEgg",
      BaseHP = 16000,
      LayerWeights = { 0.12, 0.18, 0.20, 0.22, 0.28 },
      LayerCoinReward = 1500,
      LayerShardReward = 16,
      PetIds = { "Seal", "Cow", "Kangaroo", "Zebra", "Bull" },
    },
    [7] = {
      EggId = "StarEgg",
      BaseHP = 32000,
      LayerWeights = { 0.10, 0.16, 0.20, 0.24, 0.30 },
      LayerCoinReward = 3000,
      LayerShardReward = 32,
      PetIds = { "Crocodile", "Sphinx", "Kitsune", "Gorilla", "Lion" },
    },
    [8] = {
      EggId = "GalaxyEgg",
      BaseHP = 64000,
      LayerWeights = { 0.08, 0.14, 0.20, 0.26, 0.32 },
      LayerCoinReward = 6000,
      LayerShardReward = 64,
      PetIds = { "Giraffe", "PolarBear", "Bear", "Mammoth", "Whale", "Elephant", "Triceratops" },
    },
  },

  Eggs = {
    BasicEgg = {
      Id = "BasicEgg",
      Tier = 1,
      DisplayName = "Commun",
      Style = "Commun",
      Free = false,
      ModelName = "Oeuf_Commun",
      MeshId = "rbxassetid://73698679735087",
      TextureId = "rbxassetid://72214809550748",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
    WaterEgg = {
      Id = "WaterEgg",
      Tier = 2,
      DisplayName = "Rare",
      Style = "Rare",
      Free = false,
      ModelName = "Oeuf_Rare",
      MeshId = "rbxassetid://81102829400200",
      TextureId = "rbxassetid://111811475711276",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
    IceEgg = {
      Id = "IceEgg",
      Tier = 3,
      DisplayName = "Glace",
      Style = "Glace",
      Free = false,
      ModelName = "Oeuf_Glace",
      MeshId = "rbxassetid://96263780884503",
      TextureId = "rbxassetid://84178398369471",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
    FireEgg = {
      Id = "FireEgg",
      Tier = 4,
      DisplayName = "Epique",
      Style = "Epique",
      Free = false,
      ModelName = "Oeuf_Epique",
      MeshId = "rbxassetid://108172811148597",
      TextureId = "rbxassetid://83363892111996",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
    MagmaEgg = {
      Id = "MagmaEgg",
      Tier = 5,
      DisplayName = "Lave",
      Style = "Lave",
      Free = false,
      ModelName = "Oeuf_Lave",
      MeshId = "rbxassetid://106178745427951",
      TextureId = "rbxassetid://105625012352465",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
    HeartEgg = {
      Id = "HeartEgg",
      Tier = 6,
      DisplayName = "Legendaire",
      Style = "Legendaire",
      Free = false,
      ModelName = "Oeuf_Legendaire",
      MeshId = "rbxassetid://117902134351148",
      TextureId = "rbxassetid://101508288070761",
      ShellSize = { 2.5559518, 3.2999997, 2.5559518 },
    },
    StarEgg = {
      Id = "StarEgg",
      Tier = 7,
      DisplayName = "Mythique",
      Style = "Mythique",
      Free = false,
      ModelName = "Oeuf_Mythique",
      MeshId = "rbxassetid://128538734094841",
      TextureId = "rbxassetid://110941875621754",
      ShellSize = { 2.5559518, 3.2999997, 2.5559518 },
    },
    GalaxyEgg = {
      Id = "GalaxyEgg",
      Tier = 8,
      DisplayName = "Galaxie",
      Style = "Galaxie",
      Free = false,
      ModelName = "Oeuf_Galaxie",
      MeshId = "rbxassetid://89281756813895",
      TextureId = "rbxassetid://124760326483215",
      ShellSize = { 2.5559523, 3.2999997, 2.5559518 },
    },
  },

  LegacyEggIds = {
    CommonEgg = "BasicEgg",
    RareEgg = "WaterEgg",
    EpicEgg = "IceEgg",
    LegendaryEgg = "FireEgg",
    MythicEgg = "MagmaEgg",
  },

  Pets = {
    Hamster = {
      DisplayName = "Hamster",
      Element = "Neutral",
      BaseDPS = 1.8,
      AttackInterval = 0.65,
      MinTier = 1,
      Size = { 1.3542255, 2.1219053, 1.2328722 },
      MeshId = "rbxassetid://72299473576219",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      ProceduralVariants = { Base = true, Gold = true, Rainbow = true },
      SpecialColorMap = "rbxassetid://110587781490620",
      SpecialRoughnessMap = "rbxassetid://80876986843571",
      SpecialTexturePack = "rbxassetid://137215195885179",
    },
    Frog = {
      DisplayName = "Frog",
      Element = "Volt",
      BaseDPS = 1.9,
      AttackInterval = 0.65,
      MinTier = 1,
      Size = { 1.4270767, 1.7839555, 1.7243762 },
      MeshId = "rbxassetid://94214150374856",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://114421698238467",
      BaseRoughnessMap = "rbxassetid://94475668687685",
      BaseTexturePack = "rbxassetid://102351638027869",
      SpecialColorMap = "rbxassetid://71022935383774",
      SpecialRoughnessMap = "rbxassetid://94475668687685",
      SpecialTexturePack = "rbxassetid://120037177557458",
    },
    Owl = {
      DisplayName = "Owl",
      Element = "Volt",
      BaseDPS = 2.0,
      AttackInterval = 0.65,
      MinTier = 1,
      Size = { 1.728426, 2.7680607, 1.6242106 },
      MeshId = "rbxassetid://100987370844696",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://73633942007688",
      BaseRoughnessMap = "rbxassetid://139264194168732",
      BaseTexturePack = "rbxassetid://98186474588822",
      SpecialColorMap = "rbxassetid://71983610815739",
      SpecialRoughnessMap = "rbxassetid://139264194168732",
      SpecialTexturePack = "rbxassetid://134450999976399",
    },
    Crab = {
      DisplayName = "Crab",
      Element = "Neutral",
      BaseDPS = 2.1,
      AttackInterval = 0.65,
      MinTier = 1,
      Size = { 2.9271393, 1.3561797, 2.5331836 },
      MeshId = "rbxassetid://81995017315328",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      ProceduralVariants = { Base = true, Gold = true, Rainbow = true },
      SpecialColorMap = "rbxassetid://88642286571140",
      SpecialRoughnessMap = "rbxassetid://140494965225711",
      SpecialTexturePack = "rbxassetid://100850582578761",
    },
    Goldfish = {
      DisplayName = "Goldfish",
      Element = "Cryo",
      BaseDPS = 2.2,
      AttackInterval = 0.65,
      MinTier = 1,
      Size = { 2.0359275, 2.0407372, 2.6279056 },
      MeshId = "rbxassetid://98239661356747",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://135807535853465",
      BaseRoughnessMap = "rbxassetid://101498821271959",
      BaseTexturePack = "rbxassetid://131204036277131",
      SpecialColorMap = "rbxassetid://104090880185737",
      SpecialRoughnessMap = "rbxassetid://101498821271959",
      SpecialTexturePack = "rbxassetid://79489365513322",
    },
    Koala = {
      DisplayName = "Koala",
      Element = "Neutral",
      BaseDPS = 3.6,
      AttackInterval = 0.70,
      MinTier = 2,
      Size = { 1.8422098, 3.1284242, 2.3314617 },
      MeshId = "rbxassetid://111923109936843",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://110515580399641",
      BaseRoughnessMap = "rbxassetid://86945885338950",
      BaseTexturePack = "rbxassetid://101975827769320",
      SpecialColorMap = "rbxassetid://92126425423985",
      SpecialRoughnessMap = "rbxassetid://86945885338950",
      SpecialTexturePack = "rbxassetid://108196284280148",
    },
    Chicken = {
      DisplayName = "Chicken",
      Element = "Volt",
      BaseDPS = 3.8,
      AttackInterval = 0.70,
      MinTier = 2,
      Size = { 1.8621842, 2.656269, 2.736885 },
      MeshId = "rbxassetid://97508868210170",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://132906624951225",
      BaseRoughnessMap = "rbxassetid://79352252098262",
      BaseTexturePack = "rbxassetid://135998981120614",
      SpecialColorMap = "rbxassetid://79329413673334",
      SpecialRoughnessMap = "rbxassetid://79352252098262",
      SpecialTexturePack = "rbxassetid://122610131060586",
    },
    Pigeon = {
      DisplayName = "Pigeon",
      Element = "Volt",
      BaseDPS = 4.0,
      AttackInterval = 0.70,
      MinTier = 2,
      Size = { 1.4929478, 2.4268188, 3.7786195 },
      MeshId = "rbxassetid://95770918065023",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://76023900511988",
      BaseRoughnessMap = "rbxassetid://129473472799526",
      BaseTexturePack = "rbxassetid://98218925298805",
      SpecialColorMap = "rbxassetid://119315259974124",
      SpecialRoughnessMap = "rbxassetid://129473472799526",
      SpecialTexturePack = "rbxassetid://90202583819570",
    },
    Snail = {
      DisplayName = "Snail",
      Element = "Neutral",
      BaseDPS = 4.2,
      AttackInterval = 0.70,
      MinTier = 2,
      Size = { 1.4228425, 2.832407, 4.0089555 },
      MeshId = "rbxassetid://106913412476241",
      Variants = { Base = true, Gold = true, Diamond = true },
      BaseColorMap = "rbxassetid://131419706420619",
      BaseRoughnessMap = "rbxassetid://71471013971240",
      BaseTexturePack = "rbxassetid://114019101550811",
      SpecialColorMap = "rbxassetid://117254498345180",
      SpecialRoughnessMap = "rbxassetid://71471013971240",
      SpecialTexturePack = "rbxassetid://112174199514744",
    },
    Turtle = {
      DisplayName = "Turtle",
      Element = "Neutral",
      BaseDPS = 4.4,
      AttackInterval = 0.70,
      MinTier = 2,
      Size = { 2.1869545, 2.3131566, 3.3510535 },
      MeshId = "rbxassetid://140272352214968",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://104726855429070",
      BaseRoughnessMap = "rbxassetid://107101340677153",
      BaseTexturePack = "rbxassetid://74121829907666",
      SpecialColorMap = "rbxassetid://82153191616014",
      SpecialRoughnessMap = "rbxassetid://107101340677153",
      SpecialTexturePack = "rbxassetid://113636639325786",
    },
    Jellyfish = {
      DisplayName = "Jellyfish",
      Element = "Cryo",
      BaseDPS = 6.3,
      AttackInterval = 0.75,
      MinTier = 3,
      Size = { 1.871402, 5.07232, 1.959202 },
      MeshId = "rbxassetid://138878363509728",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://80409865831559",
      BaseRoughnessMap = "rbxassetid://120830285966901",
      BaseTexturePack = "rbxassetid://81030453170570",
      SpecialColorMap = "rbxassetid://117595339381592",
      SpecialRoughnessMap = "rbxassetid://120830285966901",
      SpecialTexturePack = "rbxassetid://72610154467031",
    },
    Bat = {
      DisplayName = "Bat",
      Element = "Void",
      BaseDPS = 6.7,
      AttackInterval = 0.75,
      MinTier = 3,
      Size = { 4.746448, 3.2328656, 1.2181541 },
      MeshId = "rbxassetid://73339515718122",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://83367745138611",
      BaseRoughnessMap = "rbxassetid://132183809804586",
      BaseTexturePack = "rbxassetid://97273035765948",
      SpecialColorMap = "rbxassetid://73885696517780",
      SpecialRoughnessMap = "rbxassetid://132183809804586",
      SpecialTexturePack = "rbxassetid://135594103179653",
    },
    Cat = {
      DisplayName = "Cat",
      Element = "Neutral",
      BaseDPS = 7.0,
      AttackInterval = 0.75,
      MinTier = 3,
      Size = { 1.4339962, 3.1891391, 4.195216 },
      MeshId = "rbxassetid://119337857560196",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://134174883892558",
      BaseRoughnessMap = "rbxassetid://101980490094687",
      BaseTexturePack = "rbxassetid://108259584233610",
      SpecialColorMap = "rbxassetid://80131576434254",
      SpecialRoughnessMap = "rbxassetid://101980490094687",
      SpecialTexturePack = "rbxassetid://111590710910749",
    },
    Parrot = {
      DisplayName = "Parrot",
      Element = "Volt",
      BaseDPS = 7.4,
      AttackInterval = 0.75,
      MinTier = 3,
      Size = { 1.7490716, 2.7831633, 4.3400335 },
      MeshId = "rbxassetid://131931559974686",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://124199404507917",
      BaseRoughnessMap = "rbxassetid://111854506468284",
      BaseTexturePack = "rbxassetid://95551539458811",
      SpecialColorMap = "rbxassetid://105703082126174",
      SpecialRoughnessMap = "rbxassetid://111854506468284",
      SpecialTexturePack = "rbxassetid://137060772607453",
    },
    Bunny = {
      DisplayName = "Bunny",
      Element = "Neutral",
      BaseDPS = 7.7,
      AttackInterval = 0.75,
      MinTier = 3,
      Size = { 1.7485346, 3.8763392, 3.1504364 },
      MeshId = "rbxassetid://106415803335678",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://78318845086417",
      BaseRoughnessMap = "rbxassetid://137847586462554",
      BaseTexturePack = "rbxassetid://77711636120122",
      SpecialColorMap = "rbxassetid://114834382466218",
      SpecialRoughnessMap = "rbxassetid://137847586462554",
      SpecialTexturePack = "rbxassetid://128150080688329",
    },
    Ostrich = {
      DisplayName = "Ostrich",
      Element = "Volt",
      BaseDPS = 10.8,
      AttackInterval = 0.85,
      MinTier = 4,
      Size = { 1.7952302, 4.5694613, 3.406859 },
      MeshId = "rbxassetid://104956992097619",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://90380248657097",
      BaseRoughnessMap = "rbxassetid://81735912203661",
      BaseTexturePack = "rbxassetid://75877668073767",
      SpecialColorMap = "rbxassetid://86113173106904",
      SpecialRoughnessMap = "rbxassetid://81735912203661",
      SpecialTexturePack = "rbxassetid://114901950996041",
    },
    Capybara = {
      DisplayName = "Capybara",
      Element = "Neutral",
      BaseDPS = 11.4,
      AttackInterval = 0.85,
      MinTier = 4,
      Size = { 2.0686224, 3.5655773, 3.9418511 },
      MeshId = "rbxassetid://120589794500982",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://93219049099865",
      BaseRoughnessMap = "rbxassetid://76525219737395",
      BaseTexturePack = "rbxassetid://118387703416081",
      SpecialColorMap = "rbxassetid://71438405804817",
      SpecialRoughnessMap = "rbxassetid://76525219737395",
      SpecialTexturePack = "rbxassetid://135166253393883",
    },
    GuineaPig = {
      DisplayName = "GuineaPig",
      Element = "Neutral",
      BaseDPS = 12.0,
      AttackInterval = 0.85,
      MinTier = 4,
      Size = { 2.4660068, 3.199848, 3.743799 },
      MeshId = "rbxassetid://79015785646312",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://82835438662728",
      BaseRoughnessMap = "rbxassetid://125921789751067",
      BaseTexturePack = "rbxassetid://125155832718896",
      SpecialColorMap = "rbxassetid://89009010959633",
      SpecialRoughnessMap = "rbxassetid://125921789751067",
      SpecialTexturePack = "rbxassetid://91334180941230",
    },
    Goat = {
      DisplayName = "Goat",
      Element = "Neutral",
      BaseDPS = 12.6,
      AttackInterval = 0.85,
      MinTier = 4,
      Size = { 1.8155332, 4.021944, 5.4370933 },
      MeshId = "rbxassetid://133145756727740",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://134848268276238",
      BaseRoughnessMap = "rbxassetid://109865575302564",
      BaseTexturePack = "rbxassetid://124673030079546",
      SpecialColorMap = "rbxassetid://109698508883365",
      SpecialRoughnessMap = "rbxassetid://109865575302564",
      SpecialTexturePack = "rbxassetid://127979356941867",
    },
    Wolf = {
      DisplayName = "Wolf",
      Element = "Void",
      BaseDPS = 13.2,
      AttackInterval = 0.85,
      MinTier = 4,
      Size = { 1.9838521, 3.96015, 5.785483 },
      MeshId = "rbxassetid://104468597915870",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://123184817129773",
      BaseRoughnessMap = "rbxassetid://132201082400174",
      BaseTexturePack = "rbxassetid://129301799150586",
      SpecialColorMap = "rbxassetid://127262755629932",
      SpecialRoughnessMap = "rbxassetid://132201082400174",
      SpecialTexturePack = "rbxassetid://111968694055969",
    },
    Llama = {
      DisplayName = "Llama",
      Element = "Neutral",
      BaseDPS = 18.0,
      AttackInterval = 0.95,
      MinTier = 5,
      Size = { 1.7773596, 5.446876, 5.285385 },
      MeshId = "rbxassetid://99160916647868",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://115853396104487",
      BaseRoughnessMap = "rbxassetid://116759860605880",
      BaseTexturePack = "rbxassetid://121524999208373",
      SpecialColorMap = "rbxassetid://113439983312558",
      SpecialRoughnessMap = "rbxassetid://116759860605880",
      SpecialTexturePack = "rbxassetid://113277850367595",
    },
    Dog = {
      DisplayName = "Dog",
      Element = "Neutral",
      BaseDPS = 19.0,
      AttackInterval = 0.95,
      MinTier = 5,
      Size = { 2.8564894, 4.203905, 5.6119385 },
      MeshId = "rbxassetid://122811566873586",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://79165646779285",
      BaseRoughnessMap = "rbxassetid://133825337567701",
      BaseTexturePack = "rbxassetid://108373571160122",
      SpecialColorMap = "rbxassetid://77823857967276",
      SpecialRoughnessMap = "rbxassetid://133825337567701",
      SpecialTexturePack = "rbxassetid://88028806783232",
    },
    Horse = {
      DisplayName = "Horse",
      Element = "Volt",
      BaseDPS = 20.0,
      AttackInterval = 0.95,
      MinTier = 5,
      Size = { 2.2038658, 5.2187176, 6.492911 },
      MeshId = "rbxassetid://85294194076276",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://102547605938786",
      BaseRoughnessMap = "rbxassetid://115805204975489",
      BaseTexturePack = "rbxassetid://92446597004404",
      SpecialColorMap = "rbxassetid://119223896710190",
      SpecialRoughnessMap = "rbxassetid://115805204975489",
      SpecialTexturePack = "rbxassetid://118631820456097",
    },
    Pony = {
      DisplayName = "Pony",
      Element = "Volt",
      BaseDPS = 21.0,
      AttackInterval = 0.95,
      MinTier = 5,
      Size = { 2.233337, 5.323456, 6.9311633 },
      MeshId = "rbxassetid://136888885074369",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://137778171997998",
      BaseRoughnessMap = "rbxassetid://123229797166070",
      BaseTexturePack = "rbxassetid://130499399521676",
      SpecialColorMap = "rbxassetid://88934196880667",
      SpecialRoughnessMap = "rbxassetid://123229797166070",
      SpecialTexturePack = "rbxassetid://104213139595715",
    },
    Unicorn = {
      DisplayName = "Unicorn",
      Element = "Void",
      BaseDPS = 22.0,
      AttackInterval = 0.95,
      MinTier = 5,
      Size = { 2.2545805, 5.901594, 6.8041024 },
      MeshId = "rbxassetid://120414945150995",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://117079477640808",
      BaseRoughnessMap = "rbxassetid://75938142840013",
      BaseTexturePack = "rbxassetid://98217134699587",
      SpecialColorMap = "rbxassetid://100219584949327",
      SpecialRoughnessMap = "rbxassetid://75938142840013",
      SpecialTexturePack = "rbxassetid://93197022253440",
    },
    Seal = {
      DisplayName = "Seal",
      Element = "Cryo",
      BaseDPS = 28.8,
      AttackInterval = 1.05,
      MinTier = 6,
      Size = { 3.947227, 2.8946795, 8.815202 },
      MeshId = "rbxassetid://85823317906905",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://125516394520657",
      BaseRoughnessMap = "rbxassetid://111992475379081",
      BaseTexturePack = "rbxassetid://80719410237469",
      SpecialColorMap = "rbxassetid://72009544533090",
      SpecialRoughnessMap = "rbxassetid://111992475379081",
      SpecialTexturePack = "rbxassetid://117154869820088",
    },
    Cow = {
      DisplayName = "Cow",
      Element = "Neutral",
      BaseDPS = 30.4,
      AttackInterval = 1.05,
      MinTier = 6,
      Size = { 2.8995657, 5.178195, 6.836143 },
      MeshId = "rbxassetid://127377186780289",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://121746143270260",
      BaseRoughnessMap = "rbxassetid://74622151336558",
      BaseTexturePack = "rbxassetid://137184147732453",
      SpecialColorMap = "rbxassetid://73511080059732",
      SpecialRoughnessMap = "rbxassetid://74622151336558",
      SpecialTexturePack = "rbxassetid://80120511998654",
    },
    Kangaroo = {
      DisplayName = "Kangaroo",
      Element = "Volt",
      BaseDPS = 32.0,
      AttackInterval = 1.05,
      MinTier = 6,
      Size = { 3.3910568, 5.7366924, 5.552371 },
      MeshId = "rbxassetid://124095074073021",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://75560453138923",
      BaseRoughnessMap = "rbxassetid://96286988442595",
      BaseTexturePack = "rbxassetid://102450577647337",
      SpecialColorMap = "rbxassetid://132799455492775",
      SpecialRoughnessMap = "rbxassetid://96286988442595",
      SpecialTexturePack = "rbxassetid://73440797736674",
    },
    Zebra = {
      DisplayName = "Zebra",
      Element = "Volt",
      BaseDPS = 33.6,
      AttackInterval = 1.05,
      MinTier = 6,
      Size = { 2.435346, 6.5315685, 7.3496113 },
      MeshId = "rbxassetid://88321517560745",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://129931654726571",
      BaseRoughnessMap = "rbxassetid://105331224042790",
      BaseTexturePack = "rbxassetid://140175295712120",
      SpecialColorMap = "rbxassetid://116508042886867",
      SpecialRoughnessMap = "rbxassetid://105331224042790",
      SpecialTexturePack = "rbxassetid://92415225302858",
    },
    Bull = {
      DisplayName = "Bull",
      Element = "Pyro",
      BaseDPS = 35.2,
      AttackInterval = 1.05,
      MinTier = 6,
      Size = { 2.991727, 5.7466893, 8.276974 },
      MeshId = "rbxassetid://80183696963779",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://119452042146187",
      BaseRoughnessMap = "rbxassetid://137703512837295",
      BaseTexturePack = "rbxassetid://70905588746172",
      SpecialColorMap = "rbxassetid://106883784587187",
      SpecialRoughnessMap = "rbxassetid://137703512837295",
      SpecialTexturePack = "rbxassetid://89708522223654",
    },
    Crocodile = {
      DisplayName = "Crocodile",
      Element = "Pyro",
      BaseDPS = 45.0,
      AttackInterval = 1.20,
      MinTier = 7,
      Size = { 3.5380933, 3.2826028, 13.12438 },
      MeshId = "rbxassetid://137477629449521",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://76770519032102",
      BaseRoughnessMap = "rbxassetid://89706004692809",
      BaseTexturePack = "rbxassetid://134701883777855",
      SpecialColorMap = "rbxassetid://89591258003264",
      SpecialRoughnessMap = "rbxassetid://89706004692809",
      SpecialTexturePack = "rbxassetid://80185509149246",
    },
    Sphinx = {
      DisplayName = "Sphinx",
      Element = "Void",
      BaseDPS = 47.5,
      AttackInterval = 1.20,
      MinTier = 7,
      Size = { 3.4017189, 5.450374, 9.166338 },
      MeshId = "rbxassetid://121942024406139",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://128262703436614",
      BaseRoughnessMap = "rbxassetid://91485451390153",
      BaseTexturePack = "rbxassetid://81482596091755",
      SpecialColorMap = "rbxassetid://82357587307446",
      SpecialRoughnessMap = "rbxassetid://91485451390153",
      SpecialTexturePack = "rbxassetid://85255193643012",
    },
    Kitsune = {
      DisplayName = "Kitsune",
      Element = "Pyro",
      BaseDPS = 50.0,
      AttackInterval = 1.20,
      MinTier = 7,
      Size = { 5.797324, 5.3691382, 8.897242 },
      MeshId = "rbxassetid://86670905334583",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://114158721950230",
      BaseRoughnessMap = "rbxassetid://81753370034849",
      BaseTexturePack = "rbxassetid://108996502335487",
      SpecialColorMap = "rbxassetid://122745222235976",
      SpecialRoughnessMap = "rbxassetid://81753370034849",
      SpecialTexturePack = "rbxassetid://125746722351063",
    },
    Gorilla = {
      DisplayName = "Gorilla",
      Element = "Pyro",
      BaseDPS = 52.5,
      AttackInterval = 1.20,
      MinTier = 7,
      Size = { 5.328172, 7.0799556, 8.107555 },
      MeshId = "rbxassetid://119224904366669",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://116210730589350",
      BaseRoughnessMap = "rbxassetid://129847612222691",
      BaseTexturePack = "rbxassetid://87337744411432",
      SpecialColorMap = "rbxassetid://84367882733444",
      SpecialRoughnessMap = "rbxassetid://129847612222691",
      SpecialTexturePack = "rbxassetid://131659411980327",
    },
    Lion = {
      DisplayName = "Lion",
      Element = "Pyro",
      BaseDPS = 55.0,
      AttackInterval = 1.20,
      MinTier = 7,
      Size = { 4.9861226, 6.193378, 10.16805 },
      MeshId = "rbxassetid://136194384309901",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://96218641047622",
      BaseRoughnessMap = "rbxassetid://105744788054332",
      BaseTexturePack = "rbxassetid://130807575476472",
      SpecialColorMap = "rbxassetid://86986616971778",
      SpecialRoughnessMap = "rbxassetid://105744788054332",
      SpecialTexturePack = "rbxassetid://135592678110342",
    },
    Giraffe = {
      DisplayName = "Giraffe",
      Element = "Neutral",
      BaseDPS = 72.0,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 4.3233304, 13.095866, 5.7126637 },
      MeshId = "rbxassetid://71517680976963",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://112199754969782",
      BaseRoughnessMap = "rbxassetid://112768197798141",
      BaseTexturePack = "rbxassetid://75955858903677",
      SpecialColorMap = "rbxassetid://76578999013514",
      SpecialRoughnessMap = "rbxassetid://112768197798141",
      SpecialTexturePack = "rbxassetid://80646291292199",
    },
    PolarBear = {
      DisplayName = "PolarBear",
      Element = "Cryo",
      BaseDPS = 74.7,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 5.430046, 7.2406664, 9.230769 },
      MeshId = "rbxassetid://84568708144092",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://93772053353017",
      BaseRoughnessMap = "rbxassetid://131714789317474",
      BaseTexturePack = "rbxassetid://139229120291684",
      SpecialColorMap = "rbxassetid://90490765539893",
      SpecialRoughnessMap = "rbxassetid://131714789317474",
      SpecialTexturePack = "rbxassetid://126101877133565",
    },
    Bear = {
      DisplayName = "Bear",
      Element = "Neutral",
      BaseDPS = 77.3,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 5.462195, 7.28354, 9.285426 },
      MeshId = "rbxassetid://111769212941363",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://97361476979656",
      BaseRoughnessMap = "rbxassetid://130528076846240",
      BaseTexturePack = "rbxassetid://80148744472919",
      SpecialColorMap = "rbxassetid://115260966438731",
      SpecialRoughnessMap = "rbxassetid://130528076846240",
      SpecialTexturePack = "rbxassetid://136885280234817",
    },
    Mammoth = {
      DisplayName = "Mammoth",
      Element = "Cryo",
      BaseDPS = 80.0,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 7.1149306, 7.294623, 10.8481245 },
      MeshId = "rbxassetid://117580763673677",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://77721355152600",
      BaseRoughnessMap = "rbxassetid://87753131479072",
      BaseTexturePack = "rbxassetid://139307579603529",
      SpecialColorMap = "rbxassetid://74744663971351",
      SpecialRoughnessMap = "rbxassetid://87753131479072",
      SpecialTexturePack = "rbxassetid://78980757098502",
    },
    Whale = {
      DisplayName = "Whale",
      Element = "Cryo",
      BaseDPS = 82.7,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 7.800802, 6.711714, 12.094498 },
      MeshId = "rbxassetid://126830485951528",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://103220591413075",
      BaseRoughnessMap = "rbxassetid://80221110374961",
      BaseTexturePack = "rbxassetid://75812819740147",
      SpecialColorMap = "rbxassetid://104167191946825",
      SpecialRoughnessMap = "rbxassetid://80221110374961",
      SpecialTexturePack = "rbxassetid://72465607077153",
    },
    Elephant = {
      DisplayName = "Elephant",
      Element = "Neutral",
      BaseDPS = 85.3,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 8.093517, 7.047903, 11.634096 },
      MeshId = "rbxassetid://89368736945825",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://103147593986317",
      BaseRoughnessMap = "rbxassetid://118197584026125",
      BaseTexturePack = "rbxassetid://104505831502591",
      SpecialColorMap = "rbxassetid://120999746590553",
      SpecialRoughnessMap = "rbxassetid://118197584026125",
      SpecialTexturePack = "rbxassetid://76759771037734",
    },
    Triceratops = {
      DisplayName = "Triceratops",
      Element = "Pyro",
      BaseDPS = 88.0,
      AttackInterval = 1.35,
      MinTier = 8,
      Size = { 7.729202, 8.618572, 14.107196 },
      MeshId = "rbxassetid://78353266030554",
      Variants = { Base = true, Gold = true, Diamond = true, Rainbow = true },
      BaseColorMap = "rbxassetid://131763679284372",
      BaseRoughnessMap = "rbxassetid://138716631976514",
      BaseTexturePack = "rbxassetid://74169922262611",
      SpecialColorMap = "rbxassetid://139063492755378",
      SpecialRoughnessMap = "rbxassetid://138716631976514",
      SpecialTexturePack = "rbxassetid://133610467268846",
    },
    StarterPup = {
      DisplayName = "Starter Pup",
      Element = "Neutral",
      BaseDPS = 2,
      AttackInterval = 1.0,
      MinTier = 1,
      Legacy = true,
    },
    EmberPup = {
      DisplayName = "Ember Pup",
      Element = "Pyro",
      BaseDPS = 3,
      AttackInterval = 0.9,
      MinTier = 1,
      Legacy = true,
    },
    FrostPup = {
      DisplayName = "Frost Pup",
      Element = "Cryo",
      BaseDPS = 3,
      AttackInterval = 1.1,
      MinTier = 1,
      Legacy = true,
    },
    VoltPup = {
      DisplayName = "Volt Pup",
      Element = "Volt",
      BaseDPS = 3,
      AttackInterval = 0.75,
      MinTier = 1,
      Legacy = true,
    },
    ShellGuard = {
      DisplayName = "Shell Guard",
      Element = "Neutral",
      BaseDPS = 6,
      AttackInterval = 1.4,
      MinTier = 2,
      Legacy = true,
    },
    StormFox = {
      DisplayName = "Storm Fox",
      Element = "Volt",
      BaseDPS = 10,
      AttackInterval = 0.65,
      MinTier = 3,
      Legacy = true,
    },
    ObsidianTortoise = {
      DisplayName = "Obsidian Tortoise",
      Element = "Void",
      BaseDPS = 16,
      AttackInterval = 1.5,
      MinTier = 4,
      Legacy = true,
    },
    CrownPup = {
      DisplayName = "Crown Pup",
      Element = "Neutral",
      BaseDPS = 8,
      AttackInterval = 1.0,
      MinTier = 1,
      Legacy = true,
    },
    VoidPup = {
      DisplayName = "Void Pup",
      Element = "Void",
      BaseDPS = 12,
      AttackInterval = 0.9,
      MinTier = 1,
      Legacy = true,
    },
    AstralDragon = {
      DisplayName = "Astral Dragon",
      Element = "Pyro",
      BaseDPS = 28,
      AttackInterval = 0.8,
      MinTier = 4,
      Legacy = true,
    },
    ColossusWhelp = {
      DisplayName = "Colossus Whelp",
      Element = "Void",
      BaseDPS = 50,
      AttackInterval = 1.0,
      MinTier = 5,
      Legacy = true,
    },
  },

  Rarities = {
    { Id = "Common", Weight = 60 },
    { Id = "Rare", Weight = 25 },
    { Id = "Epic", Weight = 10 },
    { Id = "Legendary", Weight = 4 },
    { Id = "Mythic", Weight = 0.9 },
    { Id = "Godly", Weight = 0.1 },
  },
  VariantOrder = { "Base", "Gold", "Diamond", "Rainbow" },
  LegacyVariantIds = { Normal = "Base", Shiny = "Gold", Void = "Diamond" },
}

function EggTiers.getTier(tier)
  return assert(EggTiers.Tiers[tier], "Unknown egg tier: " .. tostring(tier))
end

function EggTiers.getEgg(eggId)
  return EggTiers.Eggs[eggId]
end

function EggTiers.getPet(petId)
  return assert(EggTiers.Pets[petId], "Unknown pet: " .. tostring(petId))
end

function EggTiers.getRarity(rarityId)
  for _, rarity in ipairs(EggTiers.Rarities) do
    if rarity.Id == rarityId then
      return rarity
    end
  end
  return nil
end

function EggTiers.getRarityRank(rarityId)
  for index, rarity in ipairs(EggTiers.Rarities) do
    if rarity.Id == rarityId then
      return index
    end
  end
  return 0
end

local function isVariantAvailable(definition, variant)
  return type(definition.Variants) ~= "table" or definition.Variants[variant] == true
end

function EggTiers.normalizeVariant(petId, variant)
  local definition = EggTiers.Pets[petId]
  if not definition then
    return nil
  end
  local requested = EggTiers.LegacyVariantIds[variant] or variant or "Base"
  local requestedIndex = 0
  for index, candidate in ipairs(EggTiers.VariantOrder) do
    if candidate == requested then
      requestedIndex = index
      break
    end
  end
  if requestedIndex == 0 then
    requested = "Base"
    requestedIndex = 1
  end
  local fallback = nil
  for index = 1, requestedIndex do
    local candidate = EggTiers.VariantOrder[index]
    if isVariantAvailable(definition, candidate) then
      fallback = candidate
    end
  end
  if fallback then
    return fallback
  end
  for _, candidate in ipairs(EggTiers.VariantOrder) do
    if isVariantAvailable(definition, candidate) then
      return candidate
    end
  end
  return nil
end

function EggTiers.getNextVariant(petId, variant)
  local definition = EggTiers.Pets[petId]
  local current = EggTiers.normalizeVariant(petId, variant)
  if not definition or not current then
    return nil
  end
  local foundCurrent = false
  for _, candidate in ipairs(EggTiers.VariantOrder) do
    if foundCurrent and isVariantAvailable(definition, candidate) then
      return candidate
    end
    if candidate == current then
      foundCurrent = true
    end
  end
  return nil
end

local function migratePetVariant(pet)
  if type(pet) ~= "table" or type(pet.petId) ~= "string" then
    return
  end
  local variant = EggTiers.normalizeVariant(pet.petId, pet.variant)
  if variant then
    pet.variant = variant
  end
end

function EggTiers.migratePetVariants(data)
  if type(data) ~= "table" then
    return data
  end
  if type(data.pets) == "table" then
    for _, pet in ipairs(data.pets) do
      migratePetVariant(pet)
    end
  end
  if type(data.pendingRewards) == "table" then
    for _, reward in ipairs(data.pendingRewards) do
      migratePetVariant(reward)
    end
  end
  return data
end

function EggTiers.migrateEggId(eggId)
  return EggTiers.LegacyEggIds[eggId] or eggId
end

function EggTiers.migrateSaveData(data, fallbackEggId)
  if type(data) ~= "table" then
    return data
  end
  if type(data.eggs) == "table" then
    for legacyId, currentId in pairs(EggTiers.LegacyEggIds) do
      local legacyValue = data.eggs[legacyId]
      if legacyValue ~= nil then
        local legacyCount = math.max(0, tonumber(legacyValue) or 0)
        data.eggs[currentId] = math.max(0, tonumber(data.eggs[currentId]) or 0) + legacyCount
        data.eggs[legacyId] = nil
      end
    end
    for eggId, count in pairs(data.eggs) do
      if EggTiers.Eggs[eggId] then
        data.eggs[eggId] = math.max(0, tonumber(count) or 0)
      end
    end
  end
  data.submittedEggId = EggTiers.migrateEggId(data.submittedEggId)
  if not EggTiers.getEgg(data.submittedEggId) then
    data.submittedEggId = fallbackEggId
  end
  return data
end

return EggTiers
