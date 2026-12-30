local SocketScaleCatalogSpec = {}

local function assertTrue(value, message)
  if value ~= true then
    error(message or "Expected true", 2)
  end
end

local function assertEqual(actual, expected, message)
  if actual ~= expected then
    error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
  end
end

local function assertNear(actual, expected, message)
  if math.abs(actual - expected) > 0.0001 then
    error(string.format("%s: expected %.7f, got %.7f", message or "Values differ", expected, actual), 2)
  end
end

function SocketScaleCatalogSpec.run(EggTiers, AnimalVariants, FormationMath, GameConfig)
  local tests = {}

  function tests.everyCatalogVariantFitsSocketAndUsesVisibleMeshHeight()
    local socketScale = GameConfig.Slots.SocketPetVisualScale
    local previousScale = 0.12 * GameConfig.Slots.VisualScale
    local widthLimit = FormationMath.getSocketWidthLimit(GameConfig.Slots)
    local overhangLimit = FormationMath.getSocketOverhangLimit(GameConfig.Slots)
    local neighborDistance = FormationMath.getMinimumNeighborDistance(GameConfig.Slots)
    local anchorY = 0.45 * GameConfig.Slots.VisualScale
    local expectedBottom = anchorY + GameConfig.Slots.SocketPetLift * GameConfig.Slots.VisualScale
    local petCount = 0
    local variantCount = 0

    for petId, definition in pairs(EggTiers.Pets) do
      if definition.MeshId and definition.Legacy ~= true then
        petCount += 1
        for _, variant in ipairs({ "Base", "Gold", "Diamond", "Rainbow" }) do
          local variantDefinition = AnimalVariants.get(petId, variant)
          if variantDefinition then
            variantCount += 1
            local label = petId .. ":" .. variant
            local size = variantDefinition.Size
            assertEqual(type(size), "table", label .. " size")
            local nativeMaximum = math.max(size[1], size[2], size[3])
            local importedScale = FormationMath.getImportedPetScale(nativeMaximum, definition.MinTier, socketScale)
            assertTrue(importedScale ~= nil, label .. " scale")
            local finalMaximum = nativeMaximum * importedScale
            assertNear(
              finalMaximum,
              FormationMath.getPetFinalMaximum(definition.MinTier, socketScale),
              label .. " maximum"
            )
            assertTrue(finalMaximum <= widthLimit, label .. " exceeds podium overhang width")
            local overhang = FormationMath.getSocketOverhang(finalMaximum, GameConfig.Slots)
            assertTrue(overhang ~= nil and overhang <= overhangLimit, label .. " exceeds per-side overhang")
            assertTrue(finalMaximum < neighborDistance, label .. " overlaps neighboring podium")
            local previousImportedScale =
              FormationMath.getImportedPetScale(nativeMaximum, definition.MinTier, previousScale)
            assertNear(
              finalMaximum,
              nativeMaximum * previousImportedScale * 6.818181818181818,
              label .. " socket scale increase"
            )

            local primaryHeight = size[2] * importedScale
            assertTrue(primaryHeight > 0 and primaryHeight <= finalMaximum + 0.0001, label .. " height")
            local offset = FormationMath.getPetCenterOffset(primaryHeight, GameConfig.Slots)
            assertTrue(offset ~= nil, label .. " offset")
            local bottom = anchorY + offset - primaryHeight / 2
            assertNear(bottom, expectedBottom, label .. " bottom")
          end
        end
      end
    end

    assertEqual(petCount, 42)
    assertEqual(variantCount, 167)
    assertNear(socketScale, 2.25)
    assertNear(widthLimit, 6.765)
    assertNear(overhangLimit, 1.1275)
    assertNear(neighborDistance, 7.694538191799162)
    assertNear(expectedBottom, 1.65)
    assertNear(GameConfig.Slots.PetVisualScale, 2.3375)
    assertNear(GameConfig.Slots.PetLift, 0.60)
  end

  function tests.hamsterChainKeepsDiamondNativeSizeAtEveryVariant()
    local diamond = AnimalVariants.get("Hamster", "Diamond")
    assertTrue(diamond ~= nil, "Hamster Diamond template")
    for _, variant in ipairs({ "Base", "Gold", "Diamond", "Rainbow" }) do
      local asset = AnimalVariants.get("Hamster", variant)
      assertTrue(asset ~= nil, "Hamster " .. variant)
      for axis = 1, 3 do
        assertNear(asset.Size[axis], diamond.Size[axis], "Hamster " .. variant .. " native axis")
      end
      local nativeMaximum = math.max(asset.Size[1], asset.Size[2], asset.Size[3])
      local importedScale = FormationMath.getImportedPetScale(
        nativeMaximum,
        EggTiers.Pets.Hamster.MinTier,
        GameConfig.Slots.SocketPetVisualScale
      )
      assertTrue(importedScale ~= nil, "Hamster " .. variant .. " imported scale")
      local finalMaximum = nativeMaximum * importedScale
      assertNear(
        finalMaximum,
        FormationMath.getPetFinalMaximum(EggTiers.Pets.Hamster.MinTier, GameConfig.Slots.SocketPetVisualScale),
        "Hamster " .. variant .. " final maximum"
      )
    end
  end

  return tests
end

return SocketScaleCatalogSpec
