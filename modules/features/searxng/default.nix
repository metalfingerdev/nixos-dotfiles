{ ... }:
{
  # Private metasearch, localhost only: what the island's Agent
  # (features/nilo-agent) and Crush search the web with.
  flake.modules.nixos.searxng = {
    services.searx = {
      enable = true;
      settings = {
        server = {
          bind_address = "127.0.0.1";
          port = 8888;    # crush and nilo-agent read this
          # localhost only so a fixed key is fine, searxng won't start with its default one
          secret_key = "localhost-only-not-a-secret";
        };
        # json is what both ask for.
        search.formats = [ "html" "json" ];
      };
    };
  };
}
