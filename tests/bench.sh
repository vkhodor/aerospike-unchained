#!/bin/bash

namespaces=(cache1 cache2 cache3 cache4)

for ns in "${namespaces[@]}"; do
  echo "Writing to $ns ..."
  asbench -h aerospike-unchained1.node.dev.local, aerospike-unchained2.node.dev.local, aerospike-unchained3.node.dev.local, aerospike-unchained4.node.dev.local, aerospike-unchained5.node.dev.local, aerospike-unchained6.node.dev.local, aerospike-unchained7.node.dev.local, aerospike-unchained8.node.dev.local, aerospike-unchained9.node.dev.local, aerospike-unchained10.node.dev.local

  -p 30200 -n "$ns" \
    -k 6291456 -o 6291456 -R 50 -w RU,50 \
    -b 10240 >asbench_${ns}.log 2>&1 &
done
wait
echo 'Done.'
