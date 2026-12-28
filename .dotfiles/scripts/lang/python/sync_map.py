import json
import subprocess
import sys


def my_max(a, b):
    if a is None:
        return b
    if b is None:
        return a

    return max(a, b)


local = json.load(sys.stdin)

for key, local_value in local.items():
    result = subprocess.run(['map.sh', f's.{key}'], capture_output=True, text=True)

    server_value = json.loads(result.stdout)

    value = my_max(local_value, server_value)

    subprocess.run(['map.sh', 'set', f's.{key}', str(value)], check=True)
