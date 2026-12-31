{
  pkgs ? import <nixpkgs> { },
  ...
}:

(pkgs.nixos [
  ../module.nix
  ../example/simple-efi.nix
  (
    { config, ... }:
    {
      documentation.enable = false;
      system.stateVersion = config.system.nixos.release;
      disko.memSize = 2048;
      disko.checkScripts = true;

      disko.imageBuilder.extraPreInstall = ''
        touch ${config.disko.rootMountPoint}/disko-pre-install
      '';
      disko.imageBuilder.extraPostInstall = ''
        test -e ${config.disko.rootMountPoint}/disko-pre-install
        touch ${config.disko.rootMountPoint}/etc/disko-post-install
      '';
    }
  )
]).config.system.build.diskoImages
