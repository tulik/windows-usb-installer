# Windows 10/11 USB Installer Creator (macOS)

This project provides a macOS shell script that creates a **UEFI-bootable Windows 10 or Windows 11 USB installer** using a standard Microsoft ISO image.

It does **not** rely on `dd`, avoids NTFS drivers, and works natively with **GPT + FAT32** by splitting the large `install.wim` into FAT32-safe `.swm` files.
## Requirements
* `wimlib-imagex`
* `rsync`
* A USB drive (8 GB or larger)
* **A valid Windows ISO containing `install.wim` see [Microsoft Software Download Windows 10 page](https://www.microsoft.com/en-us/software-download/windows10)**
  * *Note: ISOs created via the "Media Creation Tool" often contain `install.esd`. These are NOT supported. You must download the ISO directly from Microsoft (select "Confirm" manually on the download page usually provides the .wim version).*

## Usage

1. Save the script as `usb-creator.sh` and make it executable:
   ```bash
   git clone https://github.com/tulik/windows-usb-installer
   cd windows-usb-installer
   chmod +x usb-creator.sh
   ```

2. Identify your USB drive device ID:
   ```bash
   diskutil list
   ```
   *(Look for `/dev/disk2`, `/dev/disk3`, etc. Make sure it is the external, physical disk, not a synthesized APFS container).*

3. Run the script:
   ```bash
   ./usb-creator.sh /dev/diskN /path/to/Windows.iso
   ```

   **Example:**
   ```bash
   ./usb-creator.sh /dev/disk4 ~/Downloads/Win11_English_x64v1.iso
   ```

## Troubleshooting

### hdiutil: attach failed - Resource busy
If `diskutil` fails to unmount the disk, it is usually because Spotlight or Finder is scanning it.
1. Eject the USB physically.
2. Re-insert it.
3. Run the script immediately.

### "wimlib-imagex: command not found
Ensure you installed the library: `brew install wimlib`.

## License

MIT License.

