#!/usr/bin/osascript

# SPDX-FileCopyrightText: © 2025 Ryan Carsten Schmidt <https://github.com/ryandesign>
# SPDX-License-Identifier: MIT

on run args
	tell application "Mariani"
		insert item 1 of args into Drive 1 of Slot 6
		activate
		reboot
	end tell
end run
