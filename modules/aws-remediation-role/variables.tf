variable "name" {
  description = "Name prefix for the IAM policy and role."
  type        = string
  default     = "infralens-remediation"

  validation {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,38}$", var.name))
    error_message = "name must be 1-38 characters of letters, digits and +=,.@_- (AWS adds a suffix to name_prefix)."
  }
}

variable "path" {
  description = "IAM path for the policy and role."
  type        = string
  default     = "/infralens/"

  validation {
    condition     = can(regex("^/([A-Za-z0-9+=,.@_-]+/)*$", var.path))
    error_message = "path must start and end with '/'."
  }
}

variable "trusted_principal_arns" {
  description = "IAM principals allowed to assume this role: the identity that runs infralens fixes (the MCP server or CLI)."
  type        = list(string)

  validation {
    condition     = length(var.trusted_principal_arns) > 0 && alltrue([for a in var.trusted_principal_arns : can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:(root|user/.+|role/.+)$", a))])
    error_message = "Give at least one IAM user, role or account root ARN."
  }
}

variable "external_id" {
  description = "External ID required to assume the role (recommended). Empty = not required."
  type        = string
  default     = ""
  sensitive   = true

  validation {
    condition     = var.external_id == "" || (length(var.external_id) >= 16 && length(var.external_id) <= 1224 && can(regex("^[A-Za-z0-9+=,.@:/_-]+$", var.external_id)))
    error_message = "external_id must be empty or 16-1224 characters of letters, digits and +=,.@:/_-."
  }
}

variable "allow_release_ip" {
  description = "Allow releasing unassociated Elastic IPs."
  type        = bool
  default     = true
}

variable "allow_delete_volume" {
  description = "Allow snapshotting, then deleting, unattached EBS volumes."
  type        = bool
  default     = true
}

variable "allow_stop_instance" {
  description = "Allow stopping idle EC2 instances (they can be started again)."
  type        = bool
  default     = true
}

variable "allow_modify_volume" {
  description = "Allow changing gp2 EBS volumes to gp3 (online and non-destructive; it can be changed back)."
  type        = bool
  default     = true
}

variable "regions" {
  description = "Regions the role may act in. Empty = any region."
  type        = list(string)
  default     = []
}

variable "permissions_boundary_arn" {
  description = "Optional permissions boundary policy ARN for the role."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to add to every resource."
  type        = map(string)
  default     = {}
}
