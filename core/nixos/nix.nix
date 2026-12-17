{ ... }:
{
  # flakes の有効化は押しつける (`nix run .#switch` が flake を使うので、仕組みが要る)。
  # リスト型なので利用者の値と足し合わさる。nix の掃除などの中身は features/nix-defaults/nixos.nix。
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
}
