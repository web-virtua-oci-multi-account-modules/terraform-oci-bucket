locals {
  tags_bucket = {
    "tf-name"        = var.name
    "tf-type"        = "bucket"
    "tf-compartment" = var.compartment_name
  }
}

resource "oci_objectstorage_bucket" "create_bucket" {
  compartment_id = var.compartment_id
  name           = var.name
  namespace      = var.namespace

  # Optional
  access_type           = var.access_type
  auto_tiering          = var.auto_tiering
  defined_tags          = var.defined_tags
  freeform_tags         = merge(var.tags, var.use_tags_default ? local.tags_bucket : {})
  kms_key_id            = var.kms_key_id
  metadata              = var.metadata
  object_events_enabled = var.object_events_enabled
  storage_tier          = var.storage_tier
  versioning            = var.versioning

  dynamic "retention_rules" {
    for_each = var.retention_rules
    content {
      display_name = retention_rules.value.display_name
      duration {
        #Required
        time_amount = retention_rules.value.duration_time_amount
        time_unit   = retention_rules.value.duration_time_unit
      }
      time_rule_locked = retention_rules.value.time_rule_locked
    }
  }
}

resource "oci_identity_policy" "objectstorage_service_policy" {
  count = var.enable_lifecycle_service_policy ? 1 : 0

  compartment_id = var.compartment_id
  description    = "Allow Object Storage service to manage objects in compartment for lifecycle/replication"
  name           = "ServicePolicy-ObjectStorage-${var.name}"
  statements = [
    "Allow service objectstorage-${var.region} to manage object-family in compartment id ${var.compartment_id}"
  ]
}

resource "oci_objectstorage_object_lifecycle_policy" "create_lifecycle_policy" {
  count = length(var.lifecycle_rules) > 0 || var.auto_abort_multipart_uploads ? 1 : 0

  bucket    = oci_objectstorage_bucket.create_bucket.name
  namespace = oci_objectstorage_bucket.create_bucket.namespace

  dynamic "rules" {
    for_each = var.auto_abort_multipart_uploads ? [1] : []
    content {
      action      = "ABORT"
      is_enabled  = true
      name        = "AutoAbortFailedMultipartUploads"
      target      = "multipart-uploads"
      time_amount = 7
      time_unit   = "DAYS"
    }
  }

  dynamic "rules" {
    for_each = var.lifecycle_rules
    content {
      action      = rules.value.action
      is_enabled  = rules.value.is_enabled
      name        = rules.value.name
      target      = rules.value.target
      time_amount = rules.value.time_amount
      time_unit   = rules.value.time_unit

      dynamic "object_name_filter" {
        for_each = rules.value.inclusion_prefixes != null ? [1] : []
        content {
          inclusion_prefixes = rules.value.inclusion_prefixes
        }
      }
    }
  }

  depends_on = [oci_identity_policy.objectstorage_service_policy]
}

resource "oci_objectstorage_replication_policy" "create_replication_policy" {
  for_each = { for index, rule in var.replication_rules : index => rule }

  bucket                  = oci_objectstorage_bucket.create_bucket.name
  namespace               = oci_objectstorage_bucket.create_bucket.namespace
  name                    = each.value.name
  destination_bucket_name = each.value.destination_bucket_name
  destination_region_name = each.value.destination_region_name
}

resource "oci_objectstorage_preauthrequest" "create_par" {
  for_each = { for index, par in var.preauthenticated_requests : index => par }

  bucket       = oci_objectstorage_bucket.create_bucket.name
  namespace    = oci_objectstorage_bucket.create_bucket.namespace
  name         = each.value.name
  access_type  = each.value.access_type
  time_expires = each.value.time_expires
  object_name  = each.value.object_name
}

resource "oci_identity_dynamic_group" "oke_dynamic_group" {
  count = var.oke_access.enabled ? 1 : 0

  compartment_id = var.oke_access.tenancy_id
  description    = "Dynamic Group for OKE cluster access to bucket ${var.name}"
  matching_rule  = "ANY {ALL {resource.type = 'cluster', resource.id = '${var.oke_access.cluster_id}'}}"
  name           = var.oke_access.dynamic_group_name != null ? var.oke_access.dynamic_group_name : "dg-${var.name}-oke"
}

resource "oci_identity_policy" "oke_bucket_policy" {
  count = var.oke_access.enabled ? 1 : 0

  compartment_id = var.compartment_id
  description    = "Policy for OKE cluster to manage bucket ${var.name}"
  name           = var.oke_access.policy_name != null ? var.oke_access.policy_name : "pol-${var.name}-oke"
  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.oke_dynamic_group[0].name} to manage objects in compartment id ${var.compartment_id} where target.bucket.name='${var.name}'"
  ]
}
