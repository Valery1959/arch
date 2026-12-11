#!/bin/bash
# 1. qemu-img convert
#    Shut the VM down and copy the image clusters that are all zeros are left out.
#    Space freed by deleting files is recovered only if it was zeroed inside the guest first.
# 2. virt-sparsify. Part of guestfs-tools, built on libguestfs.
#    It reads the guest file systems and releases their free space, with no zeroing. The VM must be shut down.
#   - requires lvm2: sudo pacman -S lvm2
#   - could be run in place: virt-sparsify --in-place server.qcow2
#   - requires TMPDIR to be set to capable dir
#     sudo TMPDIR=/shared/tmp virt-sparsify old.qcow2 new.qcow2

run()
{
  echo "Run '$@'"; $@; [ $? -ne 0 ] && { echo "Cannot run '$@'";  exit 1; }
}

if [[ "$EUID" -ne 0 ]]; then
  echo "Please run this script with sudo."
  exit 1
fi

file="$1" # file to be converted
#disk="$2" # path to directory to store temporary files

[ -z "$file" ] && { echo "You should pass file path as a first argument"; exit 1; }
#[ -z "$disk" ] && { echo "You should pass dir to store tmp files as a second argument"; exit 1; }
[ -f "$file" ] || { echo "File $file does not exist"; exit 1; }
#[ -d "$disk" ] || { echo "Directory $disk does not exist"; exit 1; }

#store=${disk}/tmp

#[ -d "$store" ] && { echo "Directory $store already exists, please clean up"; exit 1; }

dirn="$(dirname $file)"
base="$(basename $file)"
extn="${base##*.}"
name="${base%.*}"

[[ "$extn" != "qcow2" ]] && { echo "Wrong file extension: $extn, should be qcow2"; exit 1; }

tmp=$(basename $(mktemp -u | cut -d'.' -f2)); [ -z "$tmp" ] && { echo "Cannot get tmp name"; exit 1; }

dst1=$dirn/${name}_${tmp}_1.qcow2
#dst2=$dirn/${name}_${tmp}_2.qcow2
save=$dirn/${name}_save.qcow2

run qemu-img convert -p -O qcow2 $file ${dst1}

#export TMPDIR=$store; mkdir -p $TMPDIR

#run virt-sparsify "$dst1" "$dst2"
#run virt-sparsify --compress "$dst1" "$dst2"

run mv $file $save
#run mv $dst2 $file
run mv $dst1 $file
#run rm $dst1
#run rm -rf $store

run chmod --reference=$save $file
run chown --reference=$save $file

echo "All done"
echo "File $file saved to $save"

exit 0

