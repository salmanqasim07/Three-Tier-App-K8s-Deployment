#!/bin/bash

set -e

echo "[+] Stopping Kubernetes services..."
systemctl stop kubelet || true

echo "[+] Resetting kubeadm..."
kubeadm reset -f || true

echo "[+] Stopping containerd..."
systemctl stop containerd || true

echo "[+] Removing Kubernetes packages..."
apt-get purge -y kubeadm kubectl kubelet kubernetes-cni || true
apt-get autoremove -y

echo "[+] Removing Kubernetes directories..."
rm -rf /etc/kubernetes
rm -rf /var/lib/kubelet
rm -rf /var/lib/etcd
rm -rf /var/lib/cni
rm -rf /etc/cni
rm -rf /opt/cni

echo "[+] Removing kube configs..."
rm -rf ~/.kube
rm -f /root/.kube/config

echo "[+] Cleaning containerd Kubernetes state..."
rm -rf /var/lib/containerd/io.containerd.snapshotter.v1.overlayfs
rm -rf /var/lib/containerd/io.containerd.metadata.v1.bolt

echo "[+] Restarting containerd..."
systemctl start containerd

echo "[+] Removing Kubernetes network interfaces..."
ip link delete cni0 2>/dev/null || true
ip link delete flannel.1 2>/dev/null || true
ip link delete kube-ipvs0 2>/dev/null || true

echo "[+] Removing Calico interfaces..."
for i in $(ip link | grep cali | awk -F: '{print $2}' | tr -d ' '); do
    ip link delete $i 2>/dev/null || true
done

echo "[+] Flushing iptables Kubernetes rules..."
iptables -F || true
iptables -t nat -F || true
iptables -t mangle -F || true
iptables -X || true

ip6tables -F || true
ip6tables -t nat -F || true
ip6tables -t mangle -F || true
ip6tables -X || true

echo "[+] Reloading systemd..."
systemctl daemon-reload

echo "[+] Cleanup complete."
echo "[+] Reboot recommended."
