#!/bin/sh

set -xe

echo "[INFO] Bootstrapping FRR container..."

# 1. Install OpenSSH and create admin user
apk update
apk add openssh shadow net-snmp net-snmp-tools

adduser -D admin
echo "admin:admin" | chpasswd
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config
echo "root:root" | chpasswd

# 2. Touch vtysh.conf
touch /etc/frr/vtysh.conf

# 3. Start ssh services
ssh-keygen -A
mkdir -p /var/run/sshd
/usr/sbin/sshd
netstat -tlnp | grep ssh

# Create AgentX socket directory
mkdir -p /var/agentx
chmod 777 /var/agentx

# Configure SNMP agent
cat <<EOF > /etc/snmp/snmpd.conf
agentAddress udp:161
agentxsocket /var/agentx/master
agentxperms 777 777
rocommunity public
sysLocation "FRR Lab Container"
sysContact "Bill <bill@example.com>"
EOF

# Start SNMP daemon in foreground
echo "🔧 Starting SNMP daemon..."
snmpd -f -Lo &

# 4. start Frr services
sed -i 's/^zebra=.*/zebra=yes/' /etc/frr/daemons
sed -i 's/^bgpd=.*/bgpd=yes/' /etc/frr/daemons
sed -i 's/^ospfd=.*/ospfd=yes/' /etc/frr/daemons
sed -i 's/^snmp=.*/snmp=yes/' /etc/frr/daemons
/usr/lib/frr/frrinit.sh start

# 5. Apply OSPF config
vtysh <<EOF
configure terminal

! OSPF Setup
router ospf
 network 10.0.0.0/24 area 0

! BGP Setup
router bgp 65001
 bgp router-id 1.1.1.1
 neighbor 192.168.1.2 remote-as 65002
 network 10.0.0.0/24

end
write
EOF

vtysh -c "show ip ospf neighbor"
vtysh -c "show ip bgp summary"

echo "[INFO] Container setup complete. You can now SSH into r1."
tail -f /dev/null
