local RemoteSchemasSpec = {}

local function assertTrue(value, message)
  if value ~= true then
    error(message or "Expected true", 2)
  end
end

local function assertFalse(value, message)
  if value ~= false then
    error(message or "Expected false", 2)
  end
end

local function assertEqual(actual, expected, message)
  if actual ~= expected then
    error((message or "Values differ") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
  end
end

local function assertContains(errs, expected)
  local message = table.concat(errs, "\n")
  assertTrue(string.find(message, expected, 1, true) ~= nil, "Missing error: " .. expected .. "\n" .. message)
end

local function normalizeSet(value)
  local result = {}
  for key, child in pairs(value or {}) do
    if type(key) == "number" then
      result[child] = true
    else
      result[key] = child
    end
  end
  return result
end

local function assertSet(actual, expected, label)
  local actualSet = normalizeSet(actual)
  local expectedSet = normalizeSet(expected)
  local actualCount = 0
  local expectedCount = 0
  for name in pairs(actualSet) do
    actualCount += 1
    assertTrue(expectedSet[name] == true, label .. ": undocumented " .. tostring(name))
  end
  for name in pairs(expectedSet) do
    expectedCount += 1
    assertTrue(actualSet[name] == true, label .. ": missing " .. tostring(name))
  end
  assertEqual(actualCount, expectedCount, label .. " count")
end

local function definitionsByName(RemoteSchemas)
  local result = {}
  for _, definition in ipairs(RemoteSchemas.Definitions) do
    assertTrue(result[definition.Name] == nil, "Duplicate remote " .. definition.Name)
    result[definition.Name] = definition
  end
  return result
end

local function namesForDirection(RemoteSchemas, direction)
  local result = {}
  for _, definition in ipairs(RemoteSchemas.Definitions) do
    if definition.Direction == direction then
      result[definition.Name] = true
    end
  end
  return result
end

local function assertNoFunctions(value, seen)
  if type(value) ~= "table" then
    assertTrue(type(value) ~= "function", "RemoteSchemas must contain data only")
    return
  end
  if seen[value] then
    return
  end
  seen[value] = true
  for key, child in pairs(value) do
    assertNoFunctions(key, seen)
    assertNoFunctions(child, seen)
  end
end

local supportedTypes = {
  number = true,
  string = true,
  boolean = true,
  table = true,
  ["nil"] = true,
  Vector3 = true,
}

local function assertSchema(schema)
  assertEqual(type(schema), "table", "Schema must be a table")
  assertTrue(supportedTypes[schema.Type] == true, "Unsupported schema type " .. tostring(schema.Type))
  if type(schema.Fields) == "table" then
    for name, child in pairs(schema.Fields) do
      assertTrue(type(name) == "string", "Field names must be strings")
      assertSchema(child)
    end
  end
  for _, key in ipairs({ "Items", "KeySchema", "ValueSchema" }) do
    if schema[key] ~= nil then
      assertSchema(schema[key])
    end
  end
end

local vectorAdapters = {
  Vector3 = function(value)
    if type(value) ~= "table" then
      return nil
    end
    return value.X, value.Y, value.Z
  end,
}

local function makeValid(schema)
  if schema.Type == "nil" then
    return nil
  elseif schema.Type == "number" then
    return schema.Min or 0
  elseif schema.Type == "string" then
    return schema.Values and schema.Values[1] or "value"
  elseif schema.Type == "boolean" then
    return true
  elseif schema.Type == "Vector3" then
    return { X = 1, Y = 2, Z = 3 }
  elseif schema.Type == "table" then
    local result = {}
    if type(schema.Fields) == "table" then
      for key, child in pairs(schema.Fields) do
        if child.Optional ~= true then
          result[key] = makeValid(child)
        end
      end
    end
    if type(schema.Items) == "table" then
      local count = schema.MinItems or 0
      if schema.MaxItems then
        count = math.min(count, schema.MaxItems)
      end
      for index = 1, count do
        result[index] = makeValid(schema.Items)
      end
    end
    return result
  end
  error("Unsupported schema type " .. tostring(schema.Type))
end

function RemoteSchemasSpec.run(RemoteSchemas, SchemaValidate, WiringManifest)
  local tests = {}
  local definitions = definitionsByName(RemoteSchemas)

  function tests.definitionsAreCompletePureData()
    assertNoFunctions(RemoteSchemas, {})
    assertEqual(#RemoteSchemas.Definitions, 40)
    local incoming = 0
    local outgoing = 0
    for name, definition in pairs(definitions) do
      assertTrue(definition.Kind == "RemoteEvent" or definition.Kind == "RemoteFunction", name)
      assertTrue(
        definition.Direction == RemoteSchemas.Direction.ClientToServer
          or definition.Direction == RemoteSchemas.Direction.ServerToClient,
        name
      )
      if definition.Direction == RemoteSchemas.Direction.ClientToServer then
        incoming += 1
        if definition.Kind == "RemoteEvent" then
          assertEqual(name, "FireCannon")
        end
      else
        outgoing += 1
        assertEqual(definition.Kind, "RemoteEvent", name)
      end
      assertSchema(definition.Arguments)
      assertSchema(definition.Returns)
    end
    assertEqual(incoming, 24)
    assertEqual(outgoing, 16)
  end

  function tests.generatedIncomingPayloadsAreValid()
    for name, definition in pairs(definitions) do
      if definition.Direction == RemoteSchemas.Direction.ClientToServer then
        local payload = makeValid(definition.Arguments)
        local ok, errs = SchemaValidate.validate(definition.Arguments, payload, vectorAdapters)
        assertTrue(ok, name .. ": " .. table.concat(errs, "; "))
      end
    end
  end

  function tests.requiredAndUnknownFieldsAreRejected()
    for name, definition in pairs(definitions) do
      if definition.Direction == RemoteSchemas.Direction.ClientToServer then
        local hasRequired = false
        for _, fieldSchema in pairs(definition.Arguments.Fields or {}) do
          if fieldSchema.Optional ~= true and fieldSchema.Type ~= "nil" then
            hasRequired = true
          end
        end
        if hasRequired then
          local ok = SchemaValidate.validate(definition.Arguments, {}, vectorAdapters)
          assertFalse(ok, name .. " accepted a missing required payload")
        end
        if type(definition.Arguments.Fields) == "table" and next(definition.Arguments.Fields) == nil then
          local ok = SchemaValidate.validate(definition.Arguments, { unexpected = true }, vectorAdapters)
          assertFalse(ok, name .. " accepted an unknown field")
        end
      end
    end
  end

  function tests.scalarTypesAndOptionalDefaults()
    local schema = {
      Type = "table",
      Fields = {
        count = { Type = "number", Integer = true, Min = 1 },
        name = { Type = "string" },
        enabled = { Type = "boolean" },
        metadata = { Type = "table" },
        nothing = { Type = "nil" },
        optional = { Type = "string", Optional = true, Default = "fallback" },
      },
    }
    local payload = { count = 2, name = "ok", enabled = false, metadata = {} }
    local ok, errs = SchemaValidate.validate(schema, payload)
    assertTrue(ok, table.concat(errs, "; "))
    assertEqual(payload.optional, nil)
    assertEqual(schema.Fields.optional.Default, "fallback")
  end

  function tests.invalidScalarsAndUnknownFieldsReportErrors()
    local schema = {
      Type = "table",
      Fields = {
        count = { Type = "number", Integer = true },
        name = { Type = "string" },
        enabled = { Type = "boolean" },
      },
    }
    local ok, errs = SchemaValidate.validate(schema, { count = 1.5, name = 42, enabled = "no", extra = true })
    assertFalse(ok)
    assertContains(errs, "expected an integer")
    assertContains(errs, "expected string")
    assertContains(errs, "expected boolean")
    assertContains(errs, "unknown field extra")
  end

  function tests.nonFiniteNumbersAreRejected()
    local schema = { Type = "number" }
    for _, value in ipairs({ 0 / 0, math.huge, -math.huge }) do
      local ok = SchemaValidate.validate(schema, value)
      assertFalse(ok)
    end
  end

  function tests.fixedStringEnumsAreEnforced()
    local definition = definitions.UpgradeCannon
    local ok = SchemaValidate.validate(definition.Arguments, { upgrade = "Caliber" })
    assertTrue(ok)
    local invalidOk, errs = SchemaValidate.validate(definition.Arguments, { upgrade = "Other" })
    assertFalse(invalidOk)
    assertContains(errs, "allowed list")
  end

  function tests.nestedArraysAndMapsAreValidated()
    local schema = {
      Type = "table",
      Fields = {
        petUids = { Type = "table", Items = { Type = "string" }, MinItems = 3, MaxItems = 3 },
        scores = {
          Type = "table",
          KeySchema = { Type = "string" },
          ValueSchema = { Type = "number" },
        },
      },
    }
    local ok, errs = SchemaValidate.validate(schema, {
      petUids = { "a", "b", "c" },
      scores = { alice = 10, bob = 20 },
    })
    assertTrue(ok, table.concat(errs, "; "))
    local shortOk = SchemaValidate.validate(schema, { petUids = { "a", "b" }, scores = {} })
    assertFalse(shortOk)
    local sparseOk = SchemaValidate.validate(schema, { petUids = { [1] = "a", [3] = "c" }, scores = {} })
    assertFalse(sparseOk)
    local mapOk = SchemaValidate.validate(schema, {
      petUids = { "a", "b", "c" },
      scores = { alice = "high" },
    })
    assertFalse(mapOk)
  end

  function tests.vector3RequiresFiniteComponentsAndExplicitAdapter()
    local definition = definitions.FireCannon
    local payload = { aimPosition = { X = 1, Y = 2, Z = 3 } }
    local nativeOk = SchemaValidate.validate(definition.Arguments, payload)
    assertFalse(nativeOk)
    local ok, errs = SchemaValidate.validate(definition.Arguments, payload, vectorAdapters)
    assertTrue(ok, table.concat(errs, "; "))
    local invalidOk = SchemaValidate.validate(definition.Arguments, {
      aimPosition = { X = math.huge, Y = 2, Z = 3 },
    }, vectorAdapters)
    assertFalse(invalidOk)
  end

  function tests.snapshotSchemasAcceptTheirDeclaredPayloadShape()
    for name, schema in pairs(RemoteSchemas.Snapshots) do
      local payload = makeValid(schema)
      local ok, errs = SchemaValidate.validate(schema, payload, vectorAdapters)
      assertTrue(ok, name .. ": " .. table.concat(errs, "; "))
    end
  end

  function tests.stateSnapshotRequiresComboTelemetry()
    local schema = RemoteSchemas.Snapshots.State
    for _, name in ipairs({
      "combo",
      "lobbyCombo",
      "comboDamageMultiplier",
      "comboSpinMultiplier",
      "comboTimeRemaining",
      "weakspotPositions",
      "weakspotTimesRemaining",
    }) do
      assertTrue(schema.Fields[name] ~= nil, "Missing State field " .. name)
    end
    local payload = makeValid(schema)
    payload.weakspotPositions = {}
    assertTrue(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotPositions = {
      { X = 1, Y = 2, Z = 3 },
      { X = 4, Y = 5, Z = 6 },
      { X = 7, Y = 8, Z = 9 },
      { X = 10, Y = 11, Z = 12 },
    }
    assertTrue(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotPositions = {
      { X = 1, Y = 2, Z = 3 },
      { X = 4, Y = 5, Z = 6 },
      { X = 7, Y = 8, Z = 9 },
      { X = 10, Y = 11, Z = 12 },
      { X = 13, Y = 14, Z = 15 },
    }
    assertTrue(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotPositions = {
      { X = 1, Y = 2, Z = 3 },
      { X = 4, Y = 5, Z = 6 },
      { X = 7, Y = 8, Z = 9 },
      { X = 10, Y = 11, Z = 12 },
      { X = 13, Y = 14, Z = 15 },
      { X = 16, Y = 17, Z = 18 },
    }
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload = makeValid(schema)
    payload.weakspotTimesRemaining = { 8, 7, 6, 5, 4 }
    assertTrue(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotTimesRemaining = { 8, 7, 6, 5 }
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotTimesRemaining = { 8, 7, 6, 5, 4, 3 }
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotTimesRemaining = { 8, 7, 6, 5, 9 }
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload.weakspotTimesRemaining = { 8, 7, 6, 5, -1 }
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload = makeValid(schema)
    payload.combo = -1
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload = makeValid(schema)
    payload.lobbyCombo = 1.5
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
    payload = makeValid(schema)
    payload.comboSpinMultiplier = 3.6
    assertFalse(SchemaValidate.validate(schema, payload, vectorAdapters))
  end

  function tests.petIndexSnapshotOmitsLegacyHistory()
    local schema = RemoteSchemas.Snapshots.PetIndex
    assertEqual(schema.Fields.history, nil)
    local payload = makeValid(schema)
    payload.history = { { rebirth = 1 } }
    local ok, errs = SchemaValidate.validate(schema, payload, vectorAdapters)
    assertFalse(ok)
    assertContains(errs, "unknown field history")
  end

  function tests.wiringManifestMatchesBothDirections()
    assertSet(
      WiringManifest.Incoming,
      namesForDirection(RemoteSchemas, RemoteSchemas.Direction.ClientToServer),
      "incoming"
    )
    assertSet(
      WiringManifest.Outgoing,
      namesForDirection(RemoteSchemas, RemoteSchemas.Direction.ServerToClient),
      "outgoing"
    )
    assertSet(
      WiringManifest.ClientReferences,
      namesForDirection(RemoteSchemas, RemoteSchemas.Direction.ClientToServer),
      "client references"
    )
  end

  function tests.guardManifestCoversEveryIncomingRemote()
    assertSet(
      WiringManifest.Guards,
      namesForDirection(RemoteSchemas, RemoteSchemas.Direction.ClientToServer),
      "validation guards"
    )
  end

  return tests
end

return RemoteSchemasSpec
