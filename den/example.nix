# 例 (この repo の flake の中で、den で組む)。flake.nix の例の機械 machine・例の home machineHome と同じ組み合わせ。
# 評価の試験と見本のための仮の値。使う側の見本は tests/den-consumer/。
#   機械 (OS)  : aspect example-host-den が、OS の分を選ぶ。機械の側のユーザは、アカウントを作るだけ。
#   home       : 単独の home-manager (den.homes)。ユーザの aspect example-user が、home の分を選ぶ。OS とは別に当てる。
# 出力名は今の出力 (example-host・homeConfigurations.nixos など) とぶつからない名前にする。
# 機械の hostName は今の例と揃える (名前は生成物に入るので、揃えないと生成物の比較ができない)。
{
  den,
  inputs,
  lib,
  strata,
  ...
}:
let
  system = "x86_64-linux";
  username = "example-user";
in
{
  # --- 全体の設定 ---------------------------------------------------------
  # ユーザの aspect の nixos の分は機械へ届けない (den の移行用の既定 user-aspects・mutual-provider を切る。OS の分は機械の aspect が選ぶ)
  den.migrations.user-host-content.acknowledged = true;

  # home は OS とは別に当てる単独の home-manager。osConfig は渡さない (今の lib.mkHome と同じ)。
  # pkgs は今の mkHome と同じく unfree を許す
  den.schema.home =
    { home, ... }:
    {
      config.pkgs = import inputs.nixpkgs {
        inherit (home) system;
        config.allowUnfree = true;
      };
      config.instantiate = inputs.home-manager.lib.homeManagerConfiguration;
    };

  # --- 機械 ----------------------------------------------------------------
  den.hosts.${system} = {
    example-host-den = {
      hostName = "example-host";
      users.${username} = { };
    };
    # Hyprland の項目を選んでいない機械 (約束の検査の試験用。home が頼る hyprland が無い機械に向けたときの挙動を見る)
    example-host-den-bare = {
      hostName = "example-host-bare";
      users.${username} = { };
    };
  };

  den.aspects.example-host-den = {
    includes = [
      den.batteries.hostname
      strata.core
      strata.desktop-gnome
      strata.hyprland # ログイン画面の項目 (Hyprland)。home が要る (strata.host.requires) 用意を OS の側が名乗る
      strata.wireshark
      strata.secure-boot-shim
    ];
    nixos =
      { pkgs, ... }:
      {
        imports = [ ../tests/fixtures/hardware-configuration.nix ];
        system.stateVersion = "26.05";
        # この機械にアカウントを作るユーザ (admin は wheel)
        strata.users.${username}.admin = true;
        # ログインシェルの zsh と、この機械の値 (Secure Boot の shim と ESP の位置)
        programs.zsh.enable = true;
        users.users.${username}.shell = pkgs.zsh;
        strata.secureBootShim.loaderDirs = [
          "nixos-shim"
          "ubuntu"
        ];
        boot.loader.efi.efiSysMountPoint = "/boot/efi";
      };
  };

  # Hyprland の項目を選んでいない機械 (上の example-host-den-bare)
  den.aspects.example-host-den-bare = {
    includes = [
      den.batteries.hostname
      strata.core
      strata.desktop-gnome
    ];
    nixos = {
      imports = [ ../tests/fixtures/hardware-configuration.nix ];
      system.stateVersion = "26.05";
      strata.users.${username}.admin = true;
      # Secure Boot の shim を使わない機械の評価に要る最小のブートローダ
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
    };
  };

  # --- home ----------------------------------------------------------------
  # NixOS の上 (機械 example-host-den に向ける) と、NixOS 以外 (Ubuntu など)。違いは strata.hostOs だけ
  den.homes.${system} = {
    "${username}@example-host-den" = { };
    "${username}@example-ubuntu" = { };
  };
  den.aspects."${username}@example-host-den".homeManager.strata.hostOs = "nixos";
  den.aspects."${username}@example-ubuntu".homeManager.strata.hostOs = "genericLinux";

  # ユーザの aspect。機能はここに 1 回だけ並べる
  den.aspects.${username} = {
    includes = [
      den.batteries.define-user
      strata.core
      strata.cli
      strata.desktop-hyprland
      strata.desktop-apps
    ];
    homeManager =
      { config, ... }:
      {
        home.stateVersion = "26.05";
        # git の署名鍵 (この機械で `ssh-keygen -t ed25519` して作る。README の「ssh と git の署名」)。鍵が無い間はコミットが署名で落ちる
        strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
        # git の名前とメール (利用者が決める)
        programs.git.settings.user = {
          name = "Example User";
          email = "user@example.invalid";
        };
      };
  };
}
