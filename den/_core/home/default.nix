# 仕組みの home の分 (core)。strata.core (den/core.nix) が読む。中身 (features・profiles) の名前は知らない。
#   host-os.nix     strata.hostOs・strictHostCheck と、適用の時点の検査・印の検査・D-Bus の読み直し
#   host.nix        strata.host.requires・strata.host.provisioners (中身が自分で足す)
#   setup-host.nix  NixOS 以外の strata-setup-host
#   placeholder.nix ひな形の CHANGE-ME が残っていたら評価を止める
{
  imports = [
    ./host.nix
    ./host-os.nix
    ./placeholder.nix
    ./setup-host.nix
  ];
}
