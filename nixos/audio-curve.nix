# Windows-like volume curve, shared by `winvol` (volume-curve.nix) and the
# Quickshell volume service (quickshell.nix writes it into Audio.qml):
#   system volume = (windows% / 100) ^ exponent
#
# Fitted from phone recordings (Windows 18% ~= Linux 35%). Raise the exponent
# toward 1.0 to make low percentages quieter, lower it to make them louder.
{
  exponent = "0.62";
}
