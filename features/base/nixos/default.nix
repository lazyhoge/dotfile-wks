# 常に効く土台 (core ではなく中身)。ロケール・タイムゾーン・NetworkManager・nix の掃除と、
# strata.users のユーザへの zsh と networkmanager グループ。enable は付けない (nixosModules.default が読む)。
# 仕組み (core/nixos) は、flakes の有効化とアカウントを作る所だけを持つ。
{
  imports = [
    ./locale.nix
    ./networking.nix
    ./nix.nix
    ./users.nix
  ];
}
