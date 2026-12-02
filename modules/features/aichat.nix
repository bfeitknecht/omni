{
  # aichat: the one-off CLI (`?` for short), on Mistral. opencode is the
  # coding agent (agents.nix).
  flake.modules.homeManager.default =
    { config, ... }:
    {
      programs.aichat = {
        enable = true;
        settings = {
          # from aichat's built-in model list (`aichat --list-models`)
          model = "mistral:mistral-medium-latest";
          clients = [
            {
              type = "openai-compatible";
              name = "mistral";
              api_base = "https://api.mistral.ai/v1";
            }
          ];
        };
      };

      home.shellAliases."?" = "aichat";

      # aichat loads <config-dir>/.env itself. Its own key, not opencode's:
      # the sops entry holds the line MISTRAL_API_KEY=<key>.
      sops.secrets."aichat/env".path = "${config.xdg.configHome}/aichat/.env";
    };
}
