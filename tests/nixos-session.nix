# NixOS の VM 試験: 標準の機械 (profiles/workstation) で、ログイン画面から Hyprland に入れる。
# 打ち方: nix build .#test-nixos-session -L   (重いので nix flake check では走らせない。結果のスクリーンショットは result/ に入る)
#
# 機械は lib.mkHost と同じ組み立て (役割 workstation・users に alice (admin)・Secure Boot の shim は切る) に、
# 試験用の追加 (GDM の自動ログイン・メモリ・画面の装置) を足したもの。
# home は lib.mkHome の alice の homeConfigurations.nixos を VM に入れ、試験の中で alice として activate してから
# ログインさせる (単独の home-manager なので NixOS の設定には入らない。VM の Nix DB には無いので additionalPaths で入れる)。
# 判定の項目は tests/session/verify.sh (Ubuntu の VM の試験と共有)。
{ inputs, pkgs }:
let
  inherit (inputs.self) nixosModules lib;

  user = "alice";
  home =
    (lib.mkHome {
      self = inputs.self;
      username = user;
      git = {
        name = "Alice";
        email = "alice@example.invalid";
      };
      stateVersion = "26.05";
    }).homeConfigurations.nixos.activationPackage;
in
pkgs.testers.runNixOSTest {
  name = "strata-nixos-session";

  # 機械の側が nixpkgs.config (allowUnfree) を持つので、pkgs を読み取り専用にしない
  node.pkgsReadOnly = false;

  # 描画は加速なし (ソフトウェア)。画面の装置は virtio-vga (Ubuntu の VM の試験と同じ)
  nodes.machine =
    { lib, pkgs, ... }:
    {
      imports = [ nixosModules.profile-workstation ];

      # lib.mkHost が足す値と同じ (名前以外)。Secure Boot の shim は切る (VM は ESP を持たない)
      strata.users.${user}.admin = true;
      strata.secureBootShim.enable = false;
      system.stateVersion = "26.05";

      # 試験用の追加
      services.displayManager.autoLogin = {
        enable = true;
        inherit user;
      };
      # activate が要るユーザの systemd を、ログインの前から立てておく
      users.users.${user}.linger = true;

      virtualisation = {
        memorySize = 6144;
        cores = 4;
        diskSize = 8192;
        resolution = {
          x = 1280;
          y = 800;
        };
        additionalPaths = [ home ];
        qemu.options = [
          "-vga none"
          "-device virtio-vga"
        ];
      };
      boot.kernelModules = [ "virtio_gpu" ];

      environment.systemPackages = [ pkgs.jq ];
    };

  testScript =
    { nodes, ... }:
    ''
      import shlex

      user = "${user}"
      home = "${home}"
      wtype = "${pkgs.wtype}/bin/wtype"
      zenity = "${pkgs.zenity}/bin/zenity"
      verify = "${./session/verify.sh}"

      def as_user(cmd):
          return "runuser -u " + user + " -- env -u DISPLAY HOME=/home/" + user + " " + cmd

      machine.start()
      machine.wait_for_unit("multi-user.target")
      uid = machine.succeed("id -u " + user).strip()
      machine.wait_for_unit("user@" + uid + ".service")

      with subtest("home を alice として activate する (印の警告が出ない)"):
          env = "XDG_RUNTIME_DIR=/run/user/" + uid + " DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/" + uid + "/bus"
          out = machine.succeed(as_user("env " + env + " " + home + "/activate 2>&1"))
          print(out)
          assert "OS の側の印が無い" not in out, "印の警告が出た"
          assert "OS の側の用意が足りない" not in out, "OS の側の用意が足りないと言われた"
          machine.succeed("test -e /home/" + user + "/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-hyprland-session")

      with subtest("NixOS の側 (印・項目・常駐)"):
          machine.succeed("jq -e '.features | index(\"hyprland\")' /etc/strata/host.json")
          entry = "${nodes.machine.services.displayManager.sessionData.desktops}/share/wayland-sessions/strata-hyprland.desktop"
          exec_line = machine.succeed("sed -n 's/^Exec=//p' " + entry).strip()
          print("項目の Exec:", exec_line)
          assert exec_line.startswith("/nix/store/") and exec_line.endswith("/libexec/strata-hyprland-launch"), exec_line
          assert not any(c in exec_line for c in " \t\"'"), "Exec に空白か引用符がある"
          machine.succeed("test -x " + shlex.quote(exec_line))

      with subtest("ログイン画面を再起動して、自動ログインで Hyprland に入る"):
          # 実機は、home を当ててから (ログアウトして) 入り直す。linger で残った古いユーザの systemd (D-Bus の
          # 起動の登録を activate より前に読んだもの) を引きずらないよう、入り直しと同じ状態にする
          machine.succeed("systemctl stop user@" + uid + ".service")
          machine.succeed("systemctl restart display-manager.service")
          machine.wait_until_succeeds("pgrep -u " + user + " -f '[H]yprland --watchdog'", timeout=300)
          machine.wait_for_file("/run/user/" + uid + "/wayland-1")
          machine.wait_until_succeeds(as_user("env XDG_RUNTIME_DIR=/run/user/" + uid + " systemctl --user is-active hyprland-session.target"), timeout=120)

      with subtest("NixOS の側の常駐 (udisks2・gcr-ssh-agent)"):
          machine.wait_until_succeeds("systemctl is-active udisks2.service", timeout=60)
          machine.wait_until_succeeds(as_user("env XDG_RUNTIME_DIR=/run/user/" + uid + " systemctl --user is-active gcr-ssh-agent.socket"), timeout=60)

      with subtest("セッションの判定 (tests/session/verify.sh)"):
          code, out = machine.execute(as_user("env WTYPE=" + wtype + " ZENITY=" + zenity + " bash " + verify + " 2>&1"))
          print(out)
          machine.screenshot("hyprland")
          assert code == 0, "verify.sh に否の項目がある"
    '';
}
