{ pkgs, username, ... }:

{
  home.username = username;
  home.homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${username}" else "/home/${username}"; home.stateVersion = "26.11";
  programs.home-manager.enable = true;

  # Ferramentas usadas pela extensão Nix IDE
  home.packages = with pkgs; [
    nixd
    nixfmt
  ];

  programs.vscode = {
    enable = true;
    package = pkgs.vscode; # ou pkgs.vscodium

    # true: você ainda pode instalar extensões pela interface
    # false: só existem as extensões declaradas aqui
    mutableExtensionsDir = true;

    profiles.default = {
      extensions = with pkgs.nix-vscode-extensions.vscode-marketplace; [
        jnoortheen.nix-ide
        mkhl.direnv
        eamodio.gitlens
        usernamehw.errorlens
        esbenp.prettier-vscode
        pkief.material-icon-theme
      ];

      # O settings.json passa a ser somente leitura: edite por aqui
      userSettings = {
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
        "[nix]"."editor.formatOnSave" = true;
        "workbench.iconTheme" = "material-icon-theme";
      };
    };
  };
}
