{ ... }: {
  imports = [
    ./user.nix

    ../cli/eza.nix
    ../cli/fzf.nix
    ../cli/git.nix
    ../cli/ssh.nix
    ../cli/starship.nix
    ../cli/tools.nix
    ../cli/zoxide.nix
    ../cli/zsh.nix
  ];
}
