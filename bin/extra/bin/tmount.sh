#!/bin/bash

# Execute command on remote host by ssh user, and return exit status.
ssh_user()
{
   ssh -i $skey -q -oClearAllForwardings=yes $host $@; return $?
}

# Execute command on remote host by sudo user, and return exit status.
ssh_sudo()
{
   echo $r_pass | ssh -i $skey -q -oClearAllForwardings=yes $host sudo -S -p "''" $@; return $?
}

# Execute command on local host by current user, and return exit status.
run_user()
{
   $@; return $? 
}

# Execute command on local host by sudo user, and return exit status.
run_sudo()
{
   echo $l_pass | sudo -S -p '' $@; return $?
}

# Run command on local or remote host, and check exit status. Exit on failure.
# args: [ssh] [sudo] command to execute
run()
{
   [[ "$1" == ssh  ]] && local s="ssh "  && local n=$host && shift || local n=$name
   [[ "$1" == sudo ]] && local u="sudo " && shift

   echo "$n: $u$@"

   [[ "$@" =~ "reboot" ]] && local reboot_cmd=1

   if [ -z "$s" ] ; then
      if [ -z "$u" ] ; then
         run_user $@
      else
         run_sudo $@
      fi
   else
      if [ -z "$u" ] ; then
         ssh_user $@
      else
         ssh_sudo $@
      fi
   fi

   if [ $? -ne 0 ] && [ -z $reboot_cmd ] ; then
      echo "Cannot run '$@'"
      exit 1
   fi

   [ ! -z $reboot_cmd ] && sleep 1
}

get_sudo_r_pass()
{
  read -rs -p "Enter sudo password for remote user at $host: " r_pass; echo ""
  if [[ -z "$r_pass"  ]] ; then
      echo "Sorry, password should not be empty."
      get_sudo_r_pass
  fi
}

get_sudo_l_pass()
{
  read -rs -p "Enter sudo password for local user at $name: " l_pass; echo ""
  if [[ -z "$l_pass"  ]] ; then
      echo "Sorry, password should not be empty."
      get_sudo_l_pass
  fi
}

name="$(hostname -s)" # local host name

UUID=c42d2305-8867-461e-b037-2446a9d36d2e

host="$1" # remote host
mopt="$2" # mount option
pass="$3" # user's passwd at local/remote host
uuid="$4"
mdir="$5"
skey="$6"

[ -z $host ] && { echo "You should pass host as a first argument"; exit -1; }
[ -z $mopt ] && { echo "You should pass mount option as a second argument"; exit -1; }
[ -z $pass ] && pass=Assol999; r_pass=$pass; l_pass=$pass 
[ -z $pass ] && get_sudo_r_pass; l_pass="$r_pass"
[ -z $uuid ] && uuid="$UUID"
[ -z $mdir ] && mdir="/code"
[ -z $skey ] && skey="$HOME/.ssh/extra/id_ed25519"

[[ -z "$r_pass" ]] && get_sudo_r_pass 
[[ -z "$l_pass" ]] && get_sudo_l_pass 

case $mopt in
  t) # toggle $mdir mount between local and remote host, or mount on local if not mount on remote 
     if run_user mountpoint -q $mdir ; then
        ssh_user mountpoint -q $mdir && { echo "FATAL: $mdir is mount at $host and $name"; exit 1; }
        run sudo umount $mdir
        run ssh sudo mount UUID="$uuid" $mdir
     else
        ssh_user mountpoint -q $mdir && run ssh sudo umount $mdir
        run sudo mount UUID="$uuid" $mdir
     fi ;;
  m) # umount $mdir on local host if mounted, and mount $mdir on remote host, if not mount
     run_user mountpoint -q $mdir && run sudo umount $mdir
     ssh_user mountpoint -q $mdir || run ssh sudo mount UUID="$uuid" $mdir ;;
  u) # umount $mdir on local and remote hosts if mounted
     run_user mountpoint -q $mdir && run sudo umount $mdir
     ssh_user mountpoint -q $mdir && run ssh sudo umount $mdir ;;
  *) echo "unknown option: $mopt"; exit -1 ;;
esac

exit 0
