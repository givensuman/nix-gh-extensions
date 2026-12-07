build EXTENSION:
    nix build .#{{ EXTENSION }}

check:
    nix flake check --print-build-logs

# Update every extension, or only the one named.
update EXTENSION="":
    nix develop --command ./update.sh {{ EXTENSION }}
