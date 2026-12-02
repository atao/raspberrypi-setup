# Tests

Tests of the playbook, written as an Ansible playbook so that no other tool is needed. They run on any Linux machine with Ansible: **no root, no Raspberry Pi, and the system is not modified** (everything is written to a temporary directory, removed at the end).

```
ansible-playbook tests/test.yml
```

They also run in CI (`Syntax check & tests` job in [.github/workflows/main.yml](../.github/workflows/main.yml)) on every pull request and every push to `main`, except when only Markdown files or the licence change.

## What is tested

|Play|Checks|
| ------------- | ------------- |
|**Structure of the playbook and variables**|`ap` variables (passphrase 8–63 characters, SSID ≤ 32 characters, band, IPv4/prefix format) ; `standard` variables (fail2ban installed, no duplicate package, fail2ban values) ; every role has a `tasks/main.yml` and a tag with its own name ; `docker` runs before `containers` ; `display` keeps the `never` tag|
|**ap role tasks**|`checkap.service` unit (oneshot, `nm-online -s` allowed to fail, starts the script deployed by the template) ; dispatcher deployed to `/etc/NetworkManager/dispatcher.d/` as root with mode `0755` and restarting the right service ; Wi-Fi interface detection (the role's own Jinja expression, evaluated on sample `nmcli` outputs)|
|**Templates**|`jail.local`, `vimrc` and `CheckAP.sh` rendered with the real role variables ; `jail.local` content ; bash syntax of `CheckAP.sh` and `install.sh`, POSIX sh syntax of `90-checkap` ; `install.sh` refuses to run without arguments|
|**CheckAP.sh behaviour**|AP enabled or disabled depending on the Ethernet state (connected, disconnected, connecting, no interface) and on the AP state ; Wi-Fi radio turned off when Ethernet is connected, turned back on before starting the AP ; Docker `veth` interfaces (unmanaged) not mistaken for the cable ; exit code 1 when the AP cannot be enabled or the Wi-Fi device does not come back, 2 without `nmcli` ; debug mode|
|**install.sh**|`apt update` / `apt install`, clone and arguments passed to `ansible-playbook` (tags and extra `-e`) ; `apt upgrade` skipped only when apt's log shows an upgrade less than an hour old (an installation alone doesn't count, the most recent upgrade wins) ; run when the log is missing, unreadable or older|
|**90-checkap dispatcher**|`checkap.service` restarted only on `up` / `down` of an Ethernet interface ; Wi-Fi interfaces (would loop with CheckAP), other actions and unknown interfaces ignored ; never fails|

## Mocks

The shell scripts are run against fake commands placed first in `PATH`:

- [files/nmcli](files/nmcli) simulates NetworkManager. Its answers are driven by environment variables (`MOCK_ETH`, `MOCK_ETH_STATE`, `MOCK_AP_ACTIVE`, `MOCK_UP_RC`, `MOCK_RADIO`, `MOCK_WIFI_STUCK`, `MOCK_VETH`, see the script header) and it logs the calls that change state (`connection up/down`, `radio wifi on/off`) to `MOCK_LOG`. The radio state is kept between calls in `MOCK_LOG.radio`, so turning the radio on makes `wlan0` available again. The mock writes its output in several steps: a script that stops reading `nmcli` early under `pipefail` (`grep -q` in a pipe) fails the tests, as it could at random on the Pi. Any unexpected call fails with `appel inattendu`, which makes the test fail.
- [files/systemctl](files/systemctl) logs its arguments to `MOCK_LOG` instead of driving systemd.
- [files/install-bin/](files/install-bin/) holds fake `sudo`, `git` and `ansible-playbook` for `install.sh`: they log their arguments to `MOCK_LOG` and run nothing (`git clone` only creates the target directory). Each case writes a simulated apt log (`Start-Date:` blocks with an `Upgrade:` or `Install:` line, dated relative to now) and points `install.sh` to it with `APT_HISTORY_LOG`; the real `/var/log/apt/history.log` is never read. To add a case, add an entry to `test_install_cases`.

## Adding a test

- **New `CheckAP.sh` case**: add an entry to `test_scenarios` (environment, expected exit code, expected output, expected `nmcli` calls in order, one per line). `CHECKAP_WIFI_TIMEOUT` shortens the wait for the Wi-Fi device (15 s by default).
- **New dispatcher case**: add an entry to `test_dispatch_cases` (interface, action, expected `systemctl` call).
- **New Wi-Fi detection case**: add an entry to `test_iface_cases`.
- If a script calls `nmcli` in a new way, teach it to [files/nmcli](files/nmcli).

When a test fails, Ansible stops before the cleanup play: the rendered files and the mock logs are left in `/tmp/ansible.*.pi-tests` for inspection.
