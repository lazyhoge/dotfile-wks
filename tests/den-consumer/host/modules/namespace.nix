# strata の namespace を取り込む (strata の機能・組)。使う側だけの私的な機能は、別の namespace mine に置く (features/)。
{ inputs, ... }:
{
  imports = [
    (inputs.den.namespace "strata" [ inputs.strata ])
    (inputs.den.namespace "mine" false)
  ];
}
