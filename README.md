# aerospike-unchained

This is patched aerospike-community to remove limits:

- only two namespaces per cluster
- only 8 nodes per cluster
- only 640GiB uniq data per node.

Also, aerospike-community renamed to aerospike-unchained, because it's free now!

[Aerospike system limits and thresholds](https://aerospike.com/docs/database/reference/limitations)

# Build

With asbench:

```
docker build --progress=plain --no-cache --build-arg VERSION=8.1.1.1 --build-arg ASBENCH=true -t aerospike-unchained .
```

Without asbench:

```
docker build --progress=plain --no-cache --build-arg VERSION=8.1.1.1 --build-arg ASBENCH=false -t aerospike-unchained .
```
