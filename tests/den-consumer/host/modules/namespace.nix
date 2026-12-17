# strata の namespace を取り込む。以降、module の引数 `strata` で strata の aspect (機能・組) を読める
{ inputs, ... }:
{
  imports = [ (inputs.den.namespace "strata" [ inputs.strata ]) ];
}
