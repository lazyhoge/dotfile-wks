# NixOS の VM 試験: 組 minimal (CLI だけの機械) が起動し、ユーザが git・vim・nix を使える。
# 打ち方: nix build .#test-nixos-minimal -L   (nix flake check では走らせない)
#
# 機械は tests/den-cases.nix の vm-minimal (den で組んだ機械。組 minimal・ユーザ alice。Secure Boot の shim は使わない)。
# GUI (display-manager)・日本語のロケール・NetworkManager・zsh が入っていないことも見る。
{ pkgs, denTest, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
pkgs.testers.runNixOSTest {
  name = "strata-nixos-minimal";

  nodes.machine =
    { ... }:
    {
      imports = [ denTest.den.hosts.${system}.vm-minimal.mainModule ];
    };

  testScript = ''
    machine.start()
    machine.wait_for_unit("multi-user.target")

    with subtest("ユーザが git・vim・nix を打てる (flakes が有効)"):
        machine.succeed("runuser -u alice -- git --version")
        machine.succeed("runuser -u alice -- vim --version")
        machine.succeed("runuser -u alice -- nix --version")
        machine.succeed("runuser -u alice -- nix config show experimental-features | grep -q flakes")

    with subtest("GUI が無い (display-manager の unit が無い)"):
        out = machine.succeed("systemctl list-unit-files --no-legend display-manager.service || true")
        print(out)
        assert "display-manager.service" not in out, "display-manager の unit がある"
        machine.fail("systemctl cat display-manager.service")

    with subtest("日本語のロケール・NetworkManager・zsh が入っていない"):
        locale = machine.succeed("runuser -u alice -- sh -c 'echo $LANG'").strip()
        print("LANG:", locale)
        assert "ja_JP" not in locale, "ロケールが ja_JP: " + locale
        machine.fail("systemctl cat NetworkManager.service")
        machine.fail("test -e /run/current-system/sw/bin/zsh")
  '';
}
