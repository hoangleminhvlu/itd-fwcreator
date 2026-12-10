#!/usr/bin/bash
###############################################################################
# Firmware Utility Tools
# Copyright (C) 2008-2026 by Thien Minh Management JS Co.
# Author: Hoang Le Minh <hlminh@cloudgate.vn>
# Last updated: 06 Oct 2026
###############################################################################
# Passwords, LDAP and deploy server addresses come from a site config file
# that is not kept in git. See itd-fwcreator.conf.sample.
ITD_CONF="${ITD_FWCREATOR_CONF:-/etc/itd-fwcreator.conf}"
if [ ! -f "$ITD_CONF" ]
then
    /usr/bin/echo "Missing config file $ITD_CONF (copy itd-fwcreator.conf.sample and fill it in)"
    exit 1
fi
. "$ITD_CONF"

/usr/bin/echo "Update firmware serial number for iThunderClouds?[yes,No]:"
read sn
if [ "$sn" = "yes" ]
then
    version=`date +%s`
    /usr/bin/echo "###############################################################################"
    /usr/bin/echo "	Current firmware version is $version"
    /usr/bin/echo "###############################################################################"
    /usr/bin/echo "$version" > firmware_version
    /usr/bin/echo "dn: $LDAP_VERSION_DN" > /tmp/update-cloupc-version
    /usr/bin/echo "changetype: modify" >> /tmp/update-cloupc-version
    /usr/bin/echo "replace: destinationIndicator" >> /tmp/update-cloupc-version
    /usr/bin/echo "destinationIndicator: $version" >> /tmp/update-cloupc-version
    /usr/bin/ldapmodify -H "$LDAP_URI" -x -w "$LDAP_BIND_PW" -D "$LDAP_BIND_DN" -f /tmp/update-cloupc-version
fi
# Project made by Project-Create-Resolute.sh.  Images used to be looked up
# under the current directory, so the script only worked when started from
# /data; the path is now fixed (override with PROJECT_PATH=...).
project_path="${PROJECT_PATH:-/data/iTC-R}"
deploy_path="/export/community/Deploy/Firmware"
if [ ! -x "$project_path/bin/bash" ] || [ ! -x "$project_path/usr/bin/mksquashfs" ]
then
    /usr/bin/echo "Error: the buildroot in $project_path is missing or incomplete. Run Project-Create-Resolute.sh first."
    exit 1
fi
# The USB image file system is made on the build server itself
if ! command -v mkfs.vfat > /dev/null
then
    /usr/bin/echo "Error: mkfs.vfat not found on this server. Install it with: sudo apt install dosfstools"
    exit 1
fi
if [ ! -d "$project_path/targets" ] || [ -z "$( /usr/bin/ls -A $project_path/targets )" ]
then
    /usr/bin/echo "Error: no targets in $project_path/targets. Create one with Project-Create-Resolute.sh (NewTarget)."
    exit 1
fi
/usr/bin/echo "###############################################################################"
/usr/bin/echo "	Creating firmware for iThunderClouds. Please select a name:"
/usr/bin/echo "###############################################################################"
cd "$project_path/targets"
select fwlist in * All;
do
    /usr/bin/echo You picked $fwlist \($REPLY\)
    break;
done

if [ "$fwlist" = "All" ]
then
    fwlist="AIPCE AIBoxE"
    #fwlist="GateWay CloudPCE WifiGateE DirectorE Director CamBoxE"
    #fwlist="DirectorE CloudPCE GateWay GateWayE WifiGateE DockerE Director CamBox CamBoxE EdgeAI EdgeAIE"
fi
for f in $fwlist
do
    target_path="$deploy_path/$f"
    #/bin/echo "#############################################################################"
    #/bin/echo "	Updating $f firmware..."
    #/bin/echo "#############################################################################"
    #/usr/bin/image-creator --command=update-target --project-name='iThunderClouds-Resolute' --target-name="$f"
    /usr/bin/echo "###############################################################################"
    /usr/bin/echo "	Creating $f firmware..."
    /usr/bin/echo "###############################################################################"
    firmware_path="/media/firmware/$f"
    image_path="$project_path/targets/$f/image/$f.img"
    if ! /usr/bin/image-creator --command=create-live-usb --project-name='iThunderClouds-Resolute' --target-name="$f" --image-name="$f.img"
    then
        /usr/bin/echo "Error: creating the $f image failed, skipping it."
        continue
    fi
    /usr/bin/echo "###############################################################################"
    /usr/bin/echo "	Saving $f firmware to $target_path..."
    /usr/bin/echo "###############################################################################"
    /usr/bin/mkdir -p $firmware_path
    /usr/bin/mkdir -p $target_path
    /usr/bin/chmod 644 $target_path/*
    /usr/bin/umount -f -l $firmware_path
    /usr/bin/mount -o loop $image_path $firmware_path
    /usr/bin/chown -R local:apache $target_path
    /usr/bin/sudo -u local /bin/cp -v $firmware_path/rootfs.img $target_path/filesystem.squashfs
    /usr/bin/sudo -u local /bin/cp -v $firmware_path/initrd0.img $target_path/initrd.gz
    /usr/bin/sudo -u local /bin/cp -v $firmware_path/vmlinuz $target_path
    /usr/bin/chmod 644 $target_path/*
    /usr/bin/chown -R local:apache $target_path
    for server in $DEPLOY_SERVERS
    do
        ( /usr/bin/nc -z -n -w5 $server $DEPLOY_SSH_PORT ) && /usr/bin/sudo -u local /usr/bin/scp -v $target_path/filesystem.squashfs $target_path/initrd.gz $target_path/vmlinuz $server:$target_path
    done
    /usr/bin/umount -f -l $firmware_path
done
/usr/bin/echo "Done"
exit 0
