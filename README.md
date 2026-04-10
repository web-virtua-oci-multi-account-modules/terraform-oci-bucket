# OCI Object Storage Bucket with Terraform module

This module simplifies the creation and configuration of Object Storage Buckets on Oracle Cloud Infrastructure (OCI), including advanced features like Lifecycle Management, Replication, and Automated IAM for OKE.

## Features

- **Standardized Tagging**: Integrated with the organizational `tf-name`, `tf-type`, and `tf-compartment` system.
- **Cost Optimization**: Automatic cleanup of failed/uncommitted multipart uploads (saves costs on "hidden" data).
- **Security & Compliance**: Support for **WORM (Retention Rules)** with locking, KMS encryption, and Read-Only mode.
- **Object Lifecycle (OLM)**: Automated archiving/deletion based on object age or version history.
- **Versatility**: Support for **Static Website Hosting**, **Cross-Region Replication**, and **Pre-Authenticated Requests (PARs)**.
- **Native OKE Support**: Optional automation for IAM Dynamic Groups and Policies.

---

## Usage Examples

### 1. Basic Usage (Required fields only)
```hcl
module "bucket" {
  source = "./create-bucket"

  name           = "my-app-bucket"
  namespace      = "my-namespace"
  compartment_id = "ocid1.compartment.oc1..aaaaaa..."
}
```

## Complete Scenarios

### 2. Static Website Hosting
Ideal for public assets or documentation. Ensure `access_type` is set to `ObjectRead`.

```hcl
module "static_site" {
  source = "./create-bucket"

  name           = "my-portfolio-site"
  namespace      = "my-namespace"
  compartment_id = "ocid1.compartment..."
  
  access_type    = "ObjectRead" # Required for public access to files (e.g. index.html)
}
```

### 3. Long-Term Backup (Archive Tier)
Optimized for cost. Automatically deletes data after 7 years.

```hcl
module "backup_bucket" {
  source = "./create-bucket"

  name           = "enterprise-backups"
  namespace      = "my-namespace"
  compartment_id = "ocid1.compartment..."

  storage_tier = "Archive" # Lowest cost tier

  lifecycle_rules = [
    {
      name        = "delete-after-7-years"
      action      = "DELETE"
      is_enabled  = true
      target      = "objects"
      time_amount = "2555" # 7 years
      time_unit   = "DAYS"
    }
  ]
}
```

### 4. Compliance & Disaster Recovery (The "WORM" Scenario)
Data is protected from deletion for 30 days and replicated to another region.

```hcl
module "secure_bucket" {
  source = "./create-bucket"

  name           = "compliance-vault"
  namespace      = "my-namespace"
  compartment_id = "ocid1.compartment..."
  versioning     = "Enabled"

  # WORM: Locks data for 30 days
  retention_rules = [
    {
      display_name         = "Legal-Hold-30D"
      duration_time_amount = "30"
      duration_time_unit   = "DAYS"
      time_rule_locked     = "2026-12-31T23:59:59Z"
    }
  ]

  replication_rules = [
    {
      name                    = "replicate-to-ashburn"
      destination_bucket_name = "compliance-vault-dr"
      destination_region_name = "us-ashburn-1"
    }
  ]
}

### 5. Native OKE Cluster Access
Automatically configures OCI IAM (Dynamic Groups and Policies) so your K8s Pods can access the bucket using Instance Principals or Workload Identity.

```hcl
module "bucket_for_oke" {
  source = "./create-bucket"

  name           = "app-data-k8s"
  namespace      = "my-namespace"
  compartment_id = "ocid1.compartment..."

  oke_access = {
    enabled    = true
    tenancy_id = "ocid1.tenancy..." # Root compartment
    cluster_id = "ocid1.cluster..."
  }
}
```

---

## Variables Documentation

| Name | Type | Default | Required | Description / Options |
|:-----|:----:|:-------:|:--------:|:------------|
| `compartment_id` | `string` | `-` | **Yes** | Compartment OCID where the bucket will be created. |
| `name` | `string` | `-` | **Yes** | Unique name of the bucket. |
| `namespace` | `string` | `-` | **Yes** | Tenancy Object Storage namespace. |
| `region` | `string` | `sa-saopaulo-1` | No | OCI Region (Required for generating PAR URLs). |
| `compartment_name` | `string` | `null` | No | Human-readable name used for standardized tagging. |
| `access_type` | `string` | `NoPublicAccess` | No | `NoPublicAccess`, `ObjectRead`, `ObjectReadWrite` |
| `storage_tier` | `string` | `Standard` | No | `Standard`, `Archive` |
| `auto_tiering` | `string` | `Disabled` | No | `Disabled`, `InfrequentAccess` |
| `versioning` | `string` | `Disabled` | No | `Enabled`, `Suspended`, `Disabled` |
| `auto_abort_multipart_uploads` | `bool` | `true` | No | Automatically clean failed uploads after 7 days (Cost saving). |
| `kms_key_id` | `string` | `null` | No | OCID of the KMS key for encryption at rest. |
| `object_events_enabled` | `bool` | `false` | No | Whether to emit events for object state changes. |
| `metadata` | `map` | `null` | No | Arbitrary key/value pair metadata for the bucket. |
| `use_tags_default` | `bool` | `true` | No | If true, applies standardized `tf-` tags automatically. |
| `tags` | `map` | `{}` | No | Freeform tags to apply to the bucket. |
| `defined_tags` | `map` | `null` | No | Defined tags to apply to the bucket. |
| `website_config` | - | - | - | **Feature not supported natively in OCI Bucket** (Use ObjectRead access) |
| `lifecycle_rules` | `list` | `[]` | No | Object Lifecycle Management rules. Action: ARCHIVE/DELETE. |
| `retention_rules` | `list` | `[]` | No | WORM rules (objects with duration and units). |
| `replication_rules`| `list` | `[]` | No | Destination rules for cross-region replication. |
| `preauthenticated_requests` | `list` | `[]` | No | Access types: `ObjectRead`, `ObjectWrite`, `ObjectReadWrite`, `BucketRead`, `BucketAnyWrite`. |
| `oke_access` | `object` | `{enabled=false}` | No | Automated IAM config: `{enabled, tenancy_id, cluster_id, dynamic_group_name, policy_name}`. |
| `enable_lifecycle_service_policy` | `bool` | `false` | No | Create the required IAM policy for the Object Storage service (Service Principal). |

---

## Troubleshooting

### Error: InsufficientServicePermissions (400)
If you encounter this error when applying `lifecycle_rules` or `replication_rules`, it means the OCI Object Storage service principal doesn't have permissions to manage objects in your compartment.

**Solution:** Set `enable_lifecycle_service_policy = true` for at least one bucket in your compartment, or manually create the following policy:
`Allow service objectstorage-<region> to manage object-family in compartment id <compartment_id>`

---

## Authentication & Authorization Guide

### For OKE (Kubernetes)
- **Workload Identity**: uses OIDC to map K8s ServiceAccount to OCI Dynamic Groups.
- **Instance Principals**: uses Node OCIDs. Enable `oke_access` in the module to automate the IAM setup.

### For Local Testing
- Ensure you have a valid API Key in `~/.oci/config` or use `oci session authenticate`.

## Resources Managed

| Name | Type | OCI Documentation |
|:-----|:----:|:------------------|
| `oci_objectstorage_bucket` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Object/Concepts/objectstorageoverview.htm) |
| `oci_objectstorage_object_lifecycle_policy` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Object/Tasks/usinglifecyclepolicies.htm) |
| `oci_objectstorage_replication_policy` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Object/Tasks/usingreplication.htm) |
| `oci_objectstorage_preauthrequest` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Object/Tasks/usingpreauthenticatedrequests.htm) |
| `oci_identity_dynamic_group` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Identity/Tasks/managingdynamicgroups.htm) |
| `oci_identity_policy` | Resource | [Link](https://docs.oracle.com/en-us/iaas/Content/Identity/Concepts/policyfeatures.htm) |

## Outputs

- `bucket`: Complete bucket resource object.
- `bucket_id`: OCID of the bucket.
- `bucket_name`: Name of the bucket.
- `bucket_namespace`: Namespace of the bucket.
- `par_requests`: Map showing the final access URLs for any created Pre-Authenticated Requests (`Name => URL`).
