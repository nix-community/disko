# Reference Manual: disko

## Module Options

We are currently having issues being able to generate proper module option
documentation for our recursive disko types. However you can read the available
options [here](https://github.com/nix-community/disko/tree/master/lib/types).
Combined with the
[examples](https://github.com/nix-community/disko/tree/master/example) this
hopefully gives you an overview.

### ZFS Dataset `mountpoint` Options

In `disko.devices.zpool.<pool>.datasets.<name>`, `mountpoint` appears in three
distinct places depending on the dataset `type`:

- **`datasets.<name>.mountpoint`** (`type = "zfs_fs"` only; default: `null`, see
  [`lib/types/zfs_fs.nix`](https://github.com/nix-community/disko/blob/master/lib/types/zfs_fs.nix))
  - Controls where `disko` mounts/unmounts the dataset and which NixOS
    `fileSystems.<mountpoint>` entry it generates.
  - Also sets the ZFS `mountpoint` property during dataset creation/update
    (passed to `zfs create -up` as `-o mountpoint=<path>`, and to `zfs set -u`
    on existing datasets) unless overridden by
    `datasets.<name>.options.mountpoint`.
  - When omitted (`null`), `disko` does not mount/unmount the dataset and does
    not generate a NixOS `fileSystems` entry. (If `options.mountpoint` is also
    omitted, no `-o mountpoint=...` flag is passed to `zfs create`.)
  - When set (and `options.mountpoint` is neither `"none"` nor `"legacy"`, and
    `options.canmount` is not `"off"`), `disko` mounts the dataset with
    `mount -t zfs` and adds the `zfsutil` option in both the mount command and
    the generated NixOS `fileSystems` entry.

- **`datasets.<name>.options.mountpoint`** (`type = "zfs_fs"`; ZFS dataset
  property, see
  [`lib/types/zfs_fs.nix`](https://github.com/nix-community/disko/blob/master/lib/types/zfs_fs.nix))
  - `datasets.<name>.options` maps directly to native ZFS dataset properties
    passed as `-o <key>=<value>` to `zfs create -up` (and `zfs set -u` on
    updates for non-onetime properties).
  - Takes precedence over `datasets.<name>.mountpoint` for the ZFS `mountpoint`
    property itself:
    - `"none"`: passes `-o mountpoint=none` to ZFS and disables `disko`
      mount/unmount and NixOS `fileSystems` generation even if
      `datasets.<name>.mountpoint` is set (the same suppression applies when
      `options.canmount = "off"`).
    - `"legacy"`: passes `-o mountpoint=legacy` to ZFS. If
      `datasets.<name>.mountpoint` is also set, `disko` mounts the dataset with
      `mount -t zfs` and generates the NixOS `fileSystems` entry **without**
      `zfsutil`. If `datasets.<name>.mountpoint` is omitted (`null`), `disko`
      generates neither mount steps nor `fileSystems` entries.

- **`datasets.<name>.content.mountpoint`** (`type = "zfs_volume"` only, see
  [`lib/types/zfs_volume.nix`](https://github.com/nix-community/disko/blob/master/lib/types/zfs_volume.nix))
  - `zfs_fs` datasets do not have a `content` option.
  - A `zfs_volume` (ZVOL) creates a block device at `/dev/zvol/<pool>/<name>`
    via `zfs create -V <size>`. `content.mountpoint` sets the mountpoint of the
    filesystem formatted inside that ZVOL (for example `type = "filesystem";
    format = "ext4";`), not a ZFS dataset property.

Pool-level `zpool.<pool>.mountpoint` and `zpool.<pool>.rootFsOptions` follow
the same `zfs_fs` rules via the pool's root dataset
([`lib/types/zpool.nix`](https://github.com/nix-community/disko/blob/master/lib/types/zpool.nix)).

#### Example (from [`example/zfs.nix`](https://github.com/nix-community/disko/blob/master/example/zfs.nix))

```nix
datasets = {
  # ZFS mountpoint=/zfs_fs; disko mounts with -o zfsutil and generates fileSystems."/zfs_fs"
  zfs_fs = {
    type = "zfs_fs";
    mountpoint = "/zfs_fs";
  };

  # ZFS mountpoint=none; disko skips mounting and fileSystems generation
  zfs_unmounted_fs = {
    type = "zfs_fs";
    options.mountpoint = "none";
  };

  # ZFS mountpoint=legacy; disko mounts at /zfs_legacy_fs and generates fileSystems without zfsutil
  zfs_legacy_fs = {
    type = "zfs_fs";
    options.mountpoint = "legacy";
    mountpoint = "/zfs_legacy_fs";
  };

  # ZVOL block device (/dev/zvol/<pool>/zfs_volume) formatted as ext4 and mounted at /ext4onzfs
  zfs_volume = {
    type = "zfs_volume";
    size = "10M";
    content = {
      type = "filesystem";
      format = "ext4";
      mountpoint = "/ext4onzfs";
    };
  };
};
```

## Command Line Options

```
Usage: ./disko [options] disk-config.nix
or ./disko [options] --flake github:somebody/somewhere#disk-config

With flakes, disk-config is discovered first under the .diskoConfigurations top level attribute
or else from the disko module of a NixOS configuration of that name under .nixosConfigurations.

Options:

* -m, --mode mode
  set the mode, either destroy, format, mount, format,mount or destroy,format,mount
    destroy: unmount filesystems and destroy partition tables of the selected disks
    format: create partition tables, zpools, lvms, raids and filesystems if they don't exist yet
    mount: mount the partitions at the specified root-mountpoint
    format,mount: run format and mount in sequence
    destroy,format,mount: run all three modes in sequence. Previously known as --mode disko
* -f, --flake uri
  fetch the disko config relative to this flake's root
* --arg name value
  pass value to nix-build. can be used to set disk-names for example
* --argstr name value
  pass value to nix-build as string
* --root-mountpoint /some/other/mnt
  where to mount the device tree (default: /mnt)
* --dry-run
  just show the path to the script instead of running it
* --no-deps
  avoid adding another dependency closure to an in-memory installer
    requires all necessary dependencies to be available in the environment
* --debug
  run with set -x
* --yes-wipe-all-disks
  skip the safety check for destroying partitions, useful for automation
```
