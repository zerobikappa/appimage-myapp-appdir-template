#!/bin/bash

##############################################
## Bash source setting
if [[ $KPAPP_PLUGIN_OVERLAYFS_FUSE_SOURCED -eq 1 ]];
then
    return
else
    KPAPP_PLUGIN_OVERLAYFS_FUSE_SOURCED=1
    export KPAPP_PLUGIN_OVERLAYFS_FUSE_SOURCED
fi


# only for code analysis with coc.vim
source ./kpapp-debug.sh 2>/dev/null
##############################################

#############################################
## Set fuse bin.
# Required env:
#   $UNIONFS_BIN
#
# Export env:
#   $UNIONFS_BIN
function mpPlugin_fusetool_setBin(){
    if [[ -z "$UNIONFS_BIN" ]];
    then
        UNIONFS_BIN="${APPDIR}/usr/bin/fuse-overlayfs"
    fi
}
#############################################


#############################################
## Prepare fuse mount point env variables.
# Required env:
#   $USER
#   $APPIMAGE_CACHE_DIR
#   $APPDIR
#
# Optional env:
#   $KPAPP_NAME
#
# Export env:
#   $LOWERDIR_KPAPP
#   $UPPERDIR_KPAPP
#   $WORKDIR_KPAPP
#   $MNT_KPAPP
#   $LOWERDIR_HOME
#   $UPPERDIR_HOME
#   $WORKDIR_HOME
#   $MNT_HOME
function mpPlugin_fusetool_setVar(){
    LOWERDIR_KPAPP="${APPDIR}/opt/${KPAPP_NAME}"
    LOWERDIR_KPAPP=$( readlink -m "${LOWERDIR_KPAPP}" )
    UPPERDIR_KPAPP="${APPIMAGE_CACHE_DIR}/opt/${KPAPP_NAME}"
    UPPERDIR_KPAPP=$( readlink -m "${UPPERDIR_KPAPP}" )
    WORKDIR_KPAPP="$APPIMAGE_CACHE_DIR/.workdir-app"
    # the ".unionfs" extension was defined by AppimageKit
    MNT_KPAPP="/tmp/$(basename "$APPDIR").unionfs/opt/${KPAPP_NAME}"
    MNT_KPAPP=$( readlink -m "${MNT_KPAPP}" )

    LOWERDIR_HOME="/home/$USER/"
    UPPERDIR_HOME="$APPIMAGE_CACHE_DIR/home/public_user"
    WORKDIR_HOME="$APPIMAGE_CACHE_DIR/.workdir-home"
    # the ".unionfs" extension was defined by AppimageKit
    MNT_HOME="/tmp/$(basename "$APPDIR").unionfs/home/public_user"

}
#############################################


#############################################
## Mount fuse mountpoint.
# Required env:
#   $UNIONFS_BIN
#   $UID
#   $APPDIR
#   $APPIMAGE_CACHE_DIR
#   $LOWERDIR_KPAPP
#   $UPPERDIR_KPAPP
#   $WORKDIR_KPAPP
#   $MNT_KPAPP
#   $LOWERDIR_HOME
#   $UPPERDIR_HOME
#   $WORKDIR_HOME
#   $MNT_HOME
#
# Export env:
#   $PID_KPAPP
#   $PID_HOME
#
# Result:
#   Successfully mount the fuse file system,
#   or
#   Exit.
function mpPlugin_fusetool_mount(){
    rm -rf "$WORKDIR_KPAPP"
    mkdir -p "$MNT_KPAPP" "$UPPERDIR_KPAPP" "$WORKDIR_KPAPP"

    "$UNIONFS_BIN" -o squash_to_uid=$UID,lowerdir="$LOWERDIR_KPAPP",upperdir="$UPPERDIR_KPAPP",workdir="$WORKDIR_KPAPP" "$MNT_KPAPP" || exit 1
    
    rm -rf "$WORKDIR_HOME"
    mkdir -p "$MNT_HOME" "$UPPERDIR_HOME" "$WORKDIR_HOME"

    if [[ -d "$APPDIR/home/public_user" ]];
    then
        # should also refer home/public_user directory in $APPDIR, if user also add this directory into appimage
        "$UNIONFS_BIN" -o squash_to_uid=$UID,lowerdir="$APPDIR/home/public_user":"$LOWERDIR_HOME",upperdir="$UPPERDIR_HOME",workdir="$WORKDIR_HOME" "$MNT_HOME" || exit 1
    else
        "$UNIONFS_BIN" -o squash_to_uid=$UID,lowerdir="$LOWERDIR_HOME",upperdir="$UPPERDIR_HOME",workdir="$WORKDIR_HOME" "$MNT_HOME" || exit 1
    fi
    
    PID_KPAPP="$(pgrep -a fuse-overlayfs | grep "$MNT_KPAPP" | awk '{print $1}')"
    PID_HOME="$(pgrep -a fuse-overlayfs | grep "$MNT_HOME" | awk '{print $1}')"
}
#############################################


#############################################
## Unmount fuse mountpoint.
# Required env:
#   $APPDIR:
#     Function contents "rm -rf", must ensure
#     this env variables not empty.
#   $APPIMAGE_CACHE_DIR
#     Same reason as above.
#   $PID_KPAPP
#   $PID_HOME
#
# Optional env:
#   $KPAPP_NAME
function mpPlugin_fusetool_unmount(){
    kill -9 "$PID_KPAPP"
    kill -9 "$PID_HOME"
    sleep 1
    echo "[${FUNCNAME[0]}:] umount /tmp/$(basename "$APPDIR").unionfs/opt/${KPAPP_NAME}"
    umount "/tmp/$(basename "$APPDIR").unionfs/opt/${KPAPP_NAME}"
    echo "[${FUNCNAME[0]}:] umount /tmp/$(basename "$APPDIR").unionfs/home/public_user"
    umount "/tmp/$(basename "$APPDIR").unionfs/home/public_user"
    echo "[${FUNCNAME[0]}:] removing /tmp/$(basename "$APPDIR").unionfs"
    rm -rf "/tmp/$(basename "$APPDIR").unionfs"
    # if not clean up unionfs hide files, may encounter some read file error next time.
    echo "[${FUNCNAME[0]}:] removing unionfs hidden files"
    rm -rf "$APPIMAGE_CACHE_DIR/opt/${KPAPP_NAME}"/.unionfs* >/dev/null 2>&1
    rm -rf "$APPIMAGE_CACHE_DIR/home/public_user"/.unionfs* >/dev/null 2>&1
    # fuse-overlayfs hidden files
    find "$APPIMAGE_CACHE_DIR/opt/${KPAPP_NAME}" -type f -name "*.wh.*" -exec rm -f "{}" \; >/dev/null 2>&1
    find "$APPIMAGE_CACHE_DIR/opt/${KPAPP_NAME}" -type c -exec rm -f "{}" \; >/dev/null 2>&1
    find "$APPIMAGE_CACHE_DIR/home/public_user" -type f -name "*.wh.*" -exec rm -f "{}" \; >/dev/null 2>&1
    find "$APPIMAGE_CACHE_DIR/home/public_user" -type c -exec rm -f "{}" \; >/dev/null 2>&1
}
#############################################


