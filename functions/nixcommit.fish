function nixcommit --wraps='git -C ~/.config/nixos add -A; and git -C ~/.config/nixos commit -m "Update NixOS config ("(date +"%d/%m/%Y %H:%M")")"; and git -C ~/.config/nixos push' --description 'alias nixcommit git -C ~/.config/nixos add -A; and git -C ~/.config/nixos commit -m "Update NixOS config ("(date +"%d/%m/%Y %H:%M")")"; and git -C ~/.config/nixos push'
    git -C ~/.config/nixos add -A; and git -C ~/.config/nixos commit -m "Update NixOS config ("(date +"%d/%m/%Y %H:%M")")"; and git -C ~/.config/nixos push $argv
end
