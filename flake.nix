{
  description = "VSCODEE";
  inputs = { nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, nix-vscode-extensions, ... }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [ nix-vscode-extensions.overlays.default ];
          };

          # Extensões declaradas; as instaladas pela interface convivem com elas
          extensions = pkgs.buildEnv {
            name = "vscode-nix-extensions";
            pathsToLink = [ "/share/vscode/extensions" ];
            paths = with pkgs.nix-vscode-extensions.vscode-marketplace; [
              vscodevim.vim
              haphazarddev.oil-code

              zhuangtongfa.material-theme
              catppuccin.catppuccin-vsc
              pkief.material-icon-theme
              jdinhlife.gruvbox
              akamud.vscode-theme-onedark

              jnoortheen.nix-ide
              golang.go
              ms-python.python
              skyran.js-jsx-snippets

              mkhl.direnv
              eamodio.gitlens
              usernamehw.errorlens
              esbenp.prettier-vscode
            ];
            # Do nixpkgs, que ajusta o binário da extensão para o NixOS
            # ++ [ pkgs.vscode-extensions.anthropic.claude-code ];
          };

          # Fontes usadas no settings.json
          fonts = pkgs.symlinkJoin {
            name = "vscode-nix-fonts";
            paths = [
              pkgs.nerd-fonts.blex-mono
              pkgs.nerd-fonts.iosevka-term
            ];
          };

          # Torna as fontes visíveis para este VS Code mesmo sem instalar
          fontsConf = pkgs.writeText "fonts.conf" ''
            <?xml version="1.0"?>
            <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
            <fontconfig>
              <include ignore_missing="yes">/etc/fonts/fonts.conf</include>
              <dir>${fonts}/share/fonts</dir>
            </fontconfig>
          '';

          launcher = pkgs.writeShellApplication {
            name = "vscode-nix";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.findutils
              pkgs.nixd
              pkgs.nixfmt
            ];
            text = ''
              # Dados separados do seu VS Code habitual
              data="''${XDG_DATA_HOME:-$HOME/.local/share}/vscode-nix"
              mkdir -p "$data/User"
              # O settings.json do repositório é reaplicado a cada execução
              install -m 644 ${./settings.json} "$data/User/settings.json"
              install -m 644 ${./keybindings.json} "$data/User/keybindings.json"
              # Pasta gravável: links para as do Nix, mais o que você instalar
              ext="$data/extensions"
              mkdir -p "$ext"
              if [ "$(cat "$data/nix-extensions" 2>/dev/null)" != "${extensions}" ]; then
                find "$ext" -maxdepth 1 -type l -lname '/nix/store/*' -delete
                ln -sfn ${extensions}/share/vscode/extensions/* "$ext"/
                rm -f "$ext/extensions.json" # o VS Code recria a partir da pasta
                echo "${extensions}" > "$data/nix-extensions"
              fi

              export FONTCONFIG_FILE=${fontsConf}
              exec ${pkgs.vscode}/bin/code --user-data-dir "$data" --extensions-dir "$ext" "$@"
            '';
          };
        in
        {
          default = launcher;
          inherit fonts; # nix profile install .#fonts
        }
      );
    };
}
