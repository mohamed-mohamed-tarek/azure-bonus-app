# Azure Bonus Project - مسودة التقرير

> عدّل الأقواس [ ] بملاحظاتك وأرقامك الحقيقية من التنفيذ. التقرير المطلوب 4–6 صفحات.

---

## 1. مقدمة
الهدف من المشروع تطبيق مفاهيم Cloud Computing اللي درستها على AWS، على منصة Azure، وتحويلها لتنفيذ عملي: VM، Docker، شبكة وأمان، تخزين دائم، هوية وصلاحيات، وأوامر CLI.

## 2. Compute & Application Deployment
- **VM:** Standard_B2s (2 vCPU، 4 GB RAM)، فئة Burstable مناسبة لتطبيق خفيف وبتكلفة أقل.
- **OS:** Ubuntu 22.04 LTS، مجاني وعليه دعم طويل ومتوافق مع Docker.
- **Region:** UAE North، أقرب منطقة لمصر فالـ latency أقل.
- **Docker:** صورة مبنية من `nginx:alpine` وفيها `index.html`. تم التشغيل على المنفذ 80.
- **النتيجة:** فتح التطبيق من المتصفح عبر `http://<PUBLIC_IP>`. [ضع screenshot]

## 3. Networking & Security
- **VNet:** `vnet-bonus` بعنوان `10.0.0.0/16` فيه Public Subnet `10.0.1.0/24` وPrivate Subnet `10.0.2.0/24`.
- **NSG للـ Public Subnet:** السماح بـ HTTP (80) من الكل، وSSH (22) من IP الإدارة فقط. باقي الترافيك متقفل تلقائياً بقاعدة DenyAllInbound.
- **NSG للـ Private Subnet:** يسمح بس بترافيك من الـ Public Subnet.
- **ملاحظة تنفيذ:** [اكتب هنا أي مشكلة واجهتها وحليتها]

## 4. Storage & Data Persistence
- **Managed Disk:** `disk-data` (8 GB، StandardSSD_LRS) اتربط بالـ VM واتعمل عليه mount على `/data`، ونقلنا عليه logs الـ nginx.
- **Snapshot:** `snap-data` اتعمل من الـ Disk، وبعد محاكاة فقدان البيانات، اتعمل `disk-restored` منه واسترجعنا الـ logs. [اكتب النتيجة]
- **Blob Storage:** Storage Account بخاصية منع الوصول العام (`allow-blob-public-access false`)، وContainer اسمه `files`.
- **SAS:** رابط قراءة مؤقت صالح لمدة ساعة، ويتقفل بعدها. [اكتب النتيجة]

## 5. Identity & Access Management (RBAC)
- **Role:** Storage Blob Data Reader، بدل Owner أو Contributor، تطبيقاً لمبدأ Least Privilege.
- **Scope:** على الـ Storage Account نفسه مش على الـ Subscription كله، عشان نقلل نطاق الصلاحية.
- **السبب:** لو الحساب اتسرق، المهاجم يقدر يقرأ بس الـ Storage ده، ومايقدرش يعدّل أو يحذف.

## 6. Azure CLI
| الأمر | الخدمة | الغرض |
|---|---|---|
| `az vm list` | Compute | عرض الـ VMs في الـ RG |
| `az network nsg rule list` | Networking | مراجعة قواعد الأمان |
| `az storage blob list` | Storage | عرض الملفات في الـ Container |
| `az disk list` | Storage | عرض الـ Disks |

## 7. مقارنة AWS vs Azure (من تجربتك)
| الموضوع | AWS | Azure | ملاحظتك |
|---|---|---|---|
| Compute | EC2 | Virtual Machine | [ملاحظة] |
| الشبكة | VPC | VNet | [ملاحظة] |
| الفايروول | Security Group (Allow فقط، Stateful) | NSG (Priority، Allow وDeny صريح) | [ملاحظة] |
| الـ Disk | EBS | Managed Disk | [ملاحظة] |
| التخزين | S3 Bucket | Container داخل Storage Account | [ملاحظة] |
| الرابط المؤقت | Presigned URL | SAS Token | [ملاحظة] |
| الصلاحيات | IAM Policies | RBAC Role Assignments | [ملاحظة] |
| التنظيم | لا يوجد مفهوم Resource Group بنفس الشكل | Resource Group | [ملاحظة] |
| التسعير | Pay-as-you-go، Reserved | Pay-as-you-go، Reserved، Azure Hybrid Benefit | [ملاحظة] |
| سهولة الإدارة | [ملاحظة] | [ملاحظة] | [ملاحظة] |

**ملاحظات على الـ Pricing والإدارة:** استخدم Azure Pricing Calculator ومقارنة مع AWS Pricing Calculator لنفس الحمل (2 vCPU، 4 GB، 8 GB disk) واكتب الرقمين.

## 8. الخاتمة
[لخص أهم ما تعلمته، وأهم فرق لاحظته بين المنصتين، وأي تحسين تقترحه للمشروع.]

---

**ملحق:** Screenshots ✔ | الـ Architecture Diagram ✔ | ملف `azure-setup.sh` ✔ | ملفات Docker ✔ | رابط الفيديو [ضعه هنا]
