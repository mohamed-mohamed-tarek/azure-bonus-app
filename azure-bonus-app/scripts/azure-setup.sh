#!/bin/bash
# =====================================================================
# Azure Bonus Project - كل أوامر Azure CLI بالترتيب
# شغّلها في Azure Cloud Shell (Bash) قسم قسم، وكل قسم فيه شرح.
# الأقسام الموجودة في الملف دا:
#   0) التحضير
#   1) Networking & Security  (VNet + Subnets + NSG)
#   2) Compute                (VM + Docker)   <- الأوامر الخاصة بالـ VM داخل الـ SSH موضحة في الآخر
#   3) Managed Disk + Snapshot
#   4) Storage + Blob + SAS
#   5) RBAC + Azure CLI
#   6) التنظيف (مهم جداً)
# =====================================================================

# ---------------- 0) التحضير ----------------
# تسجيل الدخول (في Cloud Shell مش محتاجه غالباً)
# az login

RG=rg-bonus
LOC=uaenorth
VM=vm-web
VNET=vnet-bonus
MY_IP=$(curl -s ifconfig.me)          # IP بتاعك عشان نقيد SSH عليه
echo "My public IP: $MY_IP"

# إنشاء Resource Group
az group create --name $RG --location $LOC

# ---------------- 1) Networking & Security ----------------
# VNet بعنوان 10.0.0.0/16 ومعاه Public Subnet
az network vnet create -g $RG -n $VNET \
  --address-prefix 10.0.0.0/16 \
  --subnet-name subnet-public --subnet-prefix 10.0.1.0/24

# Private Subnet (مش هيكون فيه public IP)
az network vnet subnet create -g $RG --vnet-name $VNET \
  -n subnet-private --address-prefixes 10.0.2.0/24

# NSG للـ Public Subnet
az network nsg create -g $RG -n nsg-public

# قاعدة: HTTP (80) من أي مكان
az network nsg rule create -g $RG --nsg-name nsg-public -n allow-http \
  --priority 100 --direction Inbound --access Allow --protocol Tcp \
  --destination-port-ranges 80 --source-address-prefixes '*'

# قاعدة: SSH (22) من IP بتاعك بس (تقييد الإدارة)
az network nsg rule create -g $RG --nsg-name nsg-public -n allow-ssh-myip \
  --priority 110 --direction Inbound --access Allow --protocol Tcp \
  --destination-port-ranges 22 --source-address-prefixes "$MY_IP/32"

# ربط الـ NSG بالـ Public Subnet
az network vnet subnet update -g $RG --vnet-name $VNET \
  -n subnet-public --network-security-group nsg-public

# NSG للـ Private Subnet: يسمح بس بترافيك من الـ Public Subnet
az network nsg create -g $RG -n nsg-private
az network nsg rule create -g $RG --nsg-name nsg-private -n allow-from-public \
  --priority 100 --direction Inbound --access Allow --protocol '*' \
  --source-address-prefixes 10.0.1.0/24 --destination-port-ranges '*'
az network vnet subnet update -g $RG --vnet-name $VNET \
  -n subnet-private --network-security-group nsg-private

# مراجعة القواعد (Screenshot)
az network nsg rule list -g $RG --nsg-name nsg-public -o table

# ---------------- 2) Compute + Docker ----------------
# إنشاء الـ VM (من غير NSG تلقائي عشان نستخدم بتاعنا)
az vm create -g $RG -n $VM \
  --image Ubuntu2204 \
  --size Standard_B2s \
  --vnet-name $VNET --subnet subnet-public \
  --nsg "" \
  --public-ip-sku Standard \
  --admin-username azureuser \
  --generate-ssh-keys

# الـ Public IP
PUBIP=$(az vm show -d -g $RG -n $VM --query publicIps -o tsv)
echo "VM Public IP: $PUBIP"

# الدخول على الـ VM
ssh azureuser@$PUBIP

# ===== الأوامر دي بتتنفذ جوّا الـ VM (بعد الـ SSH) =====
# sudo apt update && sudo apt install -y docker.io
# sudo systemctl enable --now docker
# mkdir -p ~/app && cd ~/app
#   (انسخ index.html و Dockerfile للـ VM، مثلاً بـ scp من Cloud Shell أو اكتبهم بـ cat)
# sudo docker build -t myapp:1 .
# sudo docker run -d --name web -p 80:80 myapp:1
# sudo docker ps
# ثم افتح في المتصفح: http://<PUBIP>
# ===================================================

# نسخ ملفات التطبيق من Cloud Shell للـ VM (شغّلها من Cloud Shell، مش من الـ SSH)
# scp -r ./app azureuser@$PUBIP:~/

# ---------------- 3) Managed Disk + Snapshot ----------------
# إنشاء Disk وربطه بالـ VM (من Cloud Shell)
az disk create -g $RG -n disk-data --size-gb 8 --sku StandardSSD_LRS
az vm disk attach -g $RG --vm-name $VM --name disk-data

# ===== جوّا الـ VM (SSH) =====
# sudo mkfs.ext4 -F /dev/disk/azure/scsi1/lun0
# sudo mkdir /data
# sudo mount /dev/disk/azure/scsi1/lun0 /data
# df -h /data
# sudo docker rm -f web
# sudo mkdir -p /data/logs
# sudo docker run -d --name web -p 80:80 -v /data/logs:/var/log/nginx myapp:1
# (افتح الصفحة عدة مرات) ثم: ls /data/logs    -> هتلاقي access.log
# =============================

# Snapshot من الـ Disk (من Cloud Shell)
az snapshot create -g $RG -n snap-data --source disk-data

# محاكاة الكارثة (جوّا الـ VM): sudo rm -rf /data/logs/*

# الاسترجاع: Disk جديد من الـ Snapshot
az disk create -g $RG -n disk-restored --source snap-data
az vm disk attach -g $RG --vm-name $VM --name disk-restored
# جوّا الـ VM: mount على /data2 واتأكد إن الـ logs رجعت

# ---------------- 4) Storage + Blob + SAS ----------------
ST=stbonus$(tr -dc a-z0-9 </dev/urandom | head -c 6)
echo "Storage account: $ST"

az storage account create -g $RG -n $ST \
  --sku Standard_LRS --allow-blob-public-access false

# صلاحية الكتابة للمستخدم الحالي (لو ظهر خطأ صلاحيات في الأوامر اللي بعدها)
az role assignment create --assignee "$(az ad signed-in-user show --query id -o tsv)" \
  --role "Storage Blob Data Contributor" \
  --scope "$(az storage account show -g $RG -n $ST --query id -o tsv)"
sleep 60   # انتظر الصلاحية تتفعل

az storage container create --account-name $ST -n files --auth-mode login

echo "Hello Blob Storage" > hello.txt
az storage blob upload --account-name $ST -c files -f hello.txt -n hello.txt --auth-mode login
az storage blob list --account-name $ST -c files --auth-mode login -o table

# SAS مؤقت: قراءة بس، صالح ساعة
EXP=$(date -u -d '+1 hour' +%Y-%m-%dT%H:%MZ)
SAS=$(az storage blob generate-sas --account-name $ST -c files -n hello.txt \
  --permissions r --expiry $EXP --auth-mode login --as-user -o tsv)
echo "SAS URL: https://$ST.blob.core.windows.net/files/hello.txt?$SAS"
# افتح الرابط في المتصفح (هيشتغل)، وبعد ساعة هيتقفل

# ---------------- 5) RBAC + Azure CLI ----------------
SA_ID=$(az storage account show -g $RG -n $ST --query id -o tsv)

# الـ roles المتاحة للـ Storage
az role definition list --query "[?contains(roleName,'Storage Blob')].roleName" -o table

# Least Privilege: صلاحية قراءة بس على الـ Storage Account
# (استبدل OBJECT_ID بـ Object ID لمستخدم تاني في الـ Tenant، أو اعمل مستخدم اختبار)
# OBJECT_ID=<ضع_الـ_object_id_هنا>
# az role assignment create --assignee $OBJECT_ID \
#   --role "Storage Blob Data Reader" --scope $SA_ID
az role assignment list --scope $SA_ID -o table

# 3 أوامر CLI على خدمتين مختلفتين (على الأقل) - اعمل screenshot لكل واحد
az vm list -g $RG -o table                                                  # Compute
az network nsg rule list -g $RG --nsg-name nsg-public -o table              # Networking
az storage blob list --account-name $ST -c files --auth-mode login -o table # Storage
az disk list -g $RG -o table                                                # Storage (Disks)

# ---------------- 6) التنظيف (مهم جداً عشان الفلوس متتصرفش) ----------------
# لو هتكمل بكرة: وقّف الـ VM بس (مش هيدفع على الـ Compute)
# az vm deallocate -g $RG -n $VM

# لما تخلص تماماً: امسح كل حاجة
# az group delete --name $RG --yes --no-wait
