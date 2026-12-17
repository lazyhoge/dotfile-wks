# namespace strata を作り、外へ出す (flake.denful.strata)。
# 使う側は `inputs.den.namespace "strata" [ inputs.strata ]` で取り込み、module の引数 `strata` で aspect を読む。
{ inputs, ... }:
{
  imports = [ (inputs.den.namespace "strata" true) ];
}
