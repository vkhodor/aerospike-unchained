#!/usr/bin/env python3

import aerospike
import os
import random
import string
import time
from concurrent.futures import ThreadPoolExecutor

AEROSPIKE_HOSTS = [
    (f"aerospike-unchained{i}.node.dev.local", 30200) for i in range(1, 2)
]
NAMESPACE = "cache1"
SET = "randomfill"
BIN = "data"
VALUE_SIZE = 10240
BATCH_SIZE = 5000
NUM_WORKERS = 8
KEY_SIZE = 32


def random_string(size):
    return "".join(random.choices(string.ascii_letters + string.digits, k=size))


def random_bytes(size):
    return os.urandom(size)


def put_batch(client, batch_size, value_size, key_size):
    success = 0
    error = 0
    for _ in range(batch_size):
        key = (NAMESPACE, SET, random_string(key_size))
        value = {BIN: random_bytes(value_size)}
        try:
            client.put(key, value)
            success += 1
        except Exception as e:
            error += 1
    return success, error


def worker(client, stat_dict, stop_flag):
    while not stop_flag["stop"]:
        succ, fail = put_batch(client, BATCH_SIZE, VALUE_SIZE, KEY_SIZE)
        stat_dict["succ"] += succ
        stat_dict["fail"] += fail


def main():
    client = aerospike.client({"hosts": AEROSPIKE_HOSTS}).connect()
    stop_flag = {"stop": False}

    stats = [{"succ": 0, "fail": 0} for _ in range(NUM_WORKERS)]

    try:
        with ThreadPoolExecutor(max_workers=NUM_WORKERS) as pool:
            for i in range(NUM_WORKERS):
                pool.submit(worker, client, stats[i], stop_flag)

            print("Start. Press Ctrl+C for stop.")
            start = time.time()
            last = start
            last_total = 0

            while True:
                time.sleep(5)
                total = sum(stat["succ"] for stat in stats)
                fails = sum(stat["fail"] for stat in stats)
                now = time.time()
                inst_rate = (total - last_total) / (now - last)
                print(
                    f"Total wrote: {total} | Errors: {fails} | Insert/sec: {inst_rate:.1f}"
                )
                last_total = total
                last = now

    except KeyboardInterrupt:
        print("Stopping ...")
    finally:
        stop_flag["stop"] = True
        time.sleep(1)
        client.close()


if __name__ == "__main__":
    main()
