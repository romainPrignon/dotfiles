include .env
export

# update path for mise
export PATH := $(HOME)/.local/share/mise/shims:$(HOME)/.local/bin:$(PATH)

###### target ######
bootstrap: bootstrap-all
install: install-system install-lib install-shell install-cli install-runtime install-pkger install-pkg install-desktop install-app install-ai
update: update-system update-shell update-cli update-runtime update-pkger update-pkg update-desktop update-app
configure: configure-system configure-shell configure-cli configure-runtime configure-pkger configure-pkg configure-desktop configure-app configure-ai configure-partner
dump: dump-desktop dump-apt
load: load-desktop load-apt
clean: clean-apt clean-docker clean-log clean-mise clean-pkg-node clean-pkg-python
purge: purge-mise

install-system: install-system-all install-system-locale install-system-tlp
install-shell: install-shell-all install-shell-bash install-shell-zsh
install-cli: install-cli-all install-cli-mise install-cli-mise-all install-cli-bin install-cli-fzf install-cli-micro install-cli-gh install-cli-ngrok
install-runtime: install-runtime-c install-runtime-node install-runtime-python install-runtime-rust install-runtime-go install-runtime-java install-runtime-kotlin install-runtime-docker install-runtime-packer install-runtime-terraform install-runtime-kubectl
install-pkger: install-pkger-pnpm install-pkger-uv install-pkger-poetry install-pkger-krew
install-pkg: install-pkg-docker install-pkg-node install-pkg-python install-pkg-krew
install-terminal: install-terminal-ghostty
install-browser: install-browser-chrome install-browser-brave
install-app: install-app-dbgate install-app-rambox install-app-stacer install-app-virtualbox install-app-vlc install-app-vscode install-app-vscode-insiders install-app-insync install-app-yaak install-app-handy
install-vscode-ext: install-vscode-ext-all install-vscode-ext-node install-vscode-ext-python install-vscode-ext-gh install-vscode-ext-ai
install-vscode-insiders-ext: install-vscode-insiders-ext-all install-vscode-insiders-ext-ai
install-ai: install-ai-all install-ai-agent install-ai-skill install-ai-copilot install-ai-gemini install-ai-cli
install-ai-cli: install-ai-cli-gemini install-ai-cli-copilot

update-shell: update-shell-bash update-shell-zsh
update-cli: update-cli-mise update-cli-bin update-cli-fzf update-cli-micro update-cli-gh
update-runtime: update-runtime-c update-runtime-node update-runtime-python update-runtime-rust update-runtime-go update-runtime-java update-runtime-kotlin update-runtime-docker update-runtime-packer update-runtime-terraform update-runtime-kubectl
update-pkger: update-pkger-pnpm update-pkger-uv update-pkger-poetry update-pkger-krew
update-pkg: update-pkg-docker update-pkg-node update-pkg-python update-pkg-krew
update-browser: update-browser-chrome update-browser-brave
update-app: update-app-dbgate update-app-rambox update-app-vlc update-app-vscode update-app-vscode-insiders

configure-system: configure-system-all configure-system-profile configure-system-locale configure-system-tlp
configure-shell: configure-shell-all configure-shell-bash configure-shell-zsh
configure-cli: configure-cli-git configure-cli-ssh configure-cli-mise configure-cli-fzf configure-cli-gh configure-cli-micro configure-cli-ngrok
configure-runtime: configure-runtime-node configure-runtime-kubectl
configure-pkger: configure-pkger-npm configure-pkger-pnpm configure-pkger-poetry
configure-pkg: configure-pkg-git-machete
configure-terminal: configure-terminal-ghostty
configure-browser: configure-browser-chrome configure-browser-brave
configure-app: configure-app-vscode configure-app-vscode-insiders
configure-ai: configure-ai-all configure-ai-commit configure-ai-copilot configure-ai-gemini

###### standalone ######

## create swap file if not already done ex: make swap size=8G
swap:
	sudo fallocate -l ${size} /swapfile
	sudo chmod 600 /swapfile
	sudo mkswap /swapfile
	sudo swapon /swapfile
	echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

## configure grub bootloader
grub:
	sudo sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' /etc/default/grub
	sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=1/' /etc/default/grub
	sudo sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="nosplash"/' /etc/default/grub
	sudo update-grub

## configure grub bootloader to use xe driver on the starlabs starfighter
xe:
	sudo sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="nosplash i915.force_probe=!7d55 xe.force_probe=7d55"/' /etc/default/grub
	sudo update-grub

## set timezone ex: make timezone tz=Europe/Paris
timezone:
	sudo timedatectl set-timezone ${tz}

## set hostname ex: make hostname name=my-hostname
hostname:
	sudo hostnamectl set-hostname ${name}
	sudo sed -i 's/127\.0\.1\.1.*/127.0.1.1\t${name}/' /etc/hosts

## run a checkup after install or configure to make sure everything works
checkup:
	bash ./scripts/checkup.sh

## slow down llm calls to use in agentic coding
llm-proxy:
	node ./scripts/llm-proxy.js

## use claude sub
llm-claude-proxy:
	node ./scripts/llm-claude-proxy.js

## switch to consumer mode just to use the codebase
consume:
	git remote set-url origin https://github.com/romainPrignon/dotfiles.git

## switch to producer mode to contribute to codebase
produce:
	git remote set-url origin git@github.com:romainPrignon/dotfiles.git

## link partner config file ex: make partner partner=...
partner:
	ln -sfn ~/Gdrive/root/home/romainprignon/.rc/${partner} ~/.partners.d/${partner}
	ln -sfn ~/Gdrive/root/home/romainprignon/.ssh/${partner} ~/.ssh/${partner}

vm-start:
	sudo modprobe -r kvm_intel kvm && VBoxManage startvm "vm-pro-romain"

###### contribute ######

## make build dist=ubuntu version=focal
build:
	docker build -t romainprignon/dotfiles:${DIST}-${VERSION} --build-arg dist=${DIST} --build-arg version=${VERSION} .

dev:
	docker run --rm -it -v ${PWD}:/home/romainprignon/.dotfiles/ romainprignon/dotfiles:${DIST}-${VERSION}

run:
	docker run --rm -it romainprignon/dotfiles:${DIST}-${VERSION}

## use to sync dotfiles to a vm with openssh-server using 2222 port
sync:
	scp -r -P 2222 ./* romainprignon@127.0.0.1:/home/romainprignon/.dotfiles/

###### bootstrap ######

bootstrap-all:
	@echo ====== bootstrap-all ======
	mkdir -p ${HOME}/app
	mkdir -p ${HOME}/bin
	mkdir -p ${HOME}/workspace
	mkdir -p ${HOME}/workspace/romainprignon
	mkdir -p ${HOME}/workspace/partners

###### install ######

install-system-all:
	@echo ====== install-system ======
	sudo apt update
	sudo apt install -y \
		coreutils \
		curl \
		git \
		locales \
		make

install-system-locale:
	@echo ====== install-system-locale ======
	sudo apt update
	sudo apt install -y locales
	$(MAKE) install-system-locale-${DIST}-${VERSION}

install-system-locale-debian-trixie install-system-locale-debian-bookworm: ;
	sudo sed -i '/^# *en_US.UTF-8 UTF-8/s/^# *//' /etc/locale.gen
	sudo sed -i '/^# *fr_FR.UTF-8 UTF-8/s/^# *//' /etc/locale.gen
	sudo locale-gen

install-system-locale-ubuntu-noble install-system-locale-ubuntu-resolute:
	sudo locale-gen en_US.UTF-8
	sudo locale-gen fr_FR.UTF-8

install-system-tlp:
	@echo ====== install-system-tlp ======
	sudo apt update
	sudo apt install -y tlp

install-lib:
	@echo ====== install-lib ======
	sudo apt update
	sudo apt install -y \
		apt-transport-https \
		apt-utils \
		build-essential \
		ca-certificates \
		smartmontools
	$(MAKE) install-lib-${DIST}-${VERSION}

install-lib-debian-trixie install-lib-debian-bookworm: ;

install-lib-ubuntu-noble install-lib-ubuntu-resolute:
	@echo ====== install-lib-ubuntu ======
	sudo apt update
	sudo apt install -y \
		language-pack-en-base \
		python3-software-properties \
		software-properties-common

install-shell-all:
	@echo ====== install-shell-all ======
	mkdir -p ${HOME}/.env.d/
	touch ${HOME}/.env.d/optional
	mkdir -p ${HOME}/.alias.d/
	touch ${HOME}/.alias.d/optional
	mkdir -p ${HOME}/.cli.d/
	touch ${HOME}/.cli.d/optional
	mkdir -p ${HOME}/.completion.d/
	touch ${HOME}/.completion.d/optional
	mkdir -p ${HOME}/.functions.d/
	touch ${HOME}/.functions.d/optional
	mkdir -p ${HOME}/.partners.d/
	touch ${HOME}/.partners.d/optional

install-shell-bash:
	@echo ====== install-shell-bash ======
	[ -d ${HOME}/.bash-git-prompt/ ] || git clone https://github.com/magicmonty/bash-git-prompt.git ~/.bash-git-prompt --depth=1
	curl -sSL -o /tmp/starship.sh https://starship.rs/install.sh
	sudo sh /tmp/starship.sh

install-shell-zsh:
	@echo ====== install-shell-zsh ======
	sudo apt update
	sudo apt install -y zsh
	mkdir -p ${HOME}/.zsh/
	[ -d ${HOME}/.zsh/zsh-autosuggestions/ ] || git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git ~/.zsh/zsh-autosuggestions
	[ -d ${HOME}/.zsh/zsh-syntax-highlighting/ ] || git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.zsh/zsh-syntax-highlighting
	[ -d ${HOME}/.zsh/zsh-git-prompt/ ] || git clone --depth=1 https://github.com/olivierverdier/zsh-git-prompt.git ~/.zsh/zsh-git-prompt
	[ -d ${HOME}/.zsh/zsh-history-substring-search/ ] || git clone --depth=1 https://github.com/zsh-users/zsh-history-substring-search ~/.zsh/zsh-history-substring-search
	[ -d ${HOME}/.zsh/fzf-tab/ ] || git clone --depth=1 https://github.com/Aloxaf/fzf-tab ~/.zsh/fzf-tab

install-cli-all:
	@echo ====== install-cli-all ======
	sudo apt update
	sudo apt install -y \
		ffmpeg \
		git-extras \
		grep \
		htop \
		intel-gpu-tools \
		jq \
		mmv \
		net-tools \
		openssl \
		pv \
		shellcheck \
		sqlite3 \
		ssh \
		tar \
		tree \
		unzip \
		wget \
		wl-clipboard \
		xclip
	$(MAKE) install-cli-all-${DIST}-${VERSION}

install-cli-all-ubuntu-noble install-cli-all-ubuntu-resolute:
	@echo ====== install-cli-all-ubuntu ======
	sudo apt update
	sudo apt install -y \
		snapd

install-cli-all-debian-trixie install-cli-all-debian-bookworm: ;

install-cli-mise:
	@echo ====== install-cli-mise ======
	curl https://mise.run | sh
	mkdir -p ${HOME}/.config/mise/

install-cli-mise-all:
	@echo ====== install-cli-mise-all ======
	mise use -g act@latest
	mise use -g adr-tools@latest
	mise use -g d2@latest
	mise use -g k6@latest
	mise use -g k9s@latest
	mise use -g lazydocker@latest
	mise use -g yt-dlp@latest

install-cli-ngrok:
	@echo ====== install-cli-ngrok ======
	curl -fsSL https://bin.ngrok.com/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz | tar -xz
	mv ngrok ${HOME}/bin/ngrok

install-cli-bin:
	@echo ====== install-cli-bin ======
	curl -sSL -o /tmp/bin https://github.com/marcosnils/bin/releases/download/v0.29.2/bin_0.29.2_linux_amd64
	chmod a+x /tmp/bin
	[ -x "$$(command -v bin)" ] || /tmp/bin install github.com/marcosnils/bin

install-cli-fzf:
	@echo ====== install-cli-fzf ======
	mise use -g fzf@latest

install-cli-micro:
	@echo ====== install-cli-micro ======
	mise use -g micro@latest

install-cli-gh:
	@echo ====== install-cli-gh ======
	mise use -g gh@latest

install-cli-greywall:
	@echo ====== install-cli-greywall ======
	sudo apt install -y bubblewrap socat xdg-dbus-proxy libsecret-tools
	mise use -g github:GreyhavenHQ/greywall
	mise use -g github:GreyhavenHQ/greyproxy


install-runtime-c:
	@echo ====== install-runtime-c ======
	sudo apt update
	sudo apt install -y \
		gcc

install-runtime-node:
	@echo ====== install-runtime-node ======
	mise install node@latest
	mise install node@lts
	mise use -g node@latest

install-runtime-python:
	@echo ====== install-runtime-python ======
	mise use -g python@latest

install-runtime-rust:
	@echo ====== install-runtime-rust ======
	mise use -g rust@latest

install-runtime-go:
	@echo ====== install-runtime-go ======
	mise use -g go@latest

install-runtime-java:
	@echo ====== install-runtime-java ======
	mise use -g java@latest

install-runtime-kotlin:
	@echo ====== install-runtime-kotlin ======
	mise use -g kotlin@latest

install-runtime-docker:
	@echo ====== install-runtime-docker ======
	curl -sSL https://get.docker.com | sh
	sudo usermod -aG docker ${USER}
	sudo apt update
	sudo apt install -y docker-buildx-plugin docker-compose-plugin

install-runtime-packer:
	@echo ====== install-runtime-packer ======
	mise use -g packer@latest

install-runtime-terraform:
	@echo ====== install-runtime-terraform ======
	mise use -g terraform@latest

install-runtime-kubectl:
	@echo ====== install-runtime-kubectl ======
	mise use -g kubectl@latest

install-pkger-pnpm:
	@echo ====== install-pkger-pnpm ======
	npm install -g pnpm
	mkdir -p ${HOME}/.config/pnpm/

install-pkger-uv:
	@echo ====== install-pkger-uv ======
	mise use -g uv@latest

install-pkger-poetry:
	@echo ====== install-pkger-poetry ======
	mise use -g poetry@latest

install-pkger-krew:
	@echo ====== install-pkger-krew ======
	mise use -g krew@latest

install-pkg-docker:
	@echo ====== install-pkg-docker ======
	sg docker -c "docker pull ${DIST}:${VERSION}"
	sg docker -c "docker pull node:lts"
	sg docker -c "docker pull node:latest"
	sg docker -c "docker pull rust:latest"
	sg docker -c "docker pull python:latest"
	sg docker -c "docker pull postgres:latest"

install-pkg-node:
	@echo ====== install-pkg-node ======
	npm install -g \
		@devcontainers/cli \
		aicommits \
		depcheck \
		git-split-diffs \
		gitmoji-cli \
		http-server \
		json-server \
		lighthouse \
		npm-check-updates \
		tsx \
		zx

install-pkg-python:
	@echo ====== install-pkg-python ======
	uv tool install --force ansible
	uv tool install --force git-machete
	uv tool install --force gnome-extensions-cli
	uv tool install --force Pygments
	uv tool install --force pyinfra

install-pkg-krew:
	@echo ====== install-pkg-krew ======
	[ -x "$$(command -v kubectl-ctx)" ] || krew install ctx
	[ -x "$$(command -v kubectl-ns)" ] || krew install ns

install-desktop:
	@echo ====== install-desktop ======
	$(MAKE) install-desktop-env
	$(MAKE) install-desktop-ext
	$(MAKE) install-font
	$(MAKE) install-gnome-app
	$(MAKE) install-terminal
	$(MAKE) install-browser

install-desktop-env:
	@echo ====== install-desktop-env ======
	sudo apt update
	sudo apt install -y gdm3 gnome-shell gnome-shell-extension-manager libfuse2 wmctrl libnotify-bin
	mkdir -p ${HOME}/.config/dconf/
	mkdir -p ${HOME}/.config/gtk-3.0/
	mkdir -p ${HOME}/.config/gtk-4.0/

install-desktop-ext:
	@echo ====== install-desktop-ext ======
	bash ./scripts/install-desktop-ext.sh AlphabeticalAppGridstuarthayhurst.v46
	bash ./scripts/install-desktop-ext.sh appimage-managerignaci0.v10
	bash ./scripts/install-desktop-ext.sh dash-to-paneljderose9.github.com.v73
	bash ./scripts/install-desktop-ext.sh emoji-copyfelipeftn.v38
	bash ./scripts/install-desktop-ext.sh escape-overviewraelgc.v11
	bash ./scripts/install-desktop-ext.sh just-perfection-desktopjust-perfection.v37
	bash ./scripts/install-desktop-ext.sh unlockDialogBackgroundsun.wxggmail.com.v40
	bash ./scripts/install-desktop-ext.sh start-overlay-in-application-viewHex_cz.v14
	bash ./scripts/install-desktop-ext.sh appindicatorsupportrgcjonas.gmail.com.v66

install-font:
	@echo ====== install-font ======
	sudo apt install -y \
		font-manager \
		fonts-ancient-scripts \
		fonts-dejavu \
		fonts-droid-fallback \
		fonts-font-awesome \
		fonts-inconsolata \
		fonts-jetbrains-mono \
		fonts-liberation \
		fonts-noto-color-emoji \
		fonts-noto-mono \
		fonts-roboto \
		fonts-symbola \
		fonts-ubuntu
	$(MAKE) install-font-${DIST}-${VERSION}

install-font-ubuntu-noble install-font-ubuntu-resolute:
	@echo ====== install-font-ubuntu ======
	sudo apt update
	sudo apt install -y \
		fonts-ubuntu-console

install-font-debian-trixie install-font-debian-bookworm: ;

install-gnome-app:
	@echo ====== install-gnome-app ======
	sudo apt update
	sudo apt install -y \
		baobab \
		eog \
		evince \
		gnome-calculator \
		gnome-logs \
		gnome-screenshot \
		gnome-system-monitor \
		gnome-terminal \
		gnome-tweaks \
		krita \
		nautilus \
		obs-studio \
		synaptic
	$(MAKE) install-gnome-app-${DIST}-${VERSION}

install-gnome-app-debian-trixie install-gnome-app-ubuntu-resolute:
	@echo ====== install-gnome-app-keyd ======
	sudo apt install -y keyd

install-gnome-app-debian-bookworm: ;

install-gnome-app-ubuntu-noble:
	@echo ====== install-gnome-app-ubuntu-noble ======
	sudo add-apt-repository -y ppa:keyd-team/ppa
	sudo apt update
	sudo apt install -y keyd

install-terminal-ghostty:
	bin install https://github.com/pkgforge-dev/ghostty-appimage ${HOME}/app/
	chmod a+x ${HOME}/app/ghostty.appimage

install-browser-chrome:
	@echo ====== install-browser-chrome ======
	curl -fsSL https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o /tmp/google-chrome-stable_current_amd64.deb
	sudo dpkg -i /tmp/google-chrome-stable_current_amd64.deb
	sudo apt -f -y install

install-browser-brave:
	@echo ====== install-browser-brave ======
	curl -fsS https://dl.brave.com/install.sh | sh

install-browser-firefox:
	@echo ====== install-browser-firefox ======
	agy -p "install firefox" --dangerously-skip-permissions

install-app-dbgate:
	@echo ====== install-app-dbgate ======
	curl -fsSL -o /tmp/dbgate.deb https://github.com/dbgate/dbgate/releases/latest/download/dbgate-latest.deb
	sudo dpkg -i /tmp/dbgate.deb
	sudo apt -f -y install

install-app-rambox:
	@echo ====== install-app-rambox ======
	curl -sSL "https://api.rambox.app/download?os=linux&package=deb&version=" --output /tmp/rambox.deb
	sudo dpkg -i /tmp/rambox.deb
	sudo apt -f -y install

install-app-stacer:
	@echo ====== install-app-stacer ======
	bin install https://github.com/oguzhaninan/Stacer ${HOME}/app
	chmod a+x ${HOME}/app/stacer.appimage

install-app-virtualbox:
	@echo ====== install-app-virtualbox ======
	sudo apt update
	sudo apt install -y dkms
	$(MAKE) install-app-virtualbox-${DIST}-${VERSION}

install-app-virtualbox-debian-trixie:
	@echo ====== install-app-virtualbox-debian ======
	sudo apt update
	sudo apt install -y linux-headers-amd64
	sudo apt install -y libqt6core6t64 libqt6widgets6 libqt6gui6 libqt6dbus6 libqt6help6 libqt6printsupport6 libqt6statemachine6 libqt6xml6
	curl -fsSL -o /tmp/virtualbox.deb https://download.virtualbox.org/virtualbox/7.2.16/virtualbox-7.2_7.2.16-174877~Debian~trixie_amd64.deb
	sudo dpkg -i /tmp/virtualbox.deb
	sudo apt -f -y install

install-app-virtualbox-debian-bookworm:
	@echo ====== install-app-virtualbox-debian ======
	sudo apt update
	sudo apt install -y linux-headers-amd64
	curl -fsSL -o /tmp/virtualbox.deb https://download.virtualbox.org/virtualbox/7.2.16/virtualbox-7.2_7.2.16-174877~Debian~bookworm_amd64.deb
	sudo dpkg -i /tmp/virtualbox.deb
	sudo apt -f -y install

install-app-virtualbox-ubuntu-noble:
	@echo ====== install-app-virtualbox-ubuntu ======
	sudo apt update
	sudo apt install -y linux-headers-generic
	sudo apt install -y libqt6core6t64 libqt6widgets6 libqt6gui6 libqt6dbus6 libqt6help6 libqt6printsupport6 libqt6statemachine6 libqt6xml6
	curl -fsSL -o /tmp/virtualbox.deb https://download.virtualbox.org/virtualbox/7.2.16/virtualbox-7.2_7.2.16-174877~Ubuntu~noble_amd64.deb
	sudo dpkg -i /tmp/virtualbox.deb
	sudo apt -f -y install

install-app-virtualbox-ubuntu-resolute:
	@echo ====== install-app-virtualbox-ubuntu ======
	sudo apt update
	sudo apt install -y linux-headers-generic
	sudo apt install -y libqt6core6 libqt6widgets6 libqt6gui6 libqt6dbus6 libqt6help6 libqt6printsupport6 libqt6statemachine6 libqt6xml6
	curl -fsSL -o /tmp/virtualbox.deb https://download.virtualbox.org/virtualbox/7.2.16/virtualbox-7.2_7.2.16-174877~Ubuntu~resolute_amd64.deb
	sudo dpkg -i /tmp/virtualbox.deb
	sudo apt -f -y install

install-app-vlc:
	@echo ====== install-app-vlc ======
	sudo apt update
	sudo apt install -y vlc

install-app-vscode:
	@echo ====== install-app-vscode ======
	curl -fsSL -o /tmp/vscode.deb "https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64"
	sudo dpkg -i /tmp/vscode.deb
	sudo apt -f -y install
	mkdir -p ${HOME}/.config/Code/User/
	$(MAKE) install-vscode-ext

install-vscode-ext-all:
	@echo ====== install-vscode-ext-all ======
	code --install-extension EditorConfig.EditorConfig
	code --install-extension ctf0.macros
	code --install-extension vscode/git-tree-compare-await-1.21.0.vsix
	code --install-extension ms-vscode-remote.remote-containers
	code --install-extension ms-vsliveshare.vsliveshare
	code --install-extension oderwat.indent-rainbow
	code --install-extension PKief.material-icon-theme
	code --install-extension redhat.vscode-yaml
	code --install-extension yatki.vscode-surround
	code --install-extension hashicorp.terraform
	code --install-extension esbenp.prettier-vscode
	code --install-extension davidanson.vscode-markdownlint

install-vscode-ext-node:
	@echo ====== install-vscode-ext-node ======
	code --install-extension chakrounanas.turbo-console-log
	code --install-extension dbaeumer.vscode-eslint
	code --install-extension oxc.oxc-vscode

install-vscode-ext-python:
	@echo ====== install-vscode-ext-python ======
	code --install-extension charliermarsh.ruff
	code --install-extension ms-python.python
	code --install-extension ms-python.vscode-pylance

install-vscode-ext-gh:
	@echo ====== install-vscode-ext-gh ======
	code --install-extension GitHub.remotehub
	code --install-extension GitHub.vscode-github-actions
	code --install-extension github.vscode-pull-request-github

install-vscode-ext-ai:
	@echo ====== install-vscode-ext-ai ======
	code --install-extension ms-vscode.vscode-speech
	code --install-extension ms-vscode.vscode-speech-language-pack-fr-fr

install-app-vscode-insiders:
	@echo ====== install-insiders ======
	curl -fsSL -o /tmp/vscode-insiders.deb "https://code.visualstudio.com/sha/download?build=insider&os=linux-deb-x64"
	sudo dpkg -i /tmp/vscode-insiders.deb
	sudo apt -f -y install
	mkdir -p ${HOME}/.config/'Code - Insiders'/User/
	$(MAKE) install-vscode-insiders-ext

install-vscode-insiders-ext-all:
	@echo ====== install-vscode-insiders-ext-all ======
	code-insiders --install-extension ctf0.macros
	code-insiders --install-extension foam.foam-vscode
	code-insiders --install-extension mushan.vscode-paste-image
	code-insiders --install-extension PKief.material-icon-theme

install-vscode-insiders-ext-ai:
	@echo ====== install-vscode-insiders-ext-ai ======
	code-insiders --install-extension Google.google-antigravity

install-app-insync:
	@echo ====== install-app-insync ======
	$(MAKE) install-app-insync-${DIST}-${VERSION}

install-app-insync-debian-trixie:
	@echo ====== install-app-insync-debian ======
	curl -fsSL -o /tmp/insync.deb https://cdn.insynchq.com/builds/linux/3.9.11.60043/insync_3.9.11.60043-trixie_amd64.deb
	sudo dpkg -i /tmp/insync.deb
	sudo apt -f -y install

install-app-insync-debian-bookworm:
	@echo ====== install-app-insync-debian ======
	curl -fsSL -o /tmp/insync.deb https://cdn.insynchq.com/builds/linux/3.9.11.60043/insync_3.9.11.60043-bookworm_amd64.deb
	sudo dpkg -i /tmp/insync.deb
	sudo apt -f -y install

install-app-insync-ubuntu-noble:
	@echo ====== install-app-insync-ubuntu ======
	curl -fsSL -o /tmp/insync.deb https://cdn.insynchq.com/builds/linux/3.9.11.60043/insync_3.9.11.60043-noble_amd64.deb
	sudo dpkg -i /tmp/insync.deb
	sudo apt -f -y install

install-app-insync-ubuntu-resolute:
	@echo ====== install-app-insync-ubuntu ======
	curl -fsSL -o /tmp/insync.deb https://cdn.insynchq.com/builds/linux/3.9.11.60043/insync_3.9.11.60043-resolute_amd64.deb
	sudo dpkg -i /tmp/insync.deb
	sudo apt -f -y install

install-app-yaak:
	@echo ====== install-app-yaak ======
	curl -fsSL -o ${HOME}/app/yaak.AppImage https://yaak.app/releases/v2026.7.1/linux-x86_64/yaak_2026.7.1_amd64.AppImage
	chmod a+x ${HOME}/app/yaak.AppImage

install-app-handy:
	@echo ====== install-app-handy ======
	$(MAKE) install-app-insync-${DIST}-${VERSION}

install-app-handy-debian-trixie:
	@echo ====== install-app-handy-debian-trixie ======
	sudo apt update
	sudo apt install -t trixie-backports ydotool
	sudo usermod -aG input ${USER}
	curl -fsSL https://github.com/cjpais/Handy/releases/download/v0.10.3/Handy_0.10.3_amd64.deb -o /tmp/handy.deb
	sudo dpkg -i /tmp/handy.deb
	sudo apt -f -y install

install-ai-all:
	@echo ====== install-ai-all ======
	mkdir -p ${HOME}/.agents/

install-ai-agent:
	@echo ====== install-ai-agent ======
# 	echo installing agent a...
# 	echo installing agent b...

install-ai-skill:
	@echo ====== install-ai-skill ======
# 	echo installing skill a...

install-ai-copilot:
	@echo ====== install-ai-copilot ======
	mkdir -p ${HOME}/.copilot/

install-ai-gemini:
	@echo ====== install-ai-gemini ======
	mkdir -p ${HOME}/.gemini/config/

install-ai-cli-gemini:
	@echo ====== install-ai-cli-gemini ======
	mise use -g antigravity-cli@latest

install-ai-cli-copilot:
	@echo ====== install-ai-cli-copilot ======
	npm install -g \
		@github/copilot

###### update ######

update-system:
	@echo ====== update-system ======
	sudo apt update
	sudo apt upgrade -y

update-shell-bash:
	@echo ====== update-shell-bash ======
	[ -d ${HOME}/.bash-git-prompt/ ] && git -C ${HOME}/.bash-git-prompt pull --ff-only

update-shell-zsh:
	@echo ====== update-shell-zsh ======
	[ -d ${HOME}/.zsh/zsh-autosuggestions/ ] && git -C ${HOME}/.zsh/zsh-autosuggestions pull --ff-only
	[ -d ${HOME}/.zsh/zsh-syntax-highlighting/ ] && git -C ${HOME}/.zsh/zsh-syntax-highlighting pull --ff-only
	[ -d ${HOME}/.zsh/zsh-git-prompt/ ] && git -C ${HOME}/.zsh/zsh-git-prompt pull --ff-only
	[ -d ${HOME}/.zsh/zsh-history-substring-search/ ] && git -C ${HOME}/.zsh/zsh-history-substring-search pull --ff-only
	[ -d ${HOME}/.zsh/fzf-tab/ ] && git -C ${HOME}/.zsh/fzf-tab pull --ff-only

update-cli-mise:
	@echo ====== update-cli-mise ======
	mise self-update -y

update-cli-bin:
	@echo ====== update-cli-bin ======
	bin update

update-cli-fzf:
	@echo ====== update-cli-fzf ======
	mise upgrade fzf

update-cli-micro:
	@echo ====== update-cli-micro ======
	mise upgrade micro

update-cli-gh:
	@echo ====== update-cli-gh ======
	mise upgrade gh

update-runtime-c:
	@echo ====== update-runtime-c ======
	sudo apt update
	sudo apt install --only-upgrade -y gcc

update-runtime-node:
	@echo ====== update-runtime-node ======
	mise upgrade node

update-runtime-python:
	@echo ====== update-runtime-python ======
	mise upgrade python

update-runtime-rust:
	@echo ====== update-runtime-rust ======
	mise upgrade rust

update-runtime-go:
	@echo ====== update-runtime-go ======
	mise upgrade go

update-runtime-java:
	@echo ====== update-runtime-java ======
	mise upgrade java

update-runtime-kotlin:
	@echo ====== update-runtime-kotlin ======
	mise upgrade kotlin

update-runtime-docker:
	@echo ====== update-runtime-docker ======
	curl -sSL https://get.docker.com | sh

update-runtime-packer:
	@echo ====== update-runtime-packer ======
	mise upgrade packer

update-runtime-terraform:
	@echo ====== update-runtime-terraform ======
	mise upgrade terraform

update-runtime-kubectl:
	@echo ====== update-runtime-kubectl ======
	mise upgrade kubectl

update-pkger-pnpm:
	@echo ====== update-pkger-pnpm ======
	npm install -g pnpm@latest

update-pkger-uv:
	@echo ====== update-pkger-uv ======
	mise upgrade uv

update-pkger-poetry:
	@echo ====== update-pkger-poetry ======
	mise upgrade poetry

update-pkger-krew:
	@echo ====== update-pkger-krew ======
	mise upgrade krew

update-pkg-docker: install-pkg-docker

update-pkg-node:
	@echo ====== update-pkg-node ======
	npm update -g

update-pkg-python:
	@echo ====== update-pkg-python ======
	uv tool upgrade --all

update-pkg-krew:
	@echo ====== update-pkg-krew ======
	krew update
	krew upgrade

update-desktop:
	@echo ====== update-desktop ======
	$(MAKE) update-desktop-ext
	$(MAKE) update-gnome-app
	$(MAKE) update-browser

update-desktop-ext:
	@echo ====== update-desktop-ext ======
	gext update

update-gnome-app:
	@echo ====== update-gnome-app ======
	sudo apt update
	sudo apt install --only-upgrade -y \
		eog \
		evince \
		gnome-calculator \
		gnome-logs \
		gnome-screenshot \
		gnome-terminal \
		gnome-tweaks \
		krita \
		nautilus \
		obs-studio \
		synaptic

update-browser-chrome:
	@echo ====== update-browser-chrome ======
	sudo apt update
	sudo apt install --only-upgrade -y google-chrome-stable

update-browser-brave:
	@echo ====== update-browser-brave ======
	sudo apt update
	sudo apt install --only-upgrade -y brave-browser

update-app-dbgate: install-app-dbgate

update-app-rambox: install-app-rambox

update-app-vlc:
	@echo ====== update-app-vlc ======
	sudo apt update
	sudo apt install --only-upgrade -y vlc

update-app-vscode:
	@echo ====== update-app-vscode ======
	sudo apt update
	sudo apt install --only-upgrade -y code || $(MAKE) install-app-vscode
	code --update-extensions

update-app-vscode-insiders:
	@echo ====== update-app-vscode-insiders ======
	sudo apt update
	sudo apt install --only-upgrade -y code-insiders || $(MAKE) install-app-vscode-insiders

###### configure ######

configure-system-all:
	@echo ====== configure-system-all ======
	sudo ln -sf ${HOME}/.dotfiles/system/sysctl.conf /etc/sysctl.conf
	sudo sysctl --system

configure-system-profile:
	@echo ====== configure-system-profile ======
	ln -sf ${HOME}/.dotfiles/system/.inputrc ${HOME}/.inputrc
	ln -sf ${HOME}/.dotfiles/system/.env ${HOME}/.env
	ln -sf ${HOME}/.dotfiles/system/.profile ${HOME}/.profile

configure-system-tlp:
	@echo ====== configure-system-tlp ======
	sudo systemctl enable tlp

configure-system-locale:
	@echo ====== configure-system-locale ======
	$(MAKE) configure-system-locale-${DIST}-${VERSION}

configure-system-locale-debian-trixie configure-system-locale-debian-bookworm:
	@echo ====== configure-locale ======
	sudo update-locale LANG=en_US.UTF-8

configure-system-locale-ubuntu-noble configure-system-locale-ubuntu-resolute:
	@echo ====== configure-locale ======
	sudo update-locale LANG=en_US.UTF-8

configure-shell-all:
	@echo ====== configure-shell-all ======
	ln -sf ${HOME}/.dotfiles/shell/.alias ${HOME}/.alias
	ln -sf ${HOME}/.dotfiles/shell/.cli ${HOME}/.cli
	ln -sf ${HOME}/.dotfiles/shell/.completions ${HOME}/.completions
	ln -sf ${HOME}/.dotfiles/shell/.functions ${HOME}/.functions
	ln -sf ${HOME}/.dotfiles/shell/.partners ${HOME}/.partners

configure-shell-zsh:
	@echo ====== configure-shell-zsh ======
	ln -sf ${HOME}/.dotfiles/zsh/.zprofile ${HOME}/.zprofile
	ln -sf ${HOME}/.dotfiles/zsh/.zshrc ${HOME}/.zshrc
	ln -sf ${HOME}/.dotfiles/zsh/.zcli ${HOME}/.zcli
	ln -sf ${HOME}/.dotfiles/zsh/.zcompletions ${HOME}/.zcompletions
	yes | cp -rf ${HOME}/.dotfiles/zsh/zsh-git-prompt.sh ${HOME}/.zsh/zsh-git-prompt/zshrc.sh
	yes | cp -rf ${HOME}/.dotfiles/zsh/gitstatus.py ${HOME}/.zsh/zsh-git-prompt/gitstatus.py

configure-shell-bash:
	@echo ====== configure-shell-bash ======
	ln -sf ${HOME}/.dotfiles/bash/.bashrc ${HOME}/.bashrc
	ln -sf ${HOME}/.dotfiles/bash/Single_line_Ubuntu_Romain.bgptheme ${HOME}/.bash-git-prompt/themes/Single_line_Ubuntu_Romain.bgptheme
	ln -sf ${HOME}/.dotfiles/starship/starship.toml ${HOME}/.config/starship.toml

configure-cli-git:
	@echo ====== configure-cli-git ======
	ln -sf ${HOME}/.dotfiles/git/.gitconfig ${HOME}/.gitconfig
	ln -sf ${HOME}/.dotfiles/git/.gitignore ${HOME}/.gitignore

configure-cli-ssh:
	@echo ====== configure-cli-ssh ======
	mkdir -p ${HOME}/.ssh/
	ln -sf ${HOME}/.dotfiles/ssh/config ${HOME}/.ssh/config

configure-cli-mise:
	@echo ====== configure-cli-mise ======
	ln -sf ${HOME}/.dotfiles/mise/mise.toml ${HOME}/.config/mise/config.toml

configure-cli-fzf:
	@echo ====== configure-cli-fzf ======
	fzf --bash > fzf_completion
	sudo mv fzf_completion /etc/bash_completion.d/fzf

configure-cli-gh:
	@echo ====== configure-cli-gh ======
	gh completion -s bash > gh_completion
	sudo mv gh_completion /etc/bash_completion.d/gh

configure-cli-micro:
	@echo ====== configure-cli-micro ======
	ln -sf ${HOME}/.dotfiles/micro/env ${HOME}/.env.d/micro

configure-cli-ngrok:
	@echo ====== configure-cli-ngrok ======
	ln -sf ~/Gdrive/root/home/romainprignon/.ngrok2 ~/.ngrok2

configure-runtime-node:
	@echo ====== configure-runtime-node ======
	ln -sf ${HOME}/.dotfiles/prettier/.prettierrc ${HOME}/.prettierrc

configure-runtime-kubectl:
	@echo ====== configure-runtime-kubectl ======
	kubectl completion bash > kubectl_completion
	sudo mv kubectl_completion /etc/bash_completion.d/kubectl
	ln -sf ${HOME}/.dotfiles/kube/alias ${HOME}/.alias.d/kubectl
	ln -sf ${HOME}/.dotfiles/kube/completion ${HOME}/.completion.d/kubectl

configure-pkger-npm:
	@echo ====== configure-pkger-npm ======
	cp ${HOME}/.dotfiles/npm/env ${HOME}/.env.d/npm
	ln -sf ${HOME}/.dotfiles/npm/.npmrc ${HOME}/.npmrc
	npm completion > npm_completion
	sudo mv npm_completion /etc/bash_completion.d/npm

configure-pkger-pnpm:
	@echo ====== configure-pkger-pnpm ======
	ln -sf ${HOME}/.dotfiles/pnpm/config.yaml ${HOME}/.config/pnpm/config.yaml
	pnpm completion bash > pnpm_completion
	sudo mv pnpm_completion /etc/bash_completion.d/pnpm

configure-pkger-poetry:
	@echo ====== configure-pkger-poetry ======
	poetry config virtualenvs.in-project true
	poetry completions bash > poetry_completion
	sudo mv poetry_completion /etc/bash_completion.d/poetry

configure-pkg-git-machete:
	@echo ====== configure-pkg-git-machete ======
	git-machete completion bash > git-machete_completion
	sudo mv git-machete_completion /etc/bash_completion.d/git-machete

configure-desktop:
	@echo ====== configure-desktop ======
	$(MAKE) configure-desktop-env
	$(MAKE) configure-desktop-keyboard
	$(MAKE) configure-desktop-ext
	$(MAKE) configure-terminal
	$(MAKE) configure-browser
	$(MAKE) configure-app

configure-desktop-env:
	@echo ====== configure-desktop-env ======
	ln -sf ${HOME}/.dotfiles/gtk/gtk.css ${HOME}/.config/gtk-3.0/gtk.css
	ln -sf ${HOME}/.dotfiles/gtk/gtk.css ${HOME}/.config/gtk-4.0/gtk.css
	ln -sf ${HOME}/.dotfiles/gtk/bookmarks ${HOME}/.config/gtk-3.0/bookmarks

configure-desktop-keyboard:
	@echo ====== configure-desktop-keyboard ======
	sudo install -D -m 644 ${HOME}/.dotfiles/keyd/default.conf /etc/keyd/default.conf
	sudo systemctl enable keyd
	sudo systemctl restart keyd

configure-desktop-ext:
	@echo ====== configure-desktop-ext ======
	gnome-extensions enable AlphabeticalAppGrid@stuarthayhurst
	gnome-extensions enable appimage-manager@ignaci0
	gnome-extensions enable dash-to-panel@jderose9.github.com
	gnome-extensions enable emoji-copy@felipeftn
	gnome-extensions enable escape-overview@raelgc
	gnome-extensions enable just-perfection-desktop@just-perfection
	gnome-extensions enable unlockDialogBackground@sun.wxg@gmail.com
	gnome-extensions enable start-overlay-in-application-view@Hex_cz
	gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com

configure-terminal-ghostty:
	mkdir -p ${HOME}/.config/ghostty
	ln -sf ${HOME}/.dotfiles/ghostty/config ${HOME}/.config/ghostty/config
	ln -sfn ${HOME}/.dotfiles/ghostty/themes ${HOME}/.config/ghostty/themes

configure-browser-chrome:
	@echo ====== configure-browser-chrome ======

configure-browser-brave:
	@echo ====== configure-browser-brave ======
# 	brave-browser --app spotify
# 	brave-browser --app youtube
# 	brave-browser --app di

configure-app-vscode:
	@echo ====== configure-app-vscode ======
	ln -sf ${HOME}/.dotfiles/vscode/settings.json ${HOME}/.config/Code/User/settings.json
	ln -sf ${HOME}/.dotfiles/vscode/keybindings.json ${HOME}/.config/Code/User/keybindings.json

configure-app-vscode-insiders:
	@echo ====== configure-app-vscode-insiders ======
	ln -sf ${HOME}/.dotfiles/insiders/settings.json ${HOME}/.config/'Code - Insiders'/User/settings.json
	ln -sf ${HOME}/.dotfiles/insiders/keybindings.json ${HOME}/.config/'Code - Insiders'/User/keybindings.json

configure-ai-all:
	@echo ====== configure-ai-all ======
	ln -sfn ${HOME}/.dotfiles/agents/skills ${HOME}/.agents/skills

configure-ai-commit:
	@echo ====== configure-ai-commit ======
	cp -f ${HOME}/.dotfiles/git/.aicommits ${HOME}/.aicommits

configure-ai-copilot:
	@echo ====== configure-ai-copilot ======
	ln -sfn ${HOME}/.dotfiles/copilot/instructions ${HOME}/.copilot/instructions
	ln -sfn ${HOME}/.dotfiles/agents/agents ${HOME}/.copilot/agents

configure-ai-gemini:
	@echo ====== configure-ai-gemini ======
	ln -sfn ${HOME}/.dotfiles/agents/agents ${HOME}/.gemini/config/agents
	ln -sfn ${HOME}/.dotfiles/agents/skills ${HOME}/.gemini/skills

configure-partner:
	@echo ====== configure-partner ======
	ln -sf ~/Gdrive/root/home/romainprignon/workspace/partners/.gitconfig ${HOME}/workspace/partners/.gitconfig

###### dump ######

dump-desktop:
	@echo ====== dump-desktop ======
	dconf dump /org/gnome/nautilus/ > dconf/nautilus.dconf
	dconf dump /org/gnome/settings-daemon/ > dconf/settings-daemon.dconf
	dconf dump /org/gnome/shell/ > dconf/shell.dconf
	dconf dump /org/gnome/terminal/ > dconf/terminal.dconf
	dconf dump /org/gnome/desktop/ > dconf/desktop.dconf
	dconf dump /org/gnome/settings-daemon/plugins/media-keys/ > dconf/keybindings.dconf

dump-apt:
	@echo ====== dump-apt ======
	cp -f /etc/apt/sources.list apt/sources.list
	cp -rf /etc/apt/sources.list.d/. apt/sources.list.d/

###### load ######

load-desktop:
	@echo ====== load-desktop ======
	dconf load /org/gnome/nautilus/ < dconf/nautilus.dconf
	dconf load /org/gnome/settings-daemon/ < dconf/settings-daemon.dconf
	dconf load /org/gnome/shell/ < dconf/shell.dconf
	dconf load /org/gnome/terminal/ < dconf/terminal.dconf
	dconf load /org/gnome/desktop/ < dconf/desktop.dconf
	dconf load /org/gnome/settings-daemon/plugins/media-keys/ < dconf/keybindings.dconf

load-apt:
	@echo ====== load-apt ======
	sudo cp -f apt/sources.list /etc/apt/sources.list
	sudo cp -rf apt/sources.list.d/. /etc/apt/sources.list.d/

###### clean ######

clean-apt:
	@echo ====== clean-apt ======
	sudo apt autoremove --purge -y
	sudo apt autoclean -y
	sudo apt clean -y

clean-docker:
	@echo ====== clean-docker ======
	docker system prune -f

clean-log:
	@echo ====== clean-log ======
	sudo journalctl --vacuum-time=32d

clean-mise:
	@echo ====== clean-mise ======
	mise cache clean

clean-pkg-node:
	@echo ====== clean-pkg-node ======
	npm cache clean --force
	pnpm store prune

clean-pkg-python:
	@echo ====== clean-pkg-python ======
	pip cache purge

###### purge ######

purge-mise:
	@echo ====== purge-mise ======
	mise prune -y
