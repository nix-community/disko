{
  pkgs ? import <nixpkgs> { },
  ...
}:
let
  # Skips building the disko script, --dry-run only prints the command
  fakeNixBuild = pkgs.writeShellScriptBin "nix-build" ''
    mkdir -p "$TMPDIR/script/bin"
    touch "$TMPDIR/script/bin/disko-script"
    echo "$TMPDIR/script"
  '';
in
pkgs.runCommand "cli-yes-wipe-all-disks" { nativeBuildInputs = [ fakeNixBuild ]; } ''
  dryRun() {
    bash ${../disko} --dry-run "$@" ${../example/simple-efi.nix} | tail -n1
  }

  script="$TMPDIR/script/bin/disko-script"
  for mode in destroy destroy,format,mount; do
    echo "checking mode $mode"
    [[ $(dryRun --mode "$mode") = "$script" ]]
    [[ $(dryRun --mode "$mode" --yes-wipe-all-disks) = "$script --yes-wipe-all-disks" ]]
  done

  # These modes don't ask for confirmation
  for mode in format mount unmount format,mount; do
    echo "checking mode $mode"
    [[ $(dryRun --mode "$mode" --yes-wipe-all-disks) = "$script" ]]
  done

  touch $out
''
