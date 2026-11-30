#!/bin/bash

LABEL="com.dw.wakeful"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
echo "wakeful uninstalled."
