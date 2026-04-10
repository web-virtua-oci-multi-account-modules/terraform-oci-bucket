output "bucket" {
  description = "Bucket resource"
  value       = oci_objectstorage_bucket.create_bucket
}

output "bucket_id" {
  description = "Bucket ID"
  value       = oci_objectstorage_bucket.create_bucket.id
}

output "bucket_name" {
  description = "Bucket name"
  value       = oci_objectstorage_bucket.create_bucket.name
}

output "bucket_namespace" {
  description = "Bucket namespace"
  value       = oci_objectstorage_bucket.create_bucket.namespace
}

output "par_requests" {
  description = "List of Pre-Authenticated Request URLs"
  value       = { for p in oci_objectstorage_preauthrequest.create_par : p.name => "https://objectstorage.${var.region}.oraclecloud.com${p.full_path}" }
}
