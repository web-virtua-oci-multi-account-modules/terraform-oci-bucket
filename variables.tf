variable "compartment_id" {
  description = "Compartment ID"
  type        = string
}

variable "name" {
  description = "Bucket name"
  type        = string
}

variable "compartment_name" {
  description = "Compartment name"
  type        = string
  default     = null
}

variable "namespace" {
  description = "Object Storage namespace"
  type        = string
}

variable "region" {
  description = "OCI region (e.g., sa-saopaulo-1)"
  type        = string
  default     = "sa-saopaulo-1"
}

variable "retention_rules" {
  description = "List of retention rules for the bucket"
  type = list(object({
    display_name         = string
    duration_time_amount = string
    duration_time_unit   = string
    time_rule_locked     = optional(string)
  }))
  default = []
}

variable "use_tags_default" {
  description = "If true will be use the tags default to resources"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Freeform tags"
  type        = map(any)
  default     = {}
}

variable "defined_tags" {
  description = "Defined tags"
  type        = map(any)
  default     = null
}

variable "access_type" {
  description = "The type of public access enabled on this bucket. Options: NoPublicAccess, ObjectRead, ObjectReadWrite"
  type        = string
  default     = "NoPublicAccess"
}

variable "auto_tiering" {
  description = "The auto tiering status on the bucket. Options: Disabled, InfrequentAccess"
  type        = string
  default     = "Disabled"
}

variable "storage_tier" {
  description = "The storage tier type of this bucket. Options: Standard, Archive"
  type        = string
  default     = "Standard"
}

variable "versioning" {
  description = "The versioning status on the bucket. Options: Enabled, Suspended, Disabled"
  type        = string
  default     = "Disabled"
}

variable "kms_key_id" {
  description = "The OCID of the KMS key to be used as the master encryption key for this bucket."
  type        = string
  default     = null
}

variable "object_events_enabled" {
  description = "Whether or not events are emitted for object state changes in this bucket."
  type        = bool
  default     = false
}

variable "metadata" {
  description = "Arbitrary string, key/value pair metadata for the bucket."
  type        = map(any)
  default     = null
}

variable "lifecycle_rules" {
  description = "List of lifecycle rules. Action: ARCHIVE or DELETE. Target: objects or previous-object-versions."
  type = list(object({
    name               = string
    action             = string
    is_enabled         = bool
    target             = string
    time_amount        = string
    time_unit          = string
    inclusion_prefixes = optional(list(string))
  }))
  default = []
}

variable "replication_rules" {
  description = "List of replication rules"
  type = list(object({
    name                    = string
    destination_bucket_name = string
    destination_region_name = string
  }))
  default = []
}

variable "preauthenticated_requests" {
  description = "List of Pre-Authenticated Requests to create. Access Type: ObjectRead, ObjectWrite, ObjectReadWrite, BucketRead, BucketAnyWrite"
  type = list(object({
    name         = string
    access_type  = string
    time_expires = string # RFC3339 format
    object_name  = optional(string)
  }))
  default = []
}

variable "oke_access" {
  description = "IAM Configuration for OKE access"
  type = object({
    enabled            = bool
    tenancy_id         = string
    cluster_id         = string
    dynamic_group_name = optional(string)
    policy_name        = optional(string)
  })
  default = {
    enabled    = false
    tenancy_id = null
    cluster_id = null
  }
}

variable "auto_abort_multipart_uploads" {
  description = "If true, will automatically create a lifecycle rule to abort failed multipart uploads after 7 days to save costs."
  type        = bool
  default     = true
}

variable "enable_lifecycle_service_policy" {
  description = "If true, will create an IAM policy to grant the Object Storage service permissions to manage objects (required for Lifecycle Rules to work)."
  type        = bool
  default     = false
}
