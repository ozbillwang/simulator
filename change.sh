#!/bin/sh

echo "🔧 Applying live config changes via vtysh..."

# Add a new BGP neighbor or modify existing one
vtysh <<EOF
configure terminal
router bgp 65001
 neighbor 192.168.1.99 remote-as 65003
 network 10.99.0.0/24
exit
end
write memory
EOF

echo "✅ BGP neighbor added."
