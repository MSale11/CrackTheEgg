import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ValidationError(Exception):
    pass


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


def require(text, snippet, label):
    if snippet not in text:
        raise ValidationError(f"missing {label}: {snippet}")


def main():
    try:
        config = read("src/shared/GameConfig.lua")
        server = read("src/server/TempCoinService.lua")
        client = read("src/client/TempCoinClient.lua")
        server_init = read("src/server/init.server.lua")
        client_init = read("src/client/init.client.lua")
        schemas = read("src/shared/RemoteSchemas.lua")

        require(config, "TempCoinGrant = {", "temporary config")
        require(config, "CoinsPerClick = 1000", "fixed coin amount")
        require(server, 'RemoteValidation.validate(player, "TempGrantCoins", payload)', "payload guard")
        require(
            server,
            "TempCoinMath.isAuthorized(GameConfig.TempCoinGrant, player.UserId, game.CreatorId, RunService:IsStudio())",
            "server creator check",
        )
        require(server, "DataManager.updatePlayer(player, function(data)", "atomic data mutation")
        require(server, "response = TempCoinMath.grant(GameConfig.TempCoinGrant, data)", "server fixed grant")
        require(server, "TeamService.notifyCurrencyChanged(player)", "currency refresh")
        require(
            client,
            "TempCoinMath.isAuthorized(GameConfig.TempCoinGrant, player.UserId, game.CreatorId, RunService:IsStudio())",
            "client creator check",
        )
        require(client, "gui.DisplayOrder = 13", "temporary display order")
        require(client, "button.AnchorPoint = Vector2.new(1, 1)", "bottom-right anchor")
        require(client, "button.Position = UDim2.new(1, -160, 1, -20)", "bottom-right position")
        require(client, "InvokeServer({})", "empty client payload")
        require(server_init, 'InitGuard.runOptional("TempCoinService"', "server initialization")
        require(client_init, 'InitGuard.runOptional("TempCoinClient"', "client initialization")
        require(schemas, 'Name = "TempGrantCoins"', "remote schema")

        schema_start = schemas.find('Name = "TempGrantCoins"')
        schema_end = schemas.find("\n    {", schema_start + 1)
        schema = schemas[schema_start:schema_end]
        require(schema, "Arguments = emptyPayload", "empty remote schema")
        for forbidden in ("payload.amount", "payload.coins", "payload.granted"):
            if forbidden in server:
                raise ValidationError(f"client-controlled grant field remains: {forbidden}")
    except (ValidationError, OSError) as error:
        print(f"TEMP_COIN_GRANT_ERROR {error}")
        return 1
    print(
        "TEMP_COIN_GRANT_OK creator=game.CreatorId studio_test_ids=true live_creator_only=true "
        "amount=1000 bottom_right=true empty_payload=true server_authoritative=true"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
