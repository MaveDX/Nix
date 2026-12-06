function nfu --wraps='nix flake update' --description 'alias nfu=nix flake update'
    nix flake update $argv
end
