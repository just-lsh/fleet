# Home Immich / NixOS Photo Server Plan

## Goal

Use the existing dual-boot desktop as the first version of a private family photo server running NixOS and Immich, with storage attached through a USB DAS.

The setup should:

- Store family photos and videos locally.
- Be accessible on the home network.
- Be remotely accessible through Tailscale.
- Be easy to migrate later to a dedicated always-on NixOS home server.
- Keep the storage setup independent from the current desktop as much as possible.
- Allow future storage expansion without replacing the enclosure.
- Maintain proper backups rather than relying on RAID alone.

---

## Current Hardware

Desktop:

- Dual boot:
    - Windows on a 1 TB SSD.
    - NixOS on a separate 1 TB SSD.
- 32 GB DDR4 RAM.
- AMD CPU with more than enough performance for Immich.
- NVIDIA RTX 4060.
- ASUS ROG Crosshair VIII Impact Mini-DTX AM4 motherboard.
- NZXT H210 Mini-ITX case.

Available storage:

- Spare 4 TB 3.5-inch HDD.

The NZXT H210 technically supports a 3.5-inch HDD and the motherboard has SATA support, but the case is already crowded due to the GPU. The preferred solution is therefore external USB storage.

---

# 1. Buy a 4-Bay USB DAS

## Recommended approach

Use a USB DAS that exposes every HDD individually to Linux rather than using proprietary hardware RAID.

Preferred characteristics:

- 4 drive bays.
- Supports 3.5-inch SATA HDDs.
- JBOD / individual-drive mode.
- Linux compatibility.
- UASP support.
- SMART passthrough.
- Unique disk identifiers exposed to Linux.
- Active cooling.
- Automatic recovery after power loss.
- No proprietary software required.
- Powered externally.

## Recommended model

### TerraMaster D4-320

This is the preferred option for this setup.

Reasons:

- 4 bays.
- USB 3.2 Gen 2 / 10 Gbit/s.
- USB-C.
- Official Linux support.
- Drives are exposed individually.
- Hot-swap trays.
- Large 120 mm cooling fan.
- Suitable for later migration to another NixOS server.
- No unnecessary hardware RAID controller.

The included cable is a USB-C to USB-C 10 Gbit/s cable, so no additional cable is required for connecting it to the current motherboard.

### Budget alternative

ICY BOX IB-3640SU3.

Advantages:

- Lower price.
- 4 bays.
- Individual disks.
- Active cooling.
- USB 3.x bandwidth is still more than sufficient for mechanical HDDs.

The TerraMaster is still preferable for the long-term setup because of its newer design and official Linux support.

---

# 2. Initial Storage Layout

Start with only the existing 4 TB HDD.

Example:

```text
TerraMaster D4-320
├── Bay 1: 4 TB HDD
├── Bay 2: empty
├── Bay 3: empty
└── Bay 4: empty
        │
        │ USB-C
        ▼
Desktop running NixOS
```

The current 4 TB drive should comfortably hold the existing photo library.

Do not buy additional HDDs until more capacity is actually required.

---

# 3. Check the Existing HDD Before Use

Before making the drive the main family photo storage disk, check its health.

Install/use `smartmontools`.

Check SMART data:

```bash
sudo smartctl -a /dev/sdX
```

Run a long self-test:

```bash
sudo smartctl -t long /dev/sdX
```

After the indicated test time has elapsed:

```bash
sudo smartctl -a /dev/sdX
```

Pay particular attention to:

- Reallocated sectors.
- Pending sectors.
- Uncorrectable sectors.
- SMART overall health.
- Read/write errors.
- Power-on hours.

If the disk shows signs of failure, replace it before trusting it with the primary photo library.

---

# 4. Format the 4 TB HDD

For the initial setup, use a simple Linux-native filesystem.

Recommended:

```text
ext4
```

Reasons:

- Mature.
- Reliable.
- Simple recovery tooling.
- Minimal maintenance.
- Well suited to a single-disk photo library.

There is little benefit in using NTFS simply because the PC dual-boots. Windows should not normally access the Immich storage directly.

A possible mount point:

```text
/srv/storage
```

or:

```text
/srv/immich
```

Mount the filesystem by UUID rather than `/dev/sdX`, because Linux device names can change.

Example concept:

```nix
fileSystems."/srv/storage" = {
  device = "/dev/disk/by-uuid/...";
  fsType = "ext4";
};
```

---

# 5. Keep Immich Application Data on the SSD

Use the NixOS SSD for latency-sensitive application data.

Recommended layout:

```text
1 TB NixOS SSD
├── NixOS
├── Immich application
├── PostgreSQL
├── Redis
├── thumbnails
├── caches
└── machine-learning data

4 TB HDD in DAS
└── original photos and videos
```

PostgreSQL should stay on SSD storage.

The HDD should primarily hold large bulk media files.

---

# 6. Prevent Immich from Starting Without the DAS

This is important.

If the USB disk is disconnected but `/srv/storage` still exists as an ordinary directory, Immich could accidentally start writing media onto the system SSD.

The Immich service should therefore depend on the external filesystem mount.

Conceptually:

```text
4 TB HDD
   ↓
/srv/storage mount
   ↓
Immich may start
```

If `/srv/storage` is not mounted, Immich should fail to start.

This can be expressed declaratively through NixOS/systemd dependencies.

---

# 7. Install Immich on NixOS

There are two reasonable approaches.

## Option A: Native NixOS service

Preferred if the machine is already managed declaratively and the Immich package in the chosen nixpkgs revision is sufficiently current.

Conceptually:

```nix
services.immich = {
  enable = true;
  host = "0.0.0.0";
  port = 2283;
};
```

Advantages:

- Integrated with NixOS.
- Declarative.
- Easy to reproduce later on another NixOS machine.

Potential downside:

- Immich develops quickly and a stable nixpkgs release can occasionally lag behind upstream.

## Option B: Docker Compose

Use Immich's official Compose stack.

Advantages:

- Closely follows upstream documentation.
- Straightforward Immich-specific upgrades.
- Easier to compare against the official support documentation.

Either approach is valid.

---

# 8. Network Access

## Local network

Expose Immich only to the local network and Tailscale rather than directly exposing it to the public Internet.

Example:

```text
Phone / Laptop
      │
      │ Home LAN
      ▼
NixOS desktop
      │
      ▼
Immich
```

## Remote access

Install Tailscale directly on NixOS.

Remote connection:

```text
Phone outside home
      │
      ▼
Tailscale
      │
      ▼
NixOS server
      │
      ▼
Immich
```

Avoid opening Immich directly through router port forwarding unless there is a specific reason to do so.

Ideally firewall the Immich port so it is reachable only from:

- LAN.
- `tailscale0`.

---

# 9. Optional NVIDIA Acceleration

The RTX 4060 can be used by Immich for tasks such as:

- Machine-learning workloads.
- Face recognition.
- Smart Search.
- Video transcoding through NVENC.

This is optional.

The AMD CPU is already powerful enough for a normal family library.

GPU acceleration is most useful during large initial imports, when Immich needs to process many thousands of photos.

---

# 10. Important Limitation of the Current Dual-Boot Setup

When the PC is running Windows, the NixOS server is offline.

Therefore:

```text
Boot NixOS
   → Immich available

Reboot into Windows
   → Immich unavailable

Boot NixOS again
   → Immich available
```

This is acceptable as an initial setup.

Phones can simply upload missing photos once the server becomes available again.

The long-term goal is to move the same configuration and DAS to an always-on server.

---

# 11. Backup Strategy

RAID is not a backup.

RAID mainly protects against a physical disk failing while keeping the service available.

It does not adequately protect against:

- Accidental deletion.
- Filesystem corruption.
- Application mistakes.
- Ransomware.
- User error.
- Enclosure failure.
- Power-supply failure.
- Theft.
- Fire.

The eventual goal should be at least:

```text
Primary DAS storage
        │
        ▼
Versioned local backup
        │
        ▼
Optional encrypted off-site backup
```

## Local backup

Later, buy another large external HDD.

Use something such as:

- Borg.
- restic.

Prefer versioned backups over simple file mirroring.

For example:

```text
Primary photos
      │
      └── Borg / restic
              │
              ├── yesterday
              ├── last week
              └── last month
```

The backup disk does not necessarily need to remain permanently connected.

An offline/disconnected backup is useful protection against software mistakes and malware.

---

# 12. Why Not Use the DAS Hardware RAID?

The preferred DAS exposes all drives individually.

Example:

```text
DAS
├── HDD 1 → /dev/sda
├── HDD 2 → /dev/sdb
├── HDD 3 → /dev/sdc
└── HDD 4 → /dev/sdd
```

This is preferable to:

```text
HDDs
  ↓
Proprietary DAS RAID controller
  ↓
One logical disk
```

Advantages of letting Linux see the disks directly:

- Easier SMART monitoring.
- Better visibility into disk health.
- Easier recovery if the DAS enclosure itself fails.
- Easier migration to a different enclosure/server.
- No dependency on a proprietary RAID implementation.
- Easier storage expansion.
- Ability to use Linux-native storage technologies later.

If RAID is desired later, prefer Linux-managed options such as:

- `mdadm`.
- Btrfs.
- ZFS.

For a straightforward mirrored setup, `mdadm RAID1 + ext4` would be a simple and robust option.

---

# 13. Future Capacity Expansion

The empty DAS bays allow storage to grow incrementally.

Example:

```text
Today:
├── 4 TB
├── empty
├── empty
└── empty
```

Later:

```text
├── 4 TB
├── 12 TB
├── 12 TB
└── empty
```

There is no need to buy four identical HDDs immediately.

Potential future storage approaches include:

- Independent ext4 filesystems.
- `mdadm` RAID1.
- Btrfs.
- ZFS.
- mergerfs.
- mergerfs + SnapRAID.

Do not choose a complicated storage layout before it is actually needed.

Start simple with one ext4 drive.

---

# 14. Long-Term Migration to a Dedicated Home Server

The DAS is intended to survive the transition away from the desktop.

Future architecture:

```text
Dedicated NixOS server
├── NVMe SSD
│   ├── NixOS
│   ├── PostgreSQL
│   ├── Immich
│   ├── thumbnails
│   └── caches
│
└── USB
     │
     ▼
4-bay DAS
├── HDD
├── HDD
├── HDD
└── HDD
```

The dedicated server could also later host:

- Immich.
- Jellyfin.
- Audiobooks.
- Git repositories.
- CI jobs.
- Other home services.

To migrate:

1. Shut down Immich on the desktop.
2. Shut down the desktop.
3. Disconnect the DAS.
4. Connect it to the new NixOS server.
5. Mount the filesystems by UUID or import the Linux-managed pool/array.
6. Transfer/reproduce the NixOS Immich configuration.
7. Restore/migrate PostgreSQL as required.
8. Point Immich at the same media storage.
9. Verify the library.
10. Retire the desktop as the server.

Keeping the storage Linux-managed makes this transition much easier.

---

# 15. Extracting Photos from Old Phones and Devices

For migrating photos from 5–10-year-old devices, use an **extract first, import second** workflow.

Do not immediately upload each old phone individually into Immich.

Create a staging directory:

```text
/srv/photos-import/
├── iphone-old/
├── galaxy-s8/
├── pixel-old/
├── old-sd-card/
└── google-takeout/
```

Keep each source separate until everything has been verified.

---

# 16. Android Phone Extraction

For Android phones:

1. Connect the phone by USB.
2. Unlock the phone.
3. Select File Transfer / MTP.
4. Copy relevant directories.

Common locations:

```text
DCIM/
Pictures/
Movies/
Download/
```

Also check application-specific media directories such as WhatsApp or other messaging apps.

Copy the files without modifying them.

Do not rename, recompress or convert the images during extraction.

---

# 17. SD and microSD Cards

If an old phone or camera contains a removable SD card:

1. Remove the card.
2. Put it in a USB 3.x card reader.
3. Copy the complete relevant folder structure directly.

This is usually considerably faster and more reliable than transferring the same files through an old phone.

---

# 18. Old iPhones and iPads

Old Apple devices can be more troublesome under Linux.

Preferred approach:

1. Try normal USB extraction.
2. If Linux/iOS compatibility becomes time-consuming, stop troubleshooting.
3. Boot Windows or use a Mac.
4. Extract the originals there.

If the DAS is formatted ext4, Windows will not natively write to it.

A temporary exFAT SSD/HDD can be used:

```text
Old iPhone
    │
    ▼
Windows
    │
    ▼
Temporary exFAT disk
    │
    │ reboot into NixOS
    ▼
DAS
```

For a small number of old Apple devices, this may be substantially faster than debugging Linux/iPhone integration.

---

# 19. Google Photos / Cloud Sources

If photos exist only in Google Photos:

1. Export through Google Takeout.
2. Download the archives.
3. Extract them into a dedicated staging directory.
4. Consider using `immich-go` for importing Google Photos Takeout exports.

Example:

```text
/srv/photos-import/google-takeout/
```

If photos exist only in iCloud, download the original/full-resolution files before importing them into Immich.

---

# 20. Preserve Originals

Do not convert source files unnecessarily.

Examples:

- Keep HEIC as HEIC.
- Keep HEVC video as HEVC.
- Keep original JPEGs.
- Keep metadata.
- Keep original filenames initially.

Immich can create thumbnails/transcodes as required while leaving originals intact.

---

# 21. Verify Before Import

Before putting the extracted library into Immich:

1. Make sure every old device has been copied.
2. Compare rough file counts where possible.
3. Open random photos/videos from every source.
4. Check that timestamps and metadata appear sensible.
5. Keep the old phones untouched for now.
6. Ideally create a backup of the extracted staging directory.

Only after this verification should the old phones be wiped, sold, recycled or reused.

---

# 22. Bulk Import Into Immich

After all old devices have been extracted, import them in bulk.

Immich CLI can recursively upload a directory.

First perform a dry run:

```bash
immich upload --dry-run --recursive /srv/photos-import/
```

Then import:

```bash
immich upload --recursive /srv/photos-import/
```

Immich performs hashing and duplicate detection, which is useful because old devices often contain overlapping copies of photos.

If the directory names represent useful album names, an album-oriented import can also be considered.

---

# 23. Alternative: Immich External Library

Another option is to keep the existing filesystem hierarchy and configure it as an Immich External Library.

Conceptually:

```text
/srv/photos/
├── 2018/
├── 2019/
├── vacations/
└── family/
       │
       ▼
Immich external library scan
```

This is useful if filesystem organization is important.

For this setup, however, the regular Immich upload library is probably preferable unless maintaining a manually curated filesystem structure is a specific requirement.

---

# 24. USB Cables for Old-Device Migration

For modern USB-C Android devices, use a proper high-speed data cable.

Recommended general-purpose cable:

- USB-C to USB-C.
- USB 3.2 Gen 2.
- 10 Gbit/s.
- Around 1 m.
- USB-IF-certified if possible.

A Cable Matters USB-IF-certified 10 Gbit/s USB-C cable is a good example.

Also keep:

- USB-A to USB-C data cable.
- USB-A to Micro-USB data cable.
- Apple/MFi-certified Lightning cable for older iPhones.

Important:

A cable advertised as "100 W" or "240 W" does not automatically support high-speed data.

Many charging-focused USB-C cables carry only USB 2.0 / 480 Mbit/s data.

Look specifically for:

```text
5 Gbit/s
```

or preferably:

```text
10 Gbit/s
```

when buying a USB-C data cable.

Old phones may still be limited internally to USB 2.0 regardless of cable speed.

---

# 25. Recommended Order of Operations

## Phase 1 — Hardware

1. Buy the TerraMaster D4-320.
2. Install the existing 4 TB HDD.
3. Connect the DAS directly to the desktop using the included USB-C cable.
4. Check that NixOS sees the disk.
5. Check SMART health.
6. Run a SMART long test.
7. Format the HDD as ext4.
8. Mount it by UUID.

## Phase 2 — Server

9. Install/configure Immich.
10. Keep PostgreSQL and application data on the NixOS SSD.
11. Put original photos/videos on the DAS.
12. Configure Immich to require the DAS mount.
13. Configure Tailscale.
14. Restrict network access to LAN + Tailscale.
15. Optionally configure NVIDIA acceleration.

## Phase 3 — Existing Photo Migration

16. Create `/srv/photos-import/`.
17. Extract each old device into its own directory.
18. Use USB/MTP for Android.
19. Use direct card readers for SD cards.
20. Use Windows/macOS temporarily for troublesome Apple devices.
21. Download cloud-only Google Photos/iCloud originals.
22. Preserve original files.
23. Verify file counts, metadata and random samples.
24. Make an initial backup if possible.
25. Run an Immich CLI dry-run.
26. Bulk-import the library.
27. Let Immich perform thumbnails, metadata extraction and face recognition.
28. Verify the library in Immich.
29. Keep old devices untouched until the import and backup have been verified.

## Phase 4 — Backups

30. Add a separate backup HDD when practical.
31. Configure Borg or restic.
32. Keep versioned backups.
33. Prefer keeping at least one backup physically separate/offline.
34. Eventually add an encrypted off-site backup for irreplaceable photos if desired.

## Phase 5 — Future Expansion

35. Add larger HDDs to empty DAS bays only as capacity is needed.
36. Continue exposing drives directly to NixOS.
37. Decide on RAID/pooling only when requirements justify it.
38. If uptime becomes important, consider Linux-managed RAID1/mirroring.
39. Keep RAID and backup as separate concepts.

## Phase 6 — Dedicated Server

40. Build/buy a low-power always-on server.
41. Install NixOS on an internal NVMe SSD.
42. Move the declarative server configuration to it.
43. Shut down the desktop server.
44. Move the USB DAS to the new server.
45. Mount/import the existing storage.
46. Migrate PostgreSQL/Immich state.
47. Verify Immich.
48. Leave the DAS as the permanent bulk-storage subsystem.

---

# Final Target Architecture

```text
                    Internet
                       │
                       │ Tailscale
                       ▼
Phones / laptops ──► NixOS server
                       │
                       ├── NVMe SSD
                       │   ├── NixOS
                       │   ├── Immich
                       │   ├── PostgreSQL
                       │   ├── cache
                       │   └── thumbnails
                       │
                       └── USB-C
                            │
                            ▼
                    4-bay USB DAS
                    ├── HDD 1
                    ├── HDD 2
                    ├── HDD 3
                    └── HDD 4
                            │
                            │ scheduled backup
                            ▼
                      Backup storage
                            │
                            └── optional encrypted
                                off-site copy
```

The important design decision is to keep **compute, primary bulk storage, redundancy, and backup as separate concerns**. That allows the current desktop to be replaced later without rebuilding the entire storage system.
