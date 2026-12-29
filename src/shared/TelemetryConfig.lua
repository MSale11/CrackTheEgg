local TelemetryConfig = {
  FtueTargetSeconds = 120,
  FunnelSteps = {
    "player_join",
    "egg_ready",
    "first_cannon_shot",
    "first_layer_break",
    "first_hatch",
    "first_pet_slot",
  },
}

return TelemetryConfig
