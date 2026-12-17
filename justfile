# Recipes for the nix-starter shell. Run `just` to list them.

data := "examples/team.json"

# List the recipes
default:
    @just --list

# Show the tool versions and prove they come from the Nix store
tools:
    @echo "just -> $(command -v just)"
    @echo "jq   -> $(command -v jq)"
    @just --version
    @jq --version

# Pretty-print the example JSON file
show:
    jq . {{data}}

# Print the names of the active members
active:
    jq -r '.members[] | select(.active) | .name' {{data}}

# Group the members by role
roles:
    jq '.members | group_by(.role) | map({role: .[0].role, names: map(.name)})' {{data}}

# Find who knows a language, for example: just knows go
knows language:
    jq -r --arg lang "{{language}}" '.members[] | select(.languages | index($lang)) | .name' {{data}}

# Show how far the nixpkgs pin is behind upstream (needs tack on the host)
pin-look:
    cd env/nix && tack look

# Move the nixpkgs pin to the latest nixpkgs-unstable (needs tack on the host)
pin-update:
    cd env/nix && tack update nixpkgs
