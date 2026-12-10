#!/usr/bin/bash
###############################################################################
# Firmware Utility Tools
# Copyright (C) 2008-2022 by Thien Minh Management JS Co.
# Author: Hoang Le Minh <hlminh@cloudgate.vn>
# Last updated: 22 Oct 2022
###############################################################################
# Deploy server addresses come from a site config file that is not kept in
# git. See itd-fwcreator.conf.sample.
ITD_CONF="${ITD_FWCREATOR_CONF:-/etc/itd-fwcreator.conf}"
if [ ! -f "$ITD_CONF" ]
then
    /usr/bin/echo "Missing config file $ITD_CONF (copy itd-fwcreator.conf.sample and fill it in)"
    exit 1
fi
. "$ITD_CONF"

project_path="${PROJECT_PATH:-/data/iTC-R}"

/usr/bin/echo "#############################################################################"
/usr/bin/echo "	Uploading firmware for iThunderClouds. Please select a name:"
/usr/bin/echo "#############################################################################"
cd /export/community/Deploy/Firmware
select fwlist in * All;
do
    /usr/bin/echo You picked $fwlist \($REPLY\)
    break;
done
if [ "$fwlist" = "All" ]
then
    fwlist="AIPCE"
fi

for f in $fwlist
do
    target_path="/export/community/Deploy/Firmware/$f"
    #/usr/bin/echo "#############################################################################"
    #/usr/bin/echo "	Updating $f firmware..."
    #/usr/bin/echo "#############################################################################"
    #/usr/bin/image-creator --command=update-target --project-name='iThunderClouds-Resolute' --target-name="$f"
    /usr/bin/echo "###############################################################################"
    /usr/bin/echo "	Saving $f firmware to $target_path..."
    /usr/bin/echo "###############################################################################"
    firmware_path="/media/firmware/$f"
    image_path="$project_path/targets/$f/image/$f.img"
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
