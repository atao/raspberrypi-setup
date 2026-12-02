# Tests

Tests of the playbook, written as an Ansible playbook so that no other tool is needed. They run on any Linux machine with Ansible: **no root, no Raspberry Pi, and the system is not modified** (everything is written to a temporary directory, removed at the end).

```
ansible-playbook tests/test.yml
```

They also run in CI (`Tests` job in [.github/workflows/main.yml](../.github/workflows/main.yml)) on every push and pull request.

## What is tested

|Play|Checks|
| ------------- | ------------- |
|**Structure of the playbook and variables**|`ap` variables (passphrase 8–63 characters, SSID ≤ 32 characters, band, IPv4/prefix format) ; `standard` variables (fail2ban installed, no duplicate package, fail2ban values) ; every role has a `tasks/main.yml` and a tag with its own name ; `docker` runs before `containers` ; `display` keeps the `never` tag|
|**ap role tasks**|`checkap.service` unit (oneshot, `nm-online -s` allowed to fail, starts the script deployed by the template) ; dispatcher deployed to `/etc/NetworkManager/dispatcher.d/` as root with mode `0755` and restarting the right service ; Wi-Fi interface detection (the role's own Jinja expression, evaluated on sample `nmcli` outputs)|
|**Templates**|`jail.local`, `vimrc` and `CheckAP.sh` rendered with the real role variables ; `jail.local` content ; bash syntax of `CheckAP.sh` and `install.sh`, POSIX sh syntax of `90-checkap` ; `install.sh` refuses to run without arguments|
|**CheckAP.sh behaviour**|AP enabled or disabled depending on the Ethernet state (connected, disconnected, connecting, no interface) and on the AP state ; exit code 1 when the AP cannot be enabled, 2 without `nmcli` ; debug mode|
|**90-checkap dispatcher**|`checkap.service` restarted only on `up` / `down` of an Ethernet interface ; Wi-Fi interfaces (would loop with CheckAP), other actions and unknown interfaces ignored ; never fails|

## Mocks

The shell scripts are run against fake commands placed first in `PATH`:

- [files/nmcli](files/nmcli) simulates NetworkManager. Its answers are driven by environment variables (`MOCK_ETH`, `MOCK_ETH_STATE`, `MOCK_AP_ACTIVE`, `MOCK_UP_RC`) and it logs `connection up/down` calls to `MOCK_LOG`. Any unexpected call fails with `appel inattendu`, which makes the test fail.
- [files/systemctl](files/systemctl) logs its arguments to `MOCK_LOG` instead of driving systemd.

## Adding a test

- **New `CheckAP.sh` case**: add an entry to `test_scenarios` (environment, expected exit code, expected output, expected `nmcli` calls).
- **New dispatcher case**: add an entry to `test_dispatch_cases` (interface, action, expected `systemctl` call).
- **New Wi-Fi detection case**: add an entry to `test_iface_cases`.
- If a script calls `nmcli` in a new way, teach it to [files/nmcli](files/nmcli).

When a test fails, Ansible stops before the cleanup play: the rendered files and the mock logs are left in `/tmp/ansible.*.pi-tests` for inspection.
