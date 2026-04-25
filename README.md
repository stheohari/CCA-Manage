# CCA Manage

## Contents

- [Requirements](#requirements)
- [Project Setup](#project-setup)
- [Running the project](#running-the-project)
- [Running the test suite](#running-the-test-suite)

## Requirements

- Ruby, version `3.4.5`
  - bundler, version `2.7.2`
  - Ruby On Rails, version `8.0.x, >= 8.0.4.1`
- NodeJS, version `22.19.0`
- PostgreSQL, version `16`
- Yarn, version `1.22.22` or above
- Google Chrome (for tests)

### System Dependencies

Some of the above pieces of software depend on additional system packages or additional system 
software.

### macOS requirements

#### 1. Install Homebrew

Homebrew is the package manager for macOS. If you don't have it, install it by running:
```zsh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```
See the [Homebrew docs](https://docs.brew.sh/Installation) for more details.

#### 2. Install system dependencies

```zsh
brew install openssl@3 readline libyaml gmp autoconf
```

#### 3. Install mise (Ruby & NodeJS version manager)

```zsh
brew install mise
```

Then activate mise in your shell. Add the following to your `~/.zshrc`:
```zsh
eval "$(mise activate zsh)"
```

Reload your shell:
```zsh
source ~/.zshrc
```

#### 4. Install Ruby and NodeJS

```zsh
mise install ruby@3.4.5
mise use ruby@3.4.5
mise install node@22.19.0
mise use node@22.19.0
```

Verify the versions:
```zsh
ruby --version   # should show 3.4.5
node --version   # should show v22.19.0
```

#### 5. Install Bundler

```zsh
gem install bundler -v 2.7.2
```

#### 6. Install Yarn

```zsh
brew install yarn
```

Verify: `yarn --version` should show `1.22.22` or above.

#### 7. Install PostgreSQL 16

```zsh
brew install postgresql@16
```

Add PostgreSQL to your PATH by adding this to `~/.zshrc`:
```zsh
export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"
```

Start the PostgreSQL service:
```zsh
brew services start postgresql@16
```

#### 8. Install Google Chrome

Download and install [Google Chrome](https://www.google.com/chrome/) (required for running the test suite).

#### 9. Create the database config

From the project folder:
```zsh
cp config/database-sample.yml config/database.yml
```

#### 10. Run the setup script

```zsh
bin/setup --skip-server
```

This will install all Ruby gems, create the development and test databases, and clean temporary files.

#### 11. Install JavaScript dependencies

```zsh
yarn install
```

### Windows requirements

Windows setup uses WSL 2 (Windows Subsystem for Linux), which gives you a real Linux environment inside Windows.

#### 1. Install WSL 2

Open **PowerShell as Administrator** and run:
```powershell
wsl --install -d Ubuntu-24.04
```

Restart your computer when prompted. After reboot, Ubuntu will open and ask you to create a username and password.

#### 2. Update packages

Inside your WSL terminal:
```bash
sudo apt update && sudo apt upgrade -y
```

#### 3. Install system dependencies

```bash
sudo apt install -y curl wget ca-certificates gnupg zlib1g-dev build-essential autoconf libssl-dev libreadline-dev libyaml-dev libxml2-dev libxslt1-dev libcurl4-openssl-dev software-properties-common libffi-dev libgmp-dev rustc libpq-dev
```

#### 4. Install mise (Ruby & NodeJS version manager)

```bash
curl https://mise.run | sh
```

Add mise to your shell. Append the following to `~/.bashrc`:
```bash
eval "$(~/.local/bin/mise activate bash)"
```

Reload your shell:
```bash
source ~/.bashrc
```

#### 5. Install Ruby and NodeJS

```bash
mise install ruby@3.4.5
mise use -g ruby@3.4.5
mise install node@22.19.0
mise use -g node@22.19.0
```

Verify the versions:
```bash
ruby --version   # should show 3.4.5
node --version   # should show v22.19.0
```

#### 6. Install Bundler

```bash
gem install bundler -v 2.7.2
```

#### 7. Install Yarn

```bash
npm install -g yarn
```

Verify: `yarn --version` should show `1.22.22` or above.

#### 8. Install PostgreSQL 16

```bash
sudo apt install -y postgresql-16 postgresql-client-16
```

Start the PostgreSQL service:
```bash
sudo service postgresql start
```

Create a PostgreSQL user matching your WSL username:
```bash
sudo -u postgres createuser --superuser $(whoami)
```

> **Tip:** To start PostgreSQL automatically when WSL opens, add `sudo service postgresql start` to your `~/.bashrc`.

#### 9. Install Google Chrome

Download and install Chrome inside WSL (needed for the test suite):
```bash
wget -q -O /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
sudo apt install -y /tmp/chrome.deb
```

If it fails, run `sudo apt --fix-broken install -y` and try again.

#### 10. Clone the project and set up

Clone the repo into your WSL home directory (not `/mnt/c/`, as the Windows filesystem is slow):
```bash
cd ~
git clone <repository-url>
cd project
```

Create the database config:
```bash
cp config/database-sample.yml config/database.yml
```

Run the setup script:
```bash
bin/setup --skip-server
```

#### 11. Install JavaScript dependencies

```bash
yarn install
```

> **Note:** Use a WSL terminal (Ubuntu) for all commands. VS Code has excellent WSL support — install the [WSL extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-wsl) and open the project with `code .` from your WSL terminal.

### Ubuntu/Debian requirements

Our environment requires the following packages:
- curl
- wget
- ca-certificates
- gnupg
- zlib1g-dev
- build-essential
- autoconf
- libssl-dev
- libreadline-dev
- libyaml-dev
- libxml2-dev
- libxslt1-dev
- libcurl4-openssl-dev
- software-properties-common*
- libffi-dev
- libgmp-dev rustc

```bash
sudo apt install curl wget ca-certificates gnupg zlib1g-dev build-essential autoconf libssl-dev libreadline-dev libyaml-dev libxml2-dev libxslt1-dev libcurl4-openssl-dev software-properties-common libffi-dev libgmp-dev rustc
```
Note: `software-properties-common` isn't available on Debian 13 (Trixie), however, the project 
will run without it.

If Google Chrome doesn't install successfully, you may need to use `sudo apt --fix-broken 
install` instead of `sudo apt install` when installing Chrome.

## Project Setup

In your command line when in the project folder, run:
```bash
bin/setup
```
This script is provided to make setup easy and automatic.

## Running the project

You will need two terminal windows to run the project. In the first window, run:
```bash
bundle exec rails s
```
and in the second window:
```bash
bin/shakapacker
```
This will launch the project on [http://localhost:3000](http://localhost:3000/), for you to use.

## Running the test suite

To run the full test suite:
```bash
bundle exec rspec
```

To run a specific test file:
```bash
bundle exec rspec spec/path/to/file_spec.rb
```

To run a specific test by line number:
```bash
bundle exec rspec spec/path/to/file_spec.rb:42
```

Tests use headless Chrome, so make sure Google Chrome is installed.
