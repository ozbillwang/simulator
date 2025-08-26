# Building a Local Internet Routing Protocol Simulator for Safe Network Testing

Related blog at https://medium.com/towardsdev/building-a-local-internet-routing-protocol-simulator-for-safe-network-testing-7f4820683a51

FRRouting (FRR) is a free and open source Internet routing protocol suite for Linux and Unix platforms. It implements BGP, OSPF, RIP, IS-IS, PIM, LDP, BFD, Babel, PBR, OpenFabric and VRRP, with alpha support for EIGRP and NHRP.

This lab improves on typical FRRouting container setups by introducing a modular, testable, and easily extensible architecture. Key enhancements include:

* Service Management via Docker Compose Each FRR router (r1, r2, r3) is defined as a service in docker-compose.yaml, allowing clean orchestration, port mapping, and volume injection.
* SSH-Based Testing Interface Each container exposes an SSH port (2221, 2222, 2223) for direct CLI access to vtysh, enabling automated and manual testing of routing behavior.
* Protocol-Level Testing Enabled The setup supports direct testing of:
  - zebra (interface and route management)
  - bgpd (BGP peering and route exchange)
  - ospfd (OSPF adjacency and LSDB inspection) 
  - All daemons are started via `start-frr.sh` and can be queried using vtysh.

* Easy Script Updates The `start-frr.sh` script is mounted into each container, allowing you to:
  - Modify daemon startup logic
  - Add or remove services (e.g., ripd, isisd)
  - Inject custom logging, health checks, or config loaders Changes are applied instantly with docker-compose up -d --force-recreate.

### Usage

```
docker-compose up -d
```

If you want to adjust in file `start-frr.sh` or `change.sh`, then restart the containers

```
docker-compose down
docker-compose up -d

# or by oneline
docker-compose up -d --force-recreate
```

### Test BGP
```
# password can be found in script `start_err.sh`
# test from your local envirnment.
# need remove the lines with localhost in ~/.ssh/known_hosts
$ ssh -p 2221 root@localhost -o StrictHostKeyChecking=no "vtysh -c 'show ip bgp summary'"
Warning: Permanently added '[localhost]:2221' (ED25519) to the list of known hosts.
root@localhost's password:

IPv4 Unicast Summary:
BGP router identifier 1.1.1.1, local AS number 65001 VRF default vrf-id 0
BGP table version 0
RIB entries 1, using 128 bytes of memory
Peers 1, using 17 KiB of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
192.168.1.2     4      65002         0         0        0    0    0    never       Active        0 N/A

Total number of neighbors 1
```

### Test SNMP
```
# make sure you have install snmpwalk locally
$ snmpwalk -v2c -c public localhost:2161 .1.3.6.1.2.1.1 

SNMPv2-MIB::sysDescr.0 = STRING: Linux 325b1c1b61d1 6.10.14-linuxkit #1 SMP Thu Aug 14 19:26:13 UTC 2025 aarch64
SNMPv2-MIB::sysObjectID.0 = OID: NET-SNMP-MIB::netSnmpAgentOIDs.10
DISMAN-EVENT-MIB::sysUpTimeInstance = Timeticks: (16148) 0:02:41.48
SNMPv2-MIB::sysContact.0 = STRING: \"Bill <bill@example.com>\"
SNMPv2-MIB::sysName.0 = STRING: 325b1c1b61d1
SNMPv2-MIB::sysLocation.0 = STRING: \"FRR Lab Container\"
SNMPv2-MIB::sysORLastChange.0 = Timeticks: (0) 0:00:00.00
SNMPv2-MIB::sysORID.1 = OID: SNMP-FRAMEWORK-MIB::snmpFrameworkMIBCompliance
SNMPv2-MIB::sysORID.2 = OID: SNMP-MPD-MIB::snmpMPDCompliance
SNMPv2-MIB::sysORID.3 = OID: SNMP-USER-BASED-SM-MIB::usmMIBCompliance
SNMPv2-MIB::sysORID.4 = OID: SNMPv2-MIB::snmpMIB
SNMPv2-MIB::sysORID.5 = OID: SNMP-VIEW-BASED-ACM-MIB::vacmBasicGroup
SNMPv2-MIB::sysORID.6 = OID: TCP-MIB::tcpMIB
SNMPv2-MIB::sysORID.7 = OID: UDP-MIB::udpMIB
SNMPv2-MIB::sysORID.8 = OID: IP-MIB::ip
SNMPv2-MIB::sysORID.9 = OID: SNMP-NOTIFICATION-MIB::snmpNotifyFullCompliance
....
```

### Test the change
```
ssh -p 2221 root@localhost \
  -o StrictHostKeyChecking=no \
  "sh /change.sh"
```
then run the command again
```
ssh -p 2221 root@localhost -o StrictHostKeyChecking=no "vtysh -c 'show ip bgp summary'"
```

If you save the output and compare with previous, you will see the difference
```
$ diff bgp.1 bgp.2                                                                                                                                                        [main]
5,6c5,6
< RIB entries 1, using 128 bytes of memory
< Peers 1, using 17 KiB of memory
---
> RIB entries 3, using 384 bytes of memory
> Peers 2, using 33 KiB of memory
9a10
> 192.168.1.99    4      65003         0         0        0    0    0    never       Active        0 N/A
11c12
< Total number of neighbors 1
---
> Total number of neighbors 2
```
