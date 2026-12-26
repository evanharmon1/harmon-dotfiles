# Setting up a new Mac

A checklist for taking a Mac from a fresh macOS install to a working machine.
It came from the retired harmon-ops repository, whose `bootstrapMac.sh` and
`setupMac.sh` are replaced by the commands in
[Bootstrap](#bootstrap-homebrew-dotfiles-packages) below.

This repository is public. Copy this file into a private note to tick items
off, and keep anything specific to one machine out of the copy here.

## Install macOS from scratch

- [ ] Erase the Mac with Erase Assistant:
  https://support.apple.com/guide/mac-help/erase-and-reinstall-macos-mh27903/mac
- [ ] On an Intel Mac older than the T2 Security Chip, create bootable media
  for the macOS version you want: https://support.apple.com/en-us/HT201372
- [ ] Full name and account name: use the same short account name as on the
  other Macs, so home-directory paths match across machines
  - [ ] Recover password from iCloud option: no
- [ ] FindMy: yes
- [ ] Location Services: yes
- [ ] Analytics: no
- [ ] Screentime: yes
- [ ] Siri: yes
- [ ] Improve Siri: no
- [ ] FileVault encryption: yes
  - [ ] Recover password from iCloud option: no
  - [ ] Store the FileVault recovery key in the password manager. Keep it
    locally until 1Password is installed in a later step.
- [ ] Apple Pay: yes
- [ ] Appearance: Auto (server: dark)

## Sign in to iCloud and start syncing

- [ ] All on, including keychain
- [ ] iCloud Drive: Sync desktop and documents: yes
- [ ] Optimize Mac Storage: yes if the OS drive is small, no if you want
  iCloud replicated to the machine
- [ ] Find My Mac: yes
- [ ] Private relay: yes
- [ ] Advanced Data Protection: yes
- [ ] Access iCloud Data on the Web: yes, but consider turning it off later

## Mac App Store, Amphetamine and remote access

- [ ] Sign in to the Mac App Store
- [ ] Install Amphetamine and turn it on indefinitely, so the Mac stays
  reachable until setup is mostly done
- [ ] Install Screens Connect and get remote access working, so you can check
  on progress from anywhere

## Bootstrap: Homebrew, dotfiles, packages

Run these in Terminal, in order. Several ask for the Mac password.

### 1. Name the machine

- [ ] Set the three names. The second and third cannot contain spaces.

```sh
sudo scutil --set ComputerName "<Friendly Name>"
sudo scutil --set HostName "<HostName>"
sudo scutil --set LocalHostName "<HostName>"
dscacheutil -flushcache
```

### 2. Install Apple updates and Homebrew

- [ ] Install pending Apple software updates, and restart if asked:

```sh
softwareupdate --install --all
```

- [ ] Install Homebrew. It installs the Xcode command line tools, and git
  with them. If you need them first: `xcode-select --install`.

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

- [ ] Put `brew` on `PATH` for this shell. On an Intel Mac the path is
  `/usr/local/bin/brew`.

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
```

### 3. Set up 1Password

One of the dotfile templates reads a secret from 1Password while chezmoi
renders it, so `chezmoi diff` and `chezmoi apply` fail until the `op` command
works.

- [ ] Install 1Password and its command line tool:

```sh
brew install --cask 1password 1password-cli
```

- [ ] Open 1Password and sign in: `open -a 1Password`
- [ ] In 1Password, turn on Settings → Developer → Integrate with 1Password
  CLI
- [ ] Confirm the shell can reach it: `op vault list`

### 4. Apply the dotfiles

- [ ] Install the tools the next steps need, and sign in to GitHub. Git
  pushes authenticate through `gh`.

```sh
brew install chezmoi gh go-task
gh auth login
```

- [ ] Clone this repository to `~/git`, beside the other harmon-platform
  repositories:

```sh
mkdir -p ~/git
git clone https://github.com/evanharmon1/harmon-dotfiles.git ~/git/harmon-dotfiles
```

- [ ] Tell chezmoi where its source is. `~/.config/chezmoi/chezmoi.toml` is
  per-machine and is not managed by this repository. Use the full path to the
  clone:

```toml
sourceDir = "/Users/<account>/git/harmon-dotfiles"

[git]
    autoCommit = true
    autoPush = true
```

- [ ] Review what chezmoi will write, then apply it:

```sh
chezmoi diff
chezmoi apply
```

This deploys the shell configuration, `~/Brewfile`, and the scripts in
`~/.local/bin`, `updateMac.sh` among them.

### 5. Install packages

- [ ] Edit `~/Brewfile` for this machine first: delete what it should not
  have. The file lists everything installed on the Mac that last ran
  `updateMac.sh`, which is more than a server or a spare laptop needs.
- [ ] Install it. This takes a long time and asks for the password more than
  once, so check on it.

```sh
caffeinate -disu brew bundle --file="$HOME/Brewfile"
```

- [ ] Install this repository's git hooks. `updateMac.sh` and every
  `chezmoi re-add` commit and push to this public repository, and the
  pre-push hook is what scans those commits for secrets first. A fresh clone
  has no hooks until this runs:

```sh
cd ~/git/harmon-dotfiles && task install:hooks
```

### 6. Finish the shell

The managed `.zshrc` loads oh-my-zsh and two plugins that are not part of it.

- [ ] Install oh-my-zsh, keeping the `.zshrc` chezmoi already wrote:

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
```

- [ ] Install the two plugins:

```sh
git clone https://github.com/zsh-users/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
```

- [ ] Open a new terminal window and confirm the prompt loads without errors.

### 7. Restore app settings

Mackup keeps app settings in iCloud. `~/.mackup.cfg` came with the dotfiles.

- [ ] Wait until iCloud Drive has finished downloading its `Mackup` folder.
- [ ] Copy that folder aside first, in case the restore goes wrong:

```sh
backup="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Backups/Mackup Backups/$(hostname -s)/$(date +%F)"
mkdir -p "$backup"
cp -R "$HOME/Library/Mobile Documents/com~apple~CloudDocs/Mackup" "$backup/"
```

- [ ] Restore:

```sh
mackup restore
```

### 8. Run updateMac.sh

- [ ] Install any remaining Apple updates and restart if needed:
  `softwareupdate --install --all --restart`
- [ ] To get Pushover notifications from `updateMac.sh`, create
  `~/.config/updateMac/env` as described in [update-mac.md](update-mac.md#notifications)
- [ ] Run it. Logging is automatic.

```sh
updateMac.sh
```

- [ ] Check the result: `cat ~/.log/updateMac/status.txt`. See
  [update-mac.md](update-mac.md) for what counts as a failure.
- [ ] Add `~/.local/bin` to Raycast's script directories (Settings →
  Extensions → Script Commands → Add Directories), so `updateMac.sh` can be
  run from Raycast.

## Dropbox

- [ ] Install from https://www.dropbox.com/install, which skips the browser
  sign-in
- [ ] Selective Sync: only the folders this Mac needs for now
- [ ] How Dropbox syncs to this Mac: Local for now, then Online-only
  - Local downloads everything all the time, whether it is used or not. Use
    it to replicate to this Mac.
  - Online-only downloads a file when you open it. It may then stay local.

### Dropbox app settings

- [ ] Make sure the newer Dropbox client is installed, the one you upgrade to
  inside the app so it works with newer Apple security
- [ ] Backup: no. Dropbox backup may not be end-to-end encrypted with a key
  the user controls.
- [ ] Verify when deleting off of Dropbox: no
- [ ] Share screenshots and recordings using Dropbox: no (use CleanShot X)
- [ ] Upload Photos: no
- [ ] Ask to back up connected external drives: no
- [ ] Smart sync: no

## Peripherals

- [ ] Keyboards
- [ ] Mice
- [ ] Printers
  - [ ] Test print
- [ ] Apple Software Update
  - [ ] Turn on automatic update and install for everything: security, macOS
    and App Store

## Apple settings to set by hand

### Storage Management.app

- [ ] Store in iCloud
  - [ ] Desktop and Documents
  - [ ] Photos
- [ ] Empty Trash automatically

### Settings > General

- [ ] Appearance: Auto
- [ ] Accent Color: Multicolor
- [ ] Scroll bars: automatic, and jump to position
- [ ] Recent items: 50
- [ ] Close windows when quitting an app: no

### Settings > Desktop & Screensaver

- [ ] Screensaver
  - [ ] Start after 20 minutes

### Settings > Dock & Menu Bar

- [ ] Double click window title bar to zoom
- [ ] Battery: show percentage, in menubar and control center
- [ ] Spotlight: Show in menubar: no
- [ ] Siri: Show in menubar: no
- [ ] Time Machine: Show in menubar: yes, if doing Time Machine
- [ ] Clock > Date: Show day of week, show date, show am/pm
- [ ] Add Downloads folder to Dock
  - [ ] Sort by: Date Added
  - [ ] Display as: Folder
  - [ ] View Content as: Grid

### Settings > Mission Control & Spaces

- [ ] Auto rearrange spaces: no

### Settings > Notifications & Focus

- [ ] Allow notifications
  - [ ] When display is sleeping: no
  - [ ] When display is locked: yes
  - [ ] When mirroring or sharing display: no

### Settings > Internet Accounts

- [ ] Google
  - [ ] Google Mail only, not calendar and the rest

### Settings > Wallet & Apple Pay

- [ ] Set up cards

### Settings > Users & Groups

In general it is easier to make most people admins. Otherwise they cannot
even restart the computer.

- [ ] Enable the guest account if visitors might want to use it

### Settings > Accessibility

- [ ] Zoom: Use scroll gesture with modifier keys to zoom: ctrl
- [ ] Pointer Control: Mouse & Trackpad: Spring loaded delay: second shortest
- [ ] Hot Corners?

### Settings > Extensions & Services

- [ ] Enable pretty much everything
- [ ] Create "Open in..." extensions with Automator
  ([Open anything in VS Code using a macOS quick action](https://www.jimbobbennett.io/open-anything-in-vs-code-using-a-macos-quick-action/))
  - [ ] Open in VS Code
    - Workflow receives current files or folders in any application
    - Run Shell Script
    - Pass input as arguments
    - `open -n -b "com.microsoft.VSCode" --args "$@"`
  - [ ] Open in VS Code Insiders
    - Workflow receives current files or folders in any application
    - Run Shell Script
    - Pass input as arguments
    - `open -n -b "com.microsoft.VSCodeInsiders" --args "$@"`
- [ ] Install Brett Terpstra's tools
  - [ ] [Markdown Service Tools](https://brettterpstra.com/projects/markdown-service-tools/)
  - [ ] [SearchLink](https://brettterpstra.com/projects/searchlink/)
  - [ ] [URL Preview](https://brettterpstra.com/projects/url-preview/)
  - [ ] Gather?
  - [ ] Via Homebrew now?

### Settings > Security & Privacy

- [ ] Require password 5 seconds after sleep or screen saver
- [ ] Use Apple Watch to unlock Mac
- [ ] FileVault on

### Settings > Software Update

- [ ] Turn on everything automatic

### Settings > Network

- [ ] Turn off auto join for alternate networks. Otherwise the Mac connects
  to them sometimes.
- [ ] Drag to arrange networks in order of preference
- [ ] Show Wi-Fi in menubar

### Settings > Bluetooth

- [ ] Show Bluetooth in menubar

### Settings > Sound

- [ ] Show Sound in menubar: always
- [ ] Play feedback when volume is changed: no

### Settings > Touch ID

- [ ] Enable everything
- [ ] Add other fingers

### Settings > Keyboard

- [ ] Key Repeat and Delay Until Repeat: fastest and shortest
- [ ] Text Expansion
  - [ ] Keep the main ones in sync with TextExpander. Both can be active, and
    the Apple ones work in any application on iOS.
- [ ] Enable Dictation
- [ ] Show input menu in menubar
- Karabiner. The dotfiles carry its configuration.
  - Treat each external keyboard as the same system keyboard, so both can be
    used at once
  - CapsLock > Esc
  - CapsLock (held down) > quasi-hyper key (Ctrl-Opt-Cmd)
  - Esc > CapsLock

### Settings > Trackpad

- [ ] No tap to click?
- [ ] Click: light
- [ ] Tracking speed: third to fastest
- [ ] Swipe between full screen apps: 4 fingers
- [ ] Disable Mission Control swipe
- [ ] Disable App Expose swipe
- [ ] Disable Launchpad swipe

### Settings > Display

- [ ] Automatically adjust brightness
- [ ] True Tone
- [ ] Refresh Rate: ProMotion
- [ ] Night Shift?

### Settings > Printer

- [ ] Add printers

### Settings > Battery

- [ ] Prevent computer from sleeping automatically when display is off: yes
- [ ] Wake for network: always on
- [ ] Hard drives to sleep: probably not for servers, yes otherwise?
- [ ] Turn display off: 45 minutes on power, 30 minutes on battery
- [ ] Set UPS shutdown thresholds if using a UPS. Both on is safer: two
  thresholds are redundant, and the 8 minutes usually leaves the Mac enough
  time to finish shutting down.
  - [ ] Turn off when 8 minutes remain
  - [ ] Turn off when 5% remains

### Settings > Date & Time

- [ ] Set date and time automatically
- [ ] Set timezone automatically
- [ ] Show day of week and date in menu bar

### Settings > Sharing

- [ ] In general keep everything off unless you need it on, for example to
  set up Screens or to share files for a while. Then turn it off again.
- [ ] AirPlay Receiver: yes
- [ ] Content caching: on for servers, off for laptops

### Finder

- [ ] Add the shared Downloads folder in Dropbox to the Finder sidebar and
  remove the system Downloads folder

### Safari

- [ ] Set downloads to the shared Downloads folder in Dropbox

### Notification Center widgets

- [ ] Tomorrow
- [ ] Weather
- [ ] Batteries (fadel.io)
- [ ] Deliveries

### Messages

- [ ] Messages in iCloud: enable in the Messages app
- [ ] Enable photo sharing?

## Apps that are not in Homebrew

- [ ] [Markdown Service Tools](https://brettterpstra.com/projects/markdown-service-tools/)
- [ ] [Aeon Timeline](https://timeline.app/download/)
- [ ] [TextSniper](https://textsniper.app/api/downloads/mac-latest)
- [ ] [Squash](https://www.realmacsoftware.com/download/squash/)
- [ ] [TextSoap](https://textsoap.com/mac/)
- [ ] [Amphetamine Enhancer](https://github.com/x74353/Amphetamine-Enhancer/raw/master/Releases/Current/Amphetamine%20Enhancer.dmg)
- [ ] [Copy'em Helper](https://apprywhere.com/ce-helper.html)
- [ ] MacGPT
- [ ] MacBing
- [ ] Readwise, Reader and the extension

### Archived (do not install, or reevaluate)

- [ ] [MailSuite](https://smallcubed.com/)

## App settings

### Open every application

- [ ] Register licenses, if necessary
- [ ] Log in and set up sync, if necessary
- [ ] Accept or deny notifications
- [ ] Start at login, if necessary
- [ ] Install browser extensions, if necessary

### Make web apps local with Fluid.app or Unite.app

- [ ] Google Voice, and add it to the Dock after Slack
- [ ] Google Meet, and add it to the Dock after Google Voice
- [ ] Jira (work)
- [ ] Confluence (work)

### Apple Mail

- [ ] Set Mailbox behaviors (archive, draft folders and so on)

### iTerm

- Handled by Mackup

### Warp

- Handled by Mackup?

### Editors

- [ ] VS Code: install command line tools
- [ ] VS Code Insiders: install command line tools
- [ ] TextMate: install command line tools
- [ ] Nova: install command line tools
- [ ] BBEdit: install command line tools

### 1Password

- [ ] Safari extension
- [ ] Firefox extension
- [ ] Google Chrome extension
- [ ] Menubar app
- [ ] Disable the Conceal passwords setting
- [ ] Unlock with Touch ID
- [ ] Unlock with Apple Watch

### Things

- [ ] Enable Things Cloud

### Google Chrome

- [ ] Set downloads to the shared Downloads folder in Dropbox
- [ ] Sign in to the Google account and set up syncing

### Firefox

- [ ] Set downloads to the shared Downloads folder in Dropbox
- [ ] Sign in to the Firefox account and set up syncing

### Raycast

- [ ] Configure extensions, or does Mackup handle them?

### Drafts

- [ ] Install extensions (synced with iCloud), such as Append to Obsidian

### Banktivity

- [ ] Set up sync to the `Local` folder

### OBS

- [ ] Set up the OBS profile

### Bunch

- [ ] Make sure bunches are working correctly

### WriteRoom

- [ ] Install themes
  - [ ] [Download them](https://blog.hogbaysoftware.com/tagged/writeroomtheme)
  - [ ] Copy them to
    `~/Library/Containers/com.hogbaysoftware.WriteRoom.mac/Data/Library/Application Support/WriteRoom/Themes`
  - [ ] Set the default theme to SolarizedDarkWriteRoomTheme

### Yoink

- [ ] Configure extensions, services and behavior

## Fonts

- [ ] Set iTerm and the VS Code terminal to a Powerline font. The fonts come
  from the Brewfile, and Mackup restores the iTerm and VS Code settings.

## Default "open with" apps

If `duti` did not set these, use the SwiftDefaultApps preference pane to fill
the gaps. If neither works, open the file type's Get Info panel in Finder and
use Open with > Change All.

- [ ] VS Code: py, js, ts, go, java and other serious programming
- [ ] VS Code Insiders:
  - [ ] shell and git editor
- [ ] Nova: general text or no extension, config files, git, bash scripting,
  sh, dotfiles
  - [ ] txt
  - [ ] pem
  - [ ] pub
  - [ ] ini
  - [ ] xml
  - [ ] yaml
  - [ ] json
  - [ ] diff
  - [ ] conf
  - [ ] old
  - [ ] plist
  - [ ] log
  - [ ] csv
  - [ ] bunch
- [ ] Typora: md
- [ ] Transmit: ftp
- [ ] Mail: email
- [ ] VLC: multimedia (mov, mp4, aac, mkv and so on)

## Custom hotkeys

- [ ] Use the CustomShortcuts app when you can
- [ ] Set the hotkeys recorded in the "Custom Apple Hotkeys" note

## Browser extensions

For Safari, Firefox, Chrome and the rest.

- [ ] 1Password
- [ ] LastPass
- [ ] SuperAgent
- [ ] DarkReader
- [ ] StopTheMadness
- [ ] Hush
- [ ] Choosy
- [ ] IINA
- [ ] Downie
- [ ] Vinegar
- [ ] Diigo?
- [ ] JetBrains?
- [ ] AdBlock (non-Safari)?
- [ ] React Developer Tools?

## Open at login

- [ ] Bartender
- [ ] Batteries
- [ ] BeFocused
- [ ] Duplicati?
- [ ] Fantastical?
- [ ] FastScripts?
- [ ] LaunchBar?
- [ ] Mission Control Plus
- [ ] Mobile Mouse Server
- [ ] Music
- [ ] Noizio
- [ ] Workspaces?
- [ ] Bunch
- [ ] 1Password
- [ ] Amphetamine
- [ ] Backtrack
- [ ] BetterTouchTool
- [ ] Cardhop
- [ ] Copy'em
- [ ] Dropbox
- [ ] Google Voice
- [ ] Mail
- [ ] Messages
- [ ] Raycast
- [ ] Slack
- [ ] TextExpander
- [ ] Things
- [ ] ForkLift
- [ ] OBS
- [ ] TaskPaper
- [ ] Obsidian
- [ ] Session
- [ ] Yoink

## SSH keys, VPN and certificates

`~/.ssh` is never managed by this repository. Set it up by hand on each
machine.

### Generate SSH keys with a passphrase in `~/.ssh`

ed25519 is newer and better, but some hosts do not accept it by default.

- [ ] `ssh-keygen -t ed25519 -f ~/.ssh/id_personal -C "id_personal"`
- [ ] `ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_personal_rsa -C "id_personal_rsa"`
- [ ] `ssh-keygen -t ed25519 -f ~/.ssh/id_<work_name> -C "id_<work_name>"`
- [ ] `ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_<work_name>_rsa -C "id_<work_name>_rsa"`
- [ ] Save them in 1Password

### Add the keys to the Apple keychain

This avoids re-entering the passphrase.

- [ ] `ssh-add --apple-use-keychain ~/.ssh/id_personal`
- [ ] `ssh-add --apple-use-keychain ~/.ssh/id_personal_rsa`
- [ ] `ssh-add --apple-use-keychain ~/.ssh/id_<work_name>`
- [ ] `ssh-add --apple-use-keychain ~/.ssh/id_<work_name>_rsa`

### Add hosts to `~/.ssh/config`

For example:

```text
# GitHub.com - Personal
Host github.com
  PreferredAuthentications publickey
  IdentityFile ~/.ssh/id_personal
```

### VPN and certificates

- [ ] Install VPN profiles and any certificates this machine needs

## Backup

- [ ] Backblaze or Duplicati
- [ ] Dropbox backup feature
- [ ] Time Machine
- [ ] SuperDuper
- [ ] Carbon Copy Cloner
