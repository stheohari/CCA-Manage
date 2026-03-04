# CCA Manage

## Contents

- [Requirements](#requirements)
- [Project Setup](#project-setup)
- [Running the project](#running-the-project)
- [Running the test suite](#running-the-test-suite)

## Requirements

- Ruby, version `3.4.5`
  - bundler, version `2.7.2`
  - Ruby On Rails, version `8.0.2.1`
- NodeJS, version `22.19.0`
- PostgreSQL, verson `16`
- Yarn, version `1.22.22` or above
- Google Chrome (for tests)

### System Dependencies

Some of the above pieces of software depend on additional system packages or additional system 
software.

### macOS requirements (WIP)

Our environment requires packages from Homebrew. See [here](https://docs.brew.sh/Installation) 
for installation instructions.

Homebrew can then be used to install `mise`, a package for installing both Ruby and NodeJS.

- openssl@3
- readline
- libyaml
- gmp
- autoconf

These can be installed with the command:
```zsh
brew install openssl@3 readline libyaml gmp autoconf
```

#### Ubuntu/Debian requirements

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

- WIP

# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* ~~Ruby version~~

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
