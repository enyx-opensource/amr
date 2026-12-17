#!/usr/bin/env python3

# SPDX-License-Identifier: GPL-2.0-only
# Minimal lsb_release replacement based on /etc/os-release, for systems
# where the lsb_release command is not installed (RHEL family images).
# Supports the two options used by the package generators: -is and -rs.

import sys

LSB_IDS = {
    'ubuntu': 'Ubuntu',
    'debian': 'Debian',
    'rhel': 'RedHatEnterprise',
    'centos': 'CentOS',
}

def read_os_release():
    info = {}
    for name in ('/etc/os-release', '/usr/lib/os-release'):
        try:
            with open(name) as f:
                for line in f:
                    if '=' in line:
                        key, value = line.rstrip('\n').split('=', 1)
                        info[key] = value.strip('"\'')
            return info
        except OSError:
            continue
    return info

def main(argv):
    info = read_os_release()
    if argv == ['-is']:
        os_id = info.get('ID', '')
        if os_id in LSB_IDS:
            print(LSB_IDS[os_id])
            return
        for like_id in info.get('ID_LIKE', '').split():
            if like_id in LSB_IDS:
                print(LSB_IDS[like_id])
                return
        print(os_id)
    elif argv == ['-rs']:
        print(info.get('VERSION_ID', ''))
    else:
        sys.exit('usage: os_release.py -is | -rs')

if __name__ == '__main__':
    main(sys.argv[1:])
