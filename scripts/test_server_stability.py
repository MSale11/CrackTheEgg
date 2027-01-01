#!/usr/bin/env python3
"""Run production server modules against a deterministic Roblox/DataStore fake."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]

SERVER_MODULES = [
    "DataManager",
    "MonetizationService",
    "TeamService",
    "QuestService",
    "PetIndexService",
    "HatchPoolService",
    "ReceiptHandler",
    "CannonService",
    "PetCombatService",
]

HOOKS = {
    "DataManager": r'''
function DataManager.__testSetStore(value)
  store = value
  initialized = true
end
function DataManager.__testGetSession(userId)
  return sessions[userId]
end
function DataManager.__testRemoveSession(userId)
  sessions[userId] = nil
end
function DataManager.__testSetSession(userId, session)
  sessions[userId] = session
end
function DataManager.__testGetOfflineRewards(userId)
  return offlineRewards[userId] or {}
end
function DataManager.__testGetDeferredEnvelope(userId)
  return deepCopy(readDeferredEnvelope(userId) or newDeferredEnvelope())
end
function DataManager.__testGetDeferredMemory(userId)
  return deepCopy(offlineDeferredRewards[userId] or {})
end
function DataManager.__testGetDeferredAcks(userId)
  return deepCopy(offlineDeferredAcks[userId] or {})
end
''',
    "TeamService": r'''
function TeamService.__testSetStation(userId, station)
  stations[userId] = station
end
function TeamService.__testSetWorld(value)
  world = value
end
''',
    "QuestService": r'''
function QuestService.__testGetSnapshot(player)
  return getSnapshot(player)
end
''',
    "HatchPoolService": r'''
function HatchPoolService.__testSetBoss(value)
  boss = value
end
function HatchPoolService.__testSetRemotes(value)
  remotes = value
end
function HatchPoolService.__testSetPoolEntry(userId, entry)
  pool[userId] = entry
end
function HatchPoolService.__testClearPool()
  pool = {}
end
function HatchPoolService.__testBuildEntries()
  return buildEntries()
end
function HatchPoolService.__testFinishHatch()
  return finishHatch()
end
function HatchPoolService.__testClaimPendingRewards(player, presentReveal)
  return claimPendingRewards(player, presentReveal)
end
function HatchPoolService.__testGetLobbyDps(entries)
  return getLobbyDps(entries)
end
function HatchPoolService.__testGetActualDps(player, now)
  return getActualDps(player, now or os.clock())
end
function HatchPoolService.__testGetLobbyLevel(entries)
  return getLobbyLevel(entries)
end
function HatchPoolService.__testCountCyclePets(entries)
  return countCyclePets(entries)
end
function HatchPoolService.__testGetShatterMultiplier()
  return getShatterMultiplier()
end
''',
    "CannonService": r'''
function CannonService.__testFire(player, payload, automatic)
  return fire(player, payload, automatic)
end
function CannonService.__testReset()
  lastShots = {}
  lastAutoShots = {}
  lastAutoTick = 0
end
''',
    "PetCombatService": r'''
function PetCombatService.__testReset()
  nextShots = {}
  lastTick = 0
  initialized = false
end
''',
}

PRELUDE = r'''
local sources = {}
local modules = {}
local mocks = {}
local nodes = {}
local realOs = os
local scheduler = { now = 0, sequence = 0, queue = {}, errors = {} }
local harness = {
  events = {},
  warnings = {},
  players = {},
  originals = {},
}

harness.realClock = realOs.clock

local function deepCopy(value)
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, child in pairs(value) do
    copy[key] = deepCopy(child)
  end
  return copy
end

local function pushThread(thread, delay, args)
  scheduler.sequence += 1
  table.insert(scheduler.queue, {
    thread = thread,
    time = scheduler.now + (tonumber(delay) or 0),
    sequence = scheduler.sequence,
    args = args or {},
  })
end

local taskLib = {}
function taskLib.spawn(fn, ...)
  local thread = coroutine.create(fn)
  pushThread(thread, 0, { ... })
  return thread
end
function taskLib.defer(fn, ...)
  return taskLib.spawn(fn, ...)
end
function taskLib.delay(delay, fn, ...)
  local thread = coroutine.create(fn)
  pushThread(thread, delay, { ... })
  return thread
end
function taskLib.wait(delay)
  local thread = coroutine.running()
  pushThread(thread, delay or 0, {})
  return coroutine.yield()
end

local function resumeNext()
  table.sort(scheduler.queue, function(left, right)
    if left.time == right.time then
      return left.sequence < right.sequence
    end
    return left.time < right.time
  end)
  local event = table.remove(scheduler.queue, 1)
  if not event then
    return false
  end
  scheduler.now = math.max(scheduler.now, event.time)
  local ok, err = coroutine.resume(event.thread, table.unpack(event.args))
  if not ok then
    table.insert(scheduler.errors, tostring(err))
  end
  return true
end

function harness.runUntil(predicate, maxSteps)
  for _ = 1, maxSteps or 20000 do
    if predicate() then
      return true
    end
    if #scheduler.errors > 0 then
      error(table.concat(scheduler.errors, "\n"), 2)
    end
    if not resumeNext() then
      return false
    end
  end
  error("Scheduler step limit reached", 2)
end

function harness.runSteps(count)
  for _ = 1, count do
    if not resumeNext() then
      return
    end
  end
  if #scheduler.errors > 0 then
    error(table.concat(scheduler.errors, "\n"), 2)
  end
end

function harness.spawn(fn)
  return taskLib.spawn(fn)
end

function harness.advance(seconds)
  scheduler.now += seconds
end

local randomNumber = 0.1
function harness.setRandomNumber(value)
  randomNumber = value
end

function harness.remember(target, key)
  table.insert(harness.originals, { target = target, key = key, value = target[key] })
end

function harness.remote(name)
  local remote = { name = name }
  function remote:FireClient(player, payload)
    table.insert(harness.events, { name = name, player = player, payload = payload })
  end
  return remote
end

function harness.player(userId)
  local player = { UserId = userId, Name = "Player" .. tostring(userId) }
  function player:Kick(message)
    table.insert(harness.events, { name = "Kick", player = self, payload = message })
  end
  table.insert(harness.players, player)
  return player
end

local FakeStore = {}
FakeStore.__index = FakeStore
function FakeStore.new()
  return setmetatable({
    data = {},
    calls = 0,
    getCalls = 0,
    writes = {},
    holds = {},
    holdAll = false,
    failBeforeNext = 0,
    failAfterNext = 0,
    failBeforeAll = false,
    failAfterAll = false,
    lockLostAll = false,
  }, FakeStore)
end
function FakeStore:pendingHolds()
  local count = 0
  for _, hold in ipairs(self.holds) do
    if not hold.released then
      count += 1
    end
  end
  return count
end
function FakeStore:releaseNext()
  for _, hold in ipairs(self.holds) do
    if not hold.released then
      hold.released = true
      return
    end
  end
end
function FakeStore:releaseAll()
  for _, hold in ipairs(self.holds) do
    hold.released = true
  end
end
function FakeStore:latest()
  return self.writes[#self.writes] and self.writes[#self.writes].value or nil
end
function FakeStore:expireSessions()
  for _, value in pairs(self.data) do
    if type(value) == "table" then
      value.session = nil
    end
  end
end
function FakeStore:GetAsync(key)
  self.getCalls += 1
  if self.failGetAll or (self.failGetWhen and self.failGetWhen(key)) then
    error("Injected get failure")
  end
  return deepCopy(self.data[key])
end

function FakeStore:UpdateAsync(key, transform)
  self.calls += 1
  local call = self.calls
  if self.holdAll then
    local hold = { call = call, released = false }
    table.insert(self.holds, hold)
    while not hold.released do
      taskLib.wait(0.01)
    end
  end
  local oldValue = deepCopy(self.data[key])
  local newValue = transform(oldValue)
  if newValue == nil then
    return oldValue
  end
  if self.lockLostAll or (self.lockLostWhen and self.lockLostWhen(newValue)) then
    error("Session lock lost")
  end
  if self.failBeforeAll or (self.failBeforeWhen and self.failBeforeWhen(newValue)) then
    error("Injected failure before write")
  end
  if self.failBeforeNext > 0 then
    self.failBeforeNext -= 1
    error("Injected failure before write")
  end
  self.data[key] = deepCopy(newValue)
  table.insert(self.writes, { call = call, value = deepCopy(newValue) })
  if self.lockLostAfterWhen and self.lockLostAfterWhen(newValue) then
    error("Session lock lost")
  end
  if self.failAfterAll or (self.failAfterWhen and self.failAfterWhen(newValue)) then
    error("Injected failure after write")
  end
  if self.failAfterNext > 0 then
    self.failAfterNext -= 1
    error("Injected failure after write")
  end
  return newValue
end

function harness.reset()
  for index = #harness.originals, 1, -1 do
    local original = harness.originals[index]
    original.target[original.key] = original.value
  end
  harness.originals = {}
  scheduler.now = 0
  scheduler.sequence = 0
  scheduler.queue = {}
  scheduler.errors = {}
  harness.events = {}
  harness.warnings = {}
  harness.players = {}
  harness.setStudio(false)
  harness.store = FakeStore.new()
  modules["Server/DataManager"].__testSetStore(harness.store)
  modules["Server/HatchPoolService"].__testSetBoss(nil)
  if harness.afterReset then
    harness.afterReset()
  end
end

local function getNode(path)
  if nodes[path] then
    return nodes[path]
  end
  local node = { _path = path }
  setmetatable(node, {
    __index = function(_, key)
      if key == "Parent" then
        local parent = string.match(path, "^(.*)%.[^%.]+$")
        return parent and getNode(parent) or nil
      end
      return getNode(path .. "." .. key)
    end,
  })
  nodes[path] = node
  return node
end

local function moduleKey(path)
  if string.sub(path, 1, 7) == "Shared." then
    return "Shared/" .. string.sub(path, 8)
  end
  if string.sub(path, 1, 7) == "Server." then
    return "Server/" .. string.sub(path, 8)
  end
  return nil
end

local function loadModule(key)
  if modules[key] ~= nil then
    return modules[key]
  end
  if mocks[key] ~= nil then
    modules[key] = mocks[key]
    return mocks[key]
  end
  local source = sources[key]
  if not source then
    error("Missing module source " .. key, 2)
  end
  local nodePath = string.gsub(key, "/", ".")
  local env = createEnvironment(getNode(nodePath))
  local chunk, compileError = loadstring(source, "@" .. key)
  if not chunk then
    error(compileError, 2)
  end
  setfenv(chunk, env)
  local ok, result = pcall(chunk)
  if not ok then
    error("Failed loading " .. key .. ": " .. tostring(result), 2)
  end
  modules[key] = result
  return result
end

local function requireNode(target)
  if type(target) == "string" then
    return loadModule(target)
  end
  local key = moduleKey(rawget(target, "_path"))
  if not key then
    error("Invalid require target", 2)
  end
  return loadModule(key)
end

local function makeSignal()
  local signal = { listeners = {} }
  function signal:Connect(listener)
    table.insert(self.listeners, listener)
    return { Disconnect = function() end }
  end
  function signal:Fire(...)
    for _, listener in ipairs(self.listeners) do
      listener(...)
    end
  end
  return signal
end

local Instance = {}
function Instance.new(className)
  if className == "BindableEvent" then
    local event = makeSignal()
    return {
      Event = event,
      Connect = function(_, listener)
        return event:Connect(listener)
      end,
      Fire = function(_, ...)
        for _, listener in ipairs(event.listeners) do
          listener(...)
        end
      end,
    }
  end
  return { ClassName = className }
end

local Players = { PlayerRemoving = makeSignal(), PlayerAdded = makeSignal() }
function Players:GetPlayers()
  return harness.players
end
function Players:GetPlayerByUserId(userId)
  for _, player in ipairs(harness.players) do
    if player.UserId == userId then
      return player
    end
  end
  return nil
end

local MarketplaceService = {}
local RunService = { Heartbeat = makeSignal() }
function RunService:IsStudio()
  return false
end
function harness.setStudio(value)
  RunService.IsStudio = function()
    return value == true
  end
end
function RunService:IsServer()
  return true
end

local HttpService = { guidCounter = 0 }
function HttpService:GenerateGUID()
  self.guidCounter += 1
  return string.format("guid-%08d", self.guidCounter)
end

local ReplicatedStorage = {}
function ReplicatedStorage:WaitForChild(name)
  return getNode(name)
end

local services = {
  Players = Players,
  MarketplaceService = MarketplaceService,
  RunService = RunService,
  HttpService = HttpService,
  ReplicatedStorage = ReplicatedStorage,
  TweenService = {},
  DataStoreService = {
    GetDataStore = function()
      error("Tests inject DataManager store explicitly")
    end,
  },
}

local game = {}
function game:GetService(name)
  return assert(services[name], "Unknown service " .. tostring(name))
end
function game:BindToClose() end

Enum = {
  ProductPurchaseDecision = {
    PurchaseGranted = "PurchaseGranted",
    NotProcessedYet = "NotProcessedYet",
  },
  RaycastFilterType = { Exclude = "Exclude" },
  Material = { Neon = "Neon" },
  PartType = { Ball = "Ball" },
  EasingStyle = { Linear = "Linear" },
}
local vectorMeta = {
  __index = function(self, key)
    if key == "Magnitude" then
      return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
    end
    return rawget(self, key)
  end,
  __add = function(left, right)
    return Vector3.new(left.X + right.X, left.Y + right.Y, left.Z + right.Z)
  end,
  __sub = function(left, right)
    return Vector3.new(left.X - right.X, left.Y - right.Y, left.Z - right.Z)
  end,
  __mul = function(left, right)
    if type(left) == "number" then
      return Vector3.new(left * right.X, left * right.Y, left * right.Z)
    end
    return Vector3.new(left.X * right, left.Y * right, left.Z * right)
  end,
  __div = function(left, right)
    return Vector3.new(left.X / right, left.Y / right, left.Z / right)
  end,
}
Vector3 = {
  new = function(x, y, z)
    return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, vectorMeta)
  end,
}
CFrame = {
  new = function(position)
    return { Position = position }
  end,
  lookAt = function(...)
    return { ... }
  end,
}
Color3 = { fromRGB = function(...) return { ... } end }
workspace = {
  Raycast = function()
    return nil
  end,
  FindFirstChild = function()
    return nil
  end,
}
RaycastParams = {
  new = function()
    return { FilterDescendantsInstances = {} }
  end,
}
TweenInfo = { new = function(...) return { ... } end }
Random = {
  new = function()
    return {
      NextNumber = function()
        return randomNumber
      end,
      NextInteger = function(_, minimum, _)
        return minimum
      end,
    }
  end,
}

function createEnvironment(scriptNode)
  local customOs = { clock = function() return scheduler.now end }
  setmetatable(customOs, { __index = realOs })
  local env = {
    game = game,
    script = scriptNode,
    require = requireNode,
    Instance = Instance,
    Enum = Enum,
    Vector3 = Vector3,
    CFrame = CFrame,
    Color3 = Color3,
    Random = Random,
    workspace = workspace,
    RaycastParams = RaycastParams,
    TweenInfo = TweenInfo,
    task = taskLib,
    os = customOs,
    warn = function(message)
      table.insert(harness.warnings, tostring(message))
    end,
  }
  return setmetatable(env, { __index = _G })
end

local function noop()
end
local noopMeta = { __index = function() return noop end }
mocks["Server/RemoteValidation"] = { validate = function() return true end }
mocks["Server/AssetFactory"] = setmetatable({}, noopMeta)
mocks["Server/EffectPoolService"] = setmetatable({}, noopMeta)
mocks["Server/LeaderboardService"] = setmetatable({}, noopMeta)
mocks["Server/JuiceService"] = setmetatable({}, noopMeta)
mocks["Server/AudioService"] = {
  play = function(kind, position)
    table.insert(harness.events, { name = "GameplayAudio", kind = kind, position = position })
    return true
  end,
}
mocks["Server/TelemetryService"] = setmetatable({
  recordReceipt = function(userId, productId, productName, decision, reason)
    table.insert(harness.events, {
      name = "Receipt",
      userId = userId,
      productId = productId,
      productName = productName,
      decision = decision,
      reason = reason,
    })
  end,
}, noopMeta)
mocks["Shared/Remotes"] = { get = function(name) return harness.remote(name) end }
'''

RUNNER = r'''
local moduleNames = {
  "DataManager",
  "MonetizationService",
  "TeamService",
  "QuestService",
  "PetIndexService",
  "HatchPoolService",
  "ReceiptHandler",
  "CannonService",
  "PetCombatService",
}
local M = {}
for _, name in ipairs(moduleNames) do
  M[name] = loadModule("Server/" .. name)
end
for _, name in ipairs({
  "GameConfig",
  "BossEggConfig",
  "PetIndexConfig",
  "MonetizationConfig",
  "PetCombatMath",
  "HatchRewardMath",
  "HatchMath",
  "EggTiers",
  "RemoteSchemas",
  "SchemaValidate",
  "PlayerDataMath",
  "RewardRollMath",
}) do
  M[name] = loadModule("Shared/" .. name)
end
modules["Server/DataManager"] = M.DataManager
modules["Server/HatchPoolService"] = M.HatchPoolService
harness.installSpies = function()
  M.MonetizationService.notifyPurchase = function(player, productName)
    table.insert(harness.events, { name = "PurchaseGranted", player = player, payload = productName })
  end
  M.QuestService.notifyChanged = function() end
end
harness.afterReset = function()
  randomNumber = 0.1
  RunService.Heartbeat.listeners = {}
  Players.PlayerRemoving.listeners = {}
  Players.PlayerAdded.listeners = {}
  M.CannonService.__testReset()
  M.PetCombatService.__testReset()
  harness.installSpies()
end
harness.installSpies()
local testChunk = assert(loadstring(sources["Tests/ServerStabilityProduction"], "@ServerStabilityProduction"))
setfenv(testChunk, createEnvironment(getNode("Tests.ServerStabilityProduction")))
local testModule = testChunk()
local tests = testModule.run(M, harness)
local total = 0
local failures = 0
local ordered = {}
for name in pairs(tests) do
  table.insert(ordered, name)
end
table.sort(ordered)
for _, name in ipairs(ordered) do
  total += 1
  harness.reset()
  local done = false
  local ok = false
  local err = nil
  taskLib.spawn(function()
    ok, err = pcall(tests[name])
    done = true
  end)
  local finished = harness.runUntil(function() return done end)
  if not finished then
    ok = false
    err = "Scheduler stalled"
  end
  if ok then
    print("PASS ServerStabilityProduction." .. name)
  else
    failures += 1
    print("FAIL ServerStabilityProduction." .. name .. ": " .. tostring(err))
  end
end
local rewardRollChunk = assert(loadstring(sources["Tests/RewardRollMath"], "@RewardRollMath"))
setfenv(rewardRollChunk, createEnvironment(getNode("Tests.RewardRollMath")))
local rewardRollModule = rewardRollChunk()
local rewardRollTests = rewardRollModule.run(M.RewardRollMath)
local rewardRollOrdered = {}
for name in pairs(rewardRollTests) do
  table.insert(rewardRollOrdered, name)
end
table.sort(rewardRollOrdered)
for _, name in ipairs(rewardRollOrdered) do
  total += 1
  harness.reset()
  local ok, err = pcall(rewardRollTests[name])
  if ok then
    print("PASS RewardRollMath." .. name)
  else
    failures += 1
    print("FAIL RewardRollMath." .. name .. ": " .. tostring(err))
  end
end
print(string.format("SERVER_STABILITY_TESTS total=%d failures=%d", total, failures))
if failures > 0 then
  error(string.format("%d/%d production stability tests failed", failures, total))
end
'''


def long_string(value: str) -> str:
    equals = "=" * 12
    while f"]{equals}]" in value:
        equals += "="
    return f"[{equals}[{value}]{equals}]"


def hooked_source(name: str, source: str) -> str:
    hook = HOOKS.get(name)
    if not hook:
        return source
    marker = f"return {name}"
    index = source.rfind(marker)
    if index < 0:
        raise RuntimeError(f"Cannot insert test hook for {name}")
    return source[:index] + hook + "\n" + source[index:]


def generate() -> str:
    chunks = [PRELUDE]
    sources: dict[str, str] = {}
    for path in sorted((ROOT / "src" / "shared").glob("*.lua")):
        sources[f"Shared/{path.stem}"] = path.read_text(encoding="utf-8")
    for name in SERVER_MODULES:
        path = ROOT / "src" / "server" / f"{name}.lua"
        sources[f"Server/{name}"] = hooked_source(name, path.read_text(encoding="utf-8"))
    test_path = ROOT / "tests" / "ServerStabilityProduction.spec.lua"
    sources["Tests/ServerStabilityProduction"] = test_path.read_text(encoding="utf-8")
    reward_roll_test_path = ROOT / "tests" / "RewardRollMath.spec.lua"
    sources["Tests/RewardRollMath"] = reward_roll_test_path.read_text(encoding="utf-8")
    for key, source in sources.items():
        chunks.append(f"sources[{json.dumps(key)}] = {long_string(source)}\n")
    chunks.append(RUNNER)
    return "\n".join(chunks)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--luau", default=os.environ.get("LUAU", "luau"))
    parser.add_argument("--keep", action="store_true")
    args = parser.parse_args()
    luau = shutil.which(args.luau) or (args.luau if Path(args.luau).exists() else None)
    if not luau:
        print("Luau executable not found", file=sys.stderr)
        return 2
    generated = generate()
    with tempfile.TemporaryDirectory(prefix="server-stability-") as directory:
        script = Path(directory) / "runner.luau"
        script.write_text(generated, encoding="utf-8")
        if args.keep:
            kept = Path("/tmp/server-stability-runner.luau")
            kept.write_text(generated, encoding="utf-8")
            print(f"Generated {kept}")
        result = subprocess.run([luau, str(script)], cwd=ROOT, text=True)
        return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
