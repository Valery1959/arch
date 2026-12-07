#!/bin/bash

script_dir=$(cd $(dirname $0); pwd -P)

source $script_dir/../utils.sh

run mkdir -p $HOME/.local/share/konsole
run rsync -lvrpt $script_dir/config/konsole $HOME/.local/share

run $script_dir/install_konsole_profiles.sh

exit 0
