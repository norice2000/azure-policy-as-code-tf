azure-policy-as-code/
│
├── 📚 DOCUMENTATION (Comprehensive Guides)
│   ├── MASTER_README.md .......................... Complete overview of everything
│   ├── INDEX.md .................................. Documentation navigation guide
│   ├── COMPARISON.md ............................. Pattern comparison (Simple vs Modular)
│   ├── SUMMARY.md ................................ What you have summary
│   │
│   ├── 📘 Simple Pattern Docs
│   │   ├── README.md ............................. Simple pattern complete guide
│   │   └── QUICKSTART.md ......................... Quick reference commands
│   │
│   ├── 📗 Modular Pattern Docs
│   │   ├── README-MODULAR.md ..................... Modular pattern overview
│   │   ├── POLICY_MANAGEMENT.md .................. Complete policy management guide
│   │   ├── EXEMPTIONS.md ......................... Complete exemption guide (300+ lines)
│   │   └── EXEMPTION_IMPLEMENTATION.md ........... Exemption implementation summary
│   │
│   └── STRUCTURE.md .............................. This file
│
├── 🎯 SIMPLE PATTERN (Quick Start - 1-3 Policies)
│   ├── main.tf ................................... All-in-one configuration
│   ├── variables.tf .............................. Input variables
│   ├── outputs.tf ................................ Output values
│   ├── terraform.tfvars.example .................. Example configuration
│   ├── deploy.sh ................................. Automated deployment script
│   ├── Makefile .................................. Helper commands
│   └── .gitignore ................................ Git ignore rules
│
├── 🏗️ MODULAR PATTERN (Scalable - 3-100+ Policies)
│   │
│   ├── 🔧 Terraform Configuration
│   │   ├── main-modular.tf ....................... Basic modular (no exemptions)
│   │   ├── variables-modular.tf .................. Variables
│   │   ├── outputs-modular.tf .................... Outputs
│   │   │
│   │   ├── main-modular-complete.tf .............. Complete with exemptions ⭐
│   │   ├── variables-modular-complete.tf ......... Variables with exemption controls ⭐
│   │   └── outputs-modular-complete.tf ........... Outputs showing exemptions ⭐
│   │
│   ├── 📦 Reusable Modules
│   │   ├── policy-definition/
│   │   │   ├── main.tf ........................... Create any policy definition
│   │   │   ├── variables.tf
│   │   │   └── outputs.tf
│   │   │
│   │   ├── policy-assignment/
│   │   │   ├── main.tf ........................... Assign to any scope (RG/Sub/MG)
│   │   │   ├── variables.tf
│   │   │   └── outputs.tf
│   │   │
│   │   └── policy-exemption/ ..................... ⭐ NEW
│   │       ├── main.tf ........................... Manage exemptions (all scopes)
│   │       ├── variables.tf
│   │       └── outputs.tf
│   │
│   ├── 📋 Policy Definitions (Following Azure Structure)
│   │   │
│   │   ├── functionapp-ip-restrictions/
│   │   │   ├── versions/
│   │   │   │   └── policy-v1.json ................ Policy definition v1
│   │   │   │
│   │   │   ├── assign.testresgroup01.json ........ Assignment for test RG
│   │   │   ├── assign.production.json ............ (Example) Assignment for prod
│   │   │   │
│   │   │   └── exemptions.testresgroup01/ ........ ⭐ Exemptions for test assignment
│   │   │       ├── legacy-functionapp-exemption.json ... Mitigated example
│   │   │       ├── dev-testing-exemption.json .......... Waiver example
│   │   │       └── README.md ........................... Exemption documentation
│   │   │
│   │   └── example-tag-enforcement/
│   │       ├── versions/
│   │       │   └── policy-v1.json ................ Policy definition v1
│   │       │
│   │       ├── assign.testresgroup01.json ........ Assignment for test RG
│   │       │
│   │       └── exemptions.testresgroup01/ ........ ⭐ Exemptions for test assignment
│   │           ├── marketplace-resource-exemption.json . Permanent waiver example
│   │           └── README.md ........................... Exemption documentation
│   │
│   ├── 📚 Policy Sets (Initiatives)
│   │   └── security-baseline/
│   │       └── versions/
│   │           └── (Future: Initiative definitions)
│   │
│   └── 🛠️ Helper Tools
│       ├── new-policy.sh ......................... Generate new policy structure
│       ├── new-exemption.sh ...................... Generate new exemption ⭐ NEW
│       └── Makefile-complete ..................... Enhanced with exemption commands ⭐
│
└── .gitignore .................................... Git ignore rules