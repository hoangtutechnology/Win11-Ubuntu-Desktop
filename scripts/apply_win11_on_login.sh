#!/usr/bin/env bash
sleep 5
if command -v gnome-extensions >/dev/null 2>&1; then
  gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com >/dev/null 2>&1 || true
  gnome-extensions enable dash-to-panel@jderose9.github.com >/dev/null 2>&1 || true
  gnome-extensions disable arcmenu@arcmenu.com >/dev/null 2>&1 || true
  gnome-extensions enable hoangtutech-menu@hoangtutechnology.github.io >/dev/null 2>&1 || true
  gnome-extensions disable ubuntu-dock@ubuntu.com >/dev/null 2>&1 || true
fi